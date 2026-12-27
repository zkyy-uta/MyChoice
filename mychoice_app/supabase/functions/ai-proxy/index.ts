/**
 * ai-proxy
 * --------
 * Server-side proxy for the AI features (AI Suggestion and SAW explanation).
 *
 * The provider API key stays on the server as a Supabase secret
 * (`AI_API_KEY`). The app never receives the key or the provider URL.
 *
 * Request:
 *   POST /functions/v1/ai-proxy
 *   Authorization: Bearer <Supabase user access token>
 *   apikey: <Supabase publishable key>
 *   { "task": "suggest", "category", "subcategory",
 *     "criteria": [{ "name", "type": "Cost" | "Benefit" }],
 *     "purpose", "budget", "decisionKey", "language": "en" | "id" }
 *   or
 *   { "task": "explain", "category", "subcategory", "indonesian",
 *     "topName", "computedLines": ["..."] }
 *
 * Response (OpenAI-compatible shape, only the answer text):
 *   { "choices": [{ "message": { "content": "..." } }],
 *     "suggestionQuota": { "remaining": 1, "limit": 2 } }
 *   `suggestionQuota` is only present for task "suggest" and tells the app
 *   how many retries are left for this decision.
 *
 * Security:
 * - Every request must carry a real Supabase user session. Guests and
 *   anonymous sessions are rejected.
 * - The prompts are built here. The client cannot send arbitrary prompts,
 *   model names, temperatures or token limits.
 * - Daily quota per user is stored in `ai_usage` (see migration
 *   `20261223000000_ai_usage_rate_limit.sql`). If that migration is not
 *   applied yet, a best-effort in-memory limit is used.
 * - AI Suggestion has a per-decision retry limit stored in
 *   `ai_suggestion_usage` (migration `20261224000000_ai_suggestion_quota.sql`):
 *   Basic 1 retry, Premium 3 retries. Without that migration, a best-effort
 *   in-memory limit of 3 retries is used.
 * - Provider errors are not forwarded, so provider details never reach users.
 */

import { createClient } from "@supabase/supabase-js";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function errorResponse(error: string, status: number): Response {
  return jsonResponse({ error }, status);
}

function isNonEmptyString(value: unknown, maxLength: number): value is string {
  return (
    typeof value === "string" &&
    value.trim().length > 0 &&
    value.length <= maxLength
  );
}

function optionalString(value: unknown, maxLength: number): string | null {
  if (value === undefined || value === null) return "";
  if (typeof value !== "string" || value.length > maxLength) return null;
  return value.trim();
}

// ---------------------------------------------------------------------------
// Best-effort in-memory limits (per function instance).
// ---------------------------------------------------------------------------

const minuteHits = new Map<string, number[]>();
const memoryDaily = new Map<string, { day: string; count: number }>();
const memorySuggestions = new Map<string, number>();

type SuggestionQuota = { allowed: boolean; remaining: number; limit: number };

function checkMemorySuggestionLimit(
  userId: string,
  decisionKey: string,
): SuggestionQuota {
  const key = `${userId}:${decisionKey}`;
  const used = memorySuggestions.get(key) ?? 0;
  // Best effort without the database: highest limit (Premium: 3 retries).
  const limit = 4;
  if (used >= limit) return { allowed: false, remaining: 0, limit };
  memorySuggestions.set(key, used + 1);
  return { allowed: true, remaining: limit - used - 1, limit };
}

function checkMinuteLimit(userId: string, maxPerMinute: number): boolean {
  const now = Date.now();
  const windowStart = now - 60_000;
  const recent = (minuteHits.get(userId) ?? []).filter(
    (time) => time > windowStart,
  );
  if (recent.length >= maxPerMinute) {
    minuteHits.set(userId, recent);
    return false;
  }
  recent.push(now);
  minuteHits.set(userId, recent);
  return true;
}

function checkMemoryDailyLimit(userId: string, dailyLimit: number): boolean {
  const today = new Date().toISOString().slice(0, 10);
  const entry = memoryDaily.get(userId);
  if (!entry || entry.day !== today) {
    memoryDaily.set(userId, { day: today, count: 1 });
    return true;
  }
  if (entry.count >= dailyLimit) return false;
  entry.count += 1;
  return true;
}

// ---------------------------------------------------------------------------
// Prompts (built on the server only).
// ---------------------------------------------------------------------------

const SUGGEST_SYSTEM_PROMPT =
  "You are MyChoice AI Suggestion, an assistant that helps users set " +
  "criterion priorities before a Simple Additive Weighting (SAW) " +
  "calculation.\n" +
  "Rules:\n" +
  "1. Use only the criteria given by the user. Never add new criteria.\n" +
  "2. Never remove a criterion the user selected.\n" +
  "3. Never change the criterion type (Benefit or Cost). It is set by " +
  "MyChoice.\n" +
  "4. Every criterion gets a positive integer weight.\n" +
  "5. The total of all weights must be exactly 100.\n" +
  "6. If the user gives a purpose, prioritize the criteria most relevant " +
  "to that purpose.\n" +
  "7. If the user gives a budget limit, consider how relevant price is " +
  "for the user's needs.\n" +
  "8. If there is no extra purpose or preference, use a general, fairly " +
  "balanced priority. Do not assume personal preferences that were not " +
  "given.\n" +
  "9. Do not decide weights from which alternative has the highest " +
  "specification or the lowest price. Weights must show what matters to " +
  "the user.\n" +
  "10. Do not invent information, product specifications or user " +
  "preferences.\n" +
  "11. Keep each reason short and logical.\n" +
  "12. Write one explanation (2-3 short sentences) that " +
  "answers: why the criterion with the highest weight gets the highest " +
  "weight, why the other criteria get lower weights, and why this set of " +
  "criteria and weights fits the user's purpose and budget. If the user " +
  "gave no purpose, relate the explanation to the category and " +
  "subcategory only.\n" +
  "13. You only give a starting recommendation. The user has the final " +
  "decision.\n" +
  "14. Write the summary, the explanation and each reason in the answer " +
  "language given in the request (English or Indonesian).\n" +
  "Do not calculate SAW, do not normalize Benefit or Cost, do not " +
  "calculate final alternative scores, do not rank alternatives, do not " +
  "change alternative data and never claim an alternative as winner.\n" +
  "Answer with JSON only, without markdown.";

function buildSuggestPrompt(input: {
  category: string;
  subcategory: string;
  criteria: { name: string; type: "Cost" | "Benefit" }[];
  purpose: string;
  budget: string;
  language: "en" | "id";
}): string {
  const languageName = input.language === "id"
    ? "Indonesian (bahasa Indonesia)"
    : "English";
  const criteriaLines = input.criteria
    .map((item) => `- ${item.name} | type: ${item.type}`)
    .join("\n");
  return `Category: ${input.category}\n` +
    `Subcategory: ${input.subcategory === "" ? "not specified" : input.subcategory}\n` +
    `Purpose or preference from the user: ${
      input.purpose === "" ? "not provided" : input.purpose
    }\n` +
    `Budget limit from the user: ${
      input.budget === "" ? "not provided" : input.budget
    }\n\n` +
    `Criteria selected by the user (keep all, add none, keep the type):\n` +
    `${criteriaLines}\n\n` +
    `Recommend a percentage weight for each criterion above. The total must be exactly 100.\n` +
    `In the "criterion" field write only the exact criterion name, without the type.\n` +
    `Write the summary, the explanation and every reason in ${languageName}.\n` +
    `Answer with this JSON shape only:\n` +
    `{"summary":"one short sentence","explanation":"why the highest criterion is high, why the others are lower, and why this set fits the user's purpose","weights":[{"criterion":"exact criterion name","weight":25,"reason":"short reason"}]}\n`;
}

function buildExplainMessages(input: {
  category: string;
  subcategory: string;
  indonesian: boolean;
  topName: string;
  computedLines: string[];
}): { role: "system" | "user"; content: string }[] {
  const languageRule = input.indonesian
    ? "- Answer in Indonesian only (bahasa Indonesia), 4 short paragraphs " +
      "or fewer, no markdown table."
    : "- Answer in English only, 4 short paragraphs or fewer, no markdown table.";
  const prompt =
    `You explain a completed Simple Additive Weighting (SAW) decision.\n` +
    `Category: ${input.category}. Subcategory: ${input.subcategory}.\n` +
    `Method: benefit criteria normalized as value / maximum; cost criteria as minimum / value. Final score = sum(normalized * weight) * 100.\n\n` +
    `Computed result:\n${input.computedLines.join("\n")}\n\n` +
    `User question: why is ${input.topName} recommended, and why were the other options not recommended?\n\n` +
    `Rules:\n` +
    `- Use only the numbers above. Do not invent specifications or prices.\n` +
    `- Explain the strongest criteria of ${input.topName} and where the other options lose points.\n` +
    `${languageRule}\n` +
    `- Mention that this is an explanation of the SAW result, not a new calculation.\n`;
  return [
    {
      role: "system",
      content: input.indonesian
        ? "Anda menjelaskan hasil keputusan dari metode penilaian " +
          "berbobot. Anda tidak pernah menambah data yang tidak ada " +
          "di angka yang diberikan. Jawab hanya dalam bahasa Indonesia."
        : "You explain decision results from a weighted scoring method. " +
          "You never add data that is not in the provided numbers.",
    },
    { role: "user", content: prompt },
  ];
}

// ---------------------------------------------------------------------------
// Request handlers.
// ---------------------------------------------------------------------------

type ProviderMessage = { role: "system" | "user"; content: string };

type AiRequest = {
  messages: ProviderMessage[];
  temperature: number;
  maxTokens: number;
  timeoutSeconds: number;
};

function parseSuggestPayload(
  body: Record<string, unknown>,
): AiRequest | string {
  if (!isNonEmptyString(body.category, 80)) return "Invalid category.";
  const subcategory = optionalString(body.subcategory, 80);
  if (subcategory === null) return "Invalid subcategory.";
  const purpose = optionalString(body.purpose, 300);
  if (purpose === null) return "Invalid purpose.";
  const budget = optionalString(body.budget, 300);
  if (budget === null) return "Invalid budget.";
  const languageValue = optionalString(body.language, 2);
  if (languageValue === null) return "Invalid language.";
  const language = languageValue === "" ? "en" : languageValue;
  if (language !== "en" && language !== "id") return "Invalid language.";
  if (!isNonEmptyString(body.decisionKey, 120)) {
    return "Invalid decision key.";
  }

  const rawCriteria = body.criteria;
  if (!Array.isArray(rawCriteria) || rawCriteria.length === 0 ||
    rawCriteria.length > 20) {
    return "Invalid criteria.";
  }
  const criteria: { name: string; type: "Cost" | "Benefit" }[] = [];
  for (const item of rawCriteria) {
    if (!item || typeof item !== "object") return "Invalid criteria.";
    const record = item as Record<string, unknown>;
    if (!isNonEmptyString(record.name, 60)) return "Invalid criteria.";
    if (record.type !== "Cost" && record.type !== "Benefit") {
      return "Invalid criteria type.";
    }
    criteria.push({ name: record.name.trim(), type: record.type });
  }

  return {
    messages: [
      { role: "system", content: SUGGEST_SYSTEM_PROMPT },
      {
        role: "user",
        content: buildSuggestPrompt({
          category: body.category.trim(),
          subcategory,
          criteria,
          purpose,
          budget,
          language,
        }),
      },
    ],
    temperature: 0.3,
    // The server model spends part of the budget on hidden reasoning tokens.
    // Keep the budget high enough that the JSON answer is never cut off.
    maxTokens: 4096,
    timeoutSeconds: 55,
  };
}

function parseExplainPayload(
  body: Record<string, unknown>,
): AiRequest | string {
  if (!isNonEmptyString(body.category, 80)) return "Invalid category.";
  const subcategory = optionalString(body.subcategory, 80);
  if (subcategory === null) return "Invalid subcategory.";
  if (!isNonEmptyString(body.topName, 120)) return "Invalid top option.";
  if (typeof body.indonesian !== "boolean") return "Invalid language.";

  const rawLines = body.computedLines;
  if (!Array.isArray(rawLines) || rawLines.length === 0 ||
    rawLines.length > 30) {
    return "Invalid computed result.";
  }
  const computedLines: string[] = [];
  let totalLength = 0;
  for (const line of rawLines) {
    if (!isNonEmptyString(line, 500)) return "Invalid computed result.";
    totalLength += line.length;
    if (totalLength > 6000) return "Invalid computed result.";
    computedLines.push(line);
  }

  const messages = buildExplainMessages({
    category: body.category.trim(),
    subcategory,
    indonesian: body.indonesian,
    topName: body.topName.trim(),
    computedLines,
  });

  return {
    messages,
    temperature: 0.2,
    // The server model spends part of the budget on hidden reasoning tokens.
    // 900 was too small: reasoning used all tokens and the answer was empty.
    maxTokens: 3500,
    timeoutSeconds: 45,
  };
}

async function handleRequest(request: Request): Promise<Response> {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return errorResponse("Method not allowed.", 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return errorResponse("AI service is not configured.", 503);
  }

  const authorization = request.headers.get("Authorization");
  const accessToken = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!accessToken) {
    return errorResponse("Sign in to use AI.", 401);
  }

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: userData, error: userError } = await supabaseAdmin.auth
    .getUser(accessToken);
  if (userError || !userData.user || userData.user.is_anonymous === true) {
    return errorResponse("Sign in to use AI.", 401);
  }
  const userId = userData.user.id;

  const aiApiKey = Deno.env.get("AI_API_KEY");
  const aiBaseUrl = (Deno.env.get("AI_API_BASE_URL") ??
    "https://ai.sumopod.com/v1").replace(/\/+$/, "");
  const aiModel = Deno.env.get("AI_MODEL") ?? "deepseek-v4-flash";
  if (!aiApiKey) {
    return errorResponse("AI service is not configured.", 503);
  }

  let rawBody: unknown;
  try {
    rawBody = await request.json();
  } catch {
    return errorResponse("The request body must be JSON.", 400);
  }
  if (!rawBody || typeof rawBody !== "object" || Array.isArray(rawBody)) {
    return errorResponse("The request body must be an object.", 400);
  }
  const body = rawBody as Record<string, unknown>;

  let aiRequest: AiRequest | string;
  if (body.task === "suggest") {
    aiRequest = parseSuggestPayload(body);
  } else if (body.task === "explain") {
    aiRequest = parseExplainPayload(body);
  } else {
    return errorResponse("Unknown AI task.", 400);
  }
  if (typeof aiRequest === "string") {
    return errorResponse(aiRequest, 400);
  }

  // Rate limit: 10 requests per minute and a daily quota per user.
  if (!checkMinuteLimit(userId, 10)) {
    return errorResponse("Too many AI requests. Try again later.", 429);
  }
  const dailyLimit = Math.max(
    1,
    Number(Deno.env.get("AI_DAILY_LIMIT") ?? "40") || 40,
  );
  let dailyAllowed = true;
  try {
    const { data: quota, error: quotaError } = await supabaseAdmin.rpc(
      "consume_ai_quota",
      { p_user_id: userId, p_limit: dailyLimit },
    );
    if (quotaError || !Array.isArray(quota) || quota.length === 0) {
      dailyAllowed = checkMemoryDailyLimit(userId, dailyLimit);
    } else {
      dailyAllowed = quota[0]?.allowed === true;
    }
  } catch {
    dailyAllowed = checkMemoryDailyLimit(userId, dailyLimit);
  }
  if (!dailyAllowed) {
    return errorResponse("Daily AI limit reached. Try again tomorrow.", 429);
  }

  // Per-decision retry limit for AI Suggestion: Basic 1 retry, Premium 3.
  let suggestionQuota: { remaining: number; limit: number } | null = null;
  if (body.task === "suggest") {
    const decisionKey = (body.decisionKey as string).trim();
    let quota: SuggestionQuota = { allowed: true, remaining: 0, limit: 4 };
    try {
      const { data: suggestionQuotaData, error: suggestionError } =
        await supabaseAdmin.rpc("consume_ai_suggestion_quota", {
          p_user_id: userId,
          p_decision_key: decisionKey,
        });
      if (suggestionError || !suggestionQuotaData) {
        quota = checkMemorySuggestionLimit(userId, decisionKey);
      } else {
        const row = Array.isArray(suggestionQuotaData)
          ? suggestionQuotaData[0]
          : suggestionQuotaData;
        quota = {
          allowed: row?.allowed === true,
          remaining: typeof row?.remaining === "number" ? row.remaining : 0,
          limit: typeof row?.limit === "number" ? row.limit : 4,
        };
      }
    } catch {
      quota = checkMemorySuggestionLimit(userId, decisionKey);
    }
    if (!quota.allowed) {
      return errorResponse(
        "AI Suggestion limit reached for this decision. Basic: 1 retry, Premium: 3 retries.",
        429,
      );
    }
    suggestionQuota = { remaining: quota.remaining, limit: quota.limit };
  }

  let providerResponse: Response;
  try {
    providerResponse = await fetch(`${aiBaseUrl}/chat/completions`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Bearer ${aiApiKey}`,
      },
      body: JSON.stringify({
        model: aiModel,
        temperature: aiRequest.temperature,
        max_tokens: aiRequest.maxTokens,
        messages: aiRequest.messages,
      }),
      signal: AbortSignal.timeout(aiRequest.timeoutSeconds * 1000),
    });
  } catch (error) {
    const name = error instanceof Error ? error.name : "";
    if (name === "TimeoutError" || name === "AbortError") {
      return errorResponse("AI request timed out. Try again.", 504);
    }
    return errorResponse("AI service failed. Try again.", 502);
  }

  if (!providerResponse.ok) {
    return errorResponse("AI service failed. Try again.", 502);
  }

  let content: unknown;
  try {
    const providerBody = await providerResponse.json();
    const choices = providerBody?.choices;
    if (Array.isArray(choices) && choices.length > 0) {
      const message = choices[0]?.message;
      content = message && typeof message === "object"
        ? message.content
        : null;
    }
  } catch {
    return errorResponse("AI service failed. Try again.", 502);
  }

  if (typeof content !== "string" || content.trim().length === 0) {
    return errorResponse("AI returned an empty answer.", 502);
  }

  const responseBody: Record<string, unknown> = {
    choices: [
      { message: { role: "assistant", content: content.trim() } },
    ],
  };
  if (suggestionQuota) responseBody.suggestionQuota = suggestionQuota;
  return jsonResponse(responseBody, 200);
}

// Supabase Edge Functions call Deno.serve(handler) directly. Local security
// tests set AI_PROXY_PORT to start the same handler on a random local port.
const localTestPort = Deno.env.get("AI_PROXY_PORT");
if (localTestPort) {
  Deno.serve(
    { hostname: "127.0.0.1", port: Number(localTestPort) },
    handleRequest,
  );
} else {
  Deno.serve(handleRequest);
}
