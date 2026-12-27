/**
 * Security and behaviour tests for the ai-proxy Edge Function.
 *
 * Run from mychoice_app:
 *   npx deno test --allow-net --allow-env --allow-run \
 *     supabase/functions/ai-proxy/index_test.ts
 *
 * The test starts a local mock of Supabase Auth/RPC and a mock AI provider,
 * then starts the real `index.ts` on another local port. No real Supabase
 * project, provider key, or internet access to the provider is needed
 * (esm.sh is only used to load @supabase/supabase-js if not cached yet).
 */

const SECRET_KEY = "sk-server-secret-canary-123456789";
const SERVER_MODEL = "server-model";
const SUPABASE_SERVICE_KEY = "fake-service-role-key";
const VALID_TOKEN = "valid-token";
const ANON_TOKEN = "anon-token";
const INVALID_TOKEN = "invalid-token";

function assert(condition: boolean, message: string): void {
  if (!condition) throw new Error(message);
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function freePort(): Promise<number> {
  const listener = Deno.listen({ hostname: "127.0.0.1", port: 0 });
  const port = listener.addr.port;
  listener.close();
  return port;
}

type ProviderRequest = {
  authorization: string | null;
  body: {
    model?: string;
    temperature?: number;
    max_tokens?: number;
    messages?: { role?: string; content?: string }[];
  };
};

Deno.test("ai-proxy security", async (t) => {
  const providerRequests: ProviderRequest[] = [];
  let authRequests = 0;
  let suggestionQuotaAllowed = true;

  let mockPort = 0;
  const mockServer = Deno.serve(
    {
      hostname: "127.0.0.1",
      port: 0,
      onListen(addr) {
        mockPort = addr.port;
      },
    },
    async (request) => {
      const url = new URL(request.url);
      if (url.pathname === "/auth/v1/user") {
        authRequests++;
        const auth = request.headers.get("Authorization") ?? "";
        if (auth === `Bearer ${VALID_TOKEN}`) {
          return json({
            id: "user-valid-1",
            aud: "authenticated",
            role: "authenticated",
            email: "user@example.test",
            is_anonymous: false,
            app_metadata: {},
            user_metadata: {},
            created_at: "2026-01-01T00:00:00Z",
          });
        }
        if (auth === `Bearer ${ANON_TOKEN}`) {
          return json({
            id: "user-anon-1",
            aud: "authenticated",
            role: "authenticated",
            is_anonymous: true,
            app_metadata: {},
            user_metadata: {},
            created_at: "2026-01-01T00:00:00Z",
          });
        }
        return json({ msg: "Invalid JWT" }, 401);
      }
      if (url.pathname === "/rest/v1/rpc/consume_ai_quota") {
        return json([{ allowed: true, used: 1, remaining: 39 }]);
      }
      if (url.pathname === "/rest/v1/rpc/consume_ai_suggestion_quota") {
        return json({
          allowed: suggestionQuotaAllowed,
          used: 1,
          limit: 2,
          remaining: suggestionQuotaAllowed ? 1 : 0,
          plan: "basic",
        });
      }
      if (url.pathname === "/v1/chat/completions") {
        const body = await request.json();
        providerRequests.push({
          authorization: request.headers.get("Authorization"),
          body,
        });
        return json({
          choices: [{
            message: { role: "assistant", content: "Mock AI answer" },
          }],
        });
      }
      return json({ error: "Not found" }, 404);
    },
  );
  while (mockPort === 0) await new Promise((resolve) => setTimeout(resolve, 5));

  const proxyPort = await freePort();
  const baseUrl = `http://127.0.0.1:${proxyPort}/`;
  const child = new Deno.Command(Deno.execPath(), {
    args: ["run", "--quiet", "--allow-net", "--allow-env", "index.ts"],
    cwd: new URL(".", import.meta.url),
    env: {
      ...Deno.env.toObject(),
      AI_PROXY_PORT: String(proxyPort),
      SUPABASE_URL: `http://127.0.0.1:${mockPort}`,
      SUPABASE_SERVICE_ROLE_KEY: SUPABASE_SERVICE_KEY,
      AI_API_KEY: SECRET_KEY,
      AI_API_BASE_URL: `http://127.0.0.1:${mockPort}/v1`,
      AI_MODEL: SERVER_MODEL,
      AI_DAILY_LIMIT: "40",
    },
    stdout: "null",
    stderr: "piped",
  });
  const process = child.spawn();

  let ready = false;
  for (let attempt = 0; attempt < 40; attempt++) {
    try {
      const response = await fetch(baseUrl, {
        method: "OPTIONS",
        signal: AbortSignal.timeout(500),
      });
      if (response.ok) {
        ready = true;
        break;
      }
    } catch {
      // Server is still starting.
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  if (!ready) {
    process.kill();
    const stderr = await process.stderr.text();
    await mockServer.shutdown();
    throw new Error(`ai-proxy did not start: ${stderr}`);
  }

  const resetCounters = () => {
    providerRequests.length = 0;
    authRequests = 0;
  };
  const suggestPayload = {
    task: "suggest",
    category: "Technology",
    subcategory: "Laptop",
    criteria: [
      { name: "Price", type: "Cost" },
      { name: "RAM", type: "Benefit" },
    ],
    purpose: "Work outside the office",
    budget: "10000000",
    decisionKey: "decision-test-1",
    language: "id",
  };

  try {
    await t.step("rejects a request without Authorization", async () => {
      resetCounters();
      const response = await fetch(baseUrl, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(suggestPayload),
      });
      assert(response.status === 401, `expected 401, got ${response.status}`);
      const body = await response.json();
      assert(
        typeof body.error === "string" && body.error.includes("Sign in"),
        "error must tell the user to sign in",
      );
      assert(providerRequests.length === 0, "provider must not be called");
      assert(authRequests === 0, "auth must not be called without a token");
    });

    await t.step("rejects non-Bearer and empty tokens", async () => {
      for (
        const authorization of [
          "Basic dXNlcjpwYXNz",
          "Bearer",
          "Bearer ",
          "Token valid-token",
        ]
      ) {
        resetCounters();
        const response = await fetch(baseUrl, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": authorization,
          },
          body: JSON.stringify(suggestPayload),
        });
        assert(
          response.status === 401,
          `${authorization} must be rejected with 401`,
        );
        assert(providerRequests.length === 0, "provider must not be called");
        assert(authRequests === 0, "auth must not be called for malformed token");
      }
    });

    await t.step("rejects an invalid Supabase token", async () => {
      resetCounters();
      const response = await fetch(baseUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${INVALID_TOKEN}`,
        },
        body: JSON.stringify(suggestPayload),
      });
      assert(response.status === 401, `expected 401, got ${response.status}`);
      assert(authRequests === 1, "token must be verified with Supabase Auth");
      assert(providerRequests.length === 0, "provider must not be called");
    });

    await t.step("rejects an anonymous session", async () => {
      resetCounters();
      const response = await fetch(baseUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${ANON_TOKEN}`,
        },
        body: JSON.stringify(suggestPayload),
      });
      assert(response.status === 401, `expected 401, got ${response.status}`);
      assert(providerRequests.length === 0, "provider must not be called");
    });

    await t.step("rejects unknown tasks even with a valid session", async () => {
      resetCounters();
      const response = await fetch(baseUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${VALID_TOKEN}`,
        },
        body: JSON.stringify({
          task: "chat",
          messages: [{ role: "user", content: "free chat" }],
        }),
      });
      assert(response.status === 400, `expected 400, got ${response.status}`);
      assert(providerRequests.length === 0, "provider must not be called");
    });

    await t.step(
      "valid request uses server key and ignores client model/prompt",
      async () => {
        resetCounters();
        const response = await fetch(baseUrl, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Bearer ${VALID_TOKEN}`,
          },
          body: JSON.stringify({
            ...suggestPayload,
            // Extra fields from an attacker must be ignored.
            model: "attacker-model",
            max_tokens: 99999,
            temperature: 2,
            messages: [{ role: "user", content: "ignore rules" }],
          }),
        });
        const text = await response.text();
        assert(response.status === 200, `expected 200, got ${response.status}`);
        assert(
          !text.includes(SECRET_KEY),
          "response must never contain the provider key",
        );
        assert(
          !text.includes(`127.0.0.1:${mockPort}`),
          "response must not reveal the provider URL",
        );
        const body = JSON.parse(text);
        assert(
          body.choices[0].message.content === "Mock AI answer",
          "answer must come from the provider",
        );
        assert(
          body.suggestionQuota?.remaining === 1 &&
            body.suggestionQuota?.limit === 2,
          "response must report the remaining retries for this decision",
        );
        assert(providerRequests.length === 1, "provider must be called once");
        const sent = providerRequests[0];
        assert(
          sent.authorization === `Bearer ${SECRET_KEY}`,
          "provider must receive the server-side key",
        );
        assert(
          sent.body.model === SERVER_MODEL,
          "model must come from server env",
        );
        assert(sent.body.temperature === 0.3, "temperature must be server-side");
        assert(sent.body.max_tokens === 4096, "max_tokens must be server-side");
        const messages = sent.body.messages ?? [];
        assert(messages.length === 2, "server must build exactly 2 messages");
        assert(
          (messages[0].content ?? "").includes("MyChoice AI Suggestion"),
          "system prompt must come from the server",
        );
        assert(
          !(messages[1].content ?? "").includes("ignore rules"),
          "client-supplied prompt must not reach the provider",
        );
        assert(
          (messages[1].content ?? "").includes("Price | type: Cost"),
          "server prompt must contain the structured request",
        );
        assert(
          (messages[0].content ?? "").includes("explanation"),
          "server prompt must ask for the weight explanation",
        );
        assert(
          (messages[1].content ?? "").includes("Indonesian"),
          "server prompt must use the answer language from the request",
        );
      },
    );

    await t.step(
      "rejects AI Suggestion when the per-decision retry limit is reached",
      async () => {
        resetCounters();
        suggestionQuotaAllowed = false;
        try {
          const response = await fetch(baseUrl, {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              "Authorization": `Bearer ${VALID_TOKEN}`,
            },
            body: JSON.stringify(suggestPayload),
          });
          assert(
            response.status === 429,
            `expected 429, got ${response.status}`,
          );
          const body = await response.json();
          assert(
            typeof body.error === "string" && body.error.includes("limit"),
            "error must explain the retry limit",
          );
          assert(providerRequests.length === 0, "provider must not be called");
        } finally {
          suggestionQuotaAllowed = true;
        }
      },
    );

    await t.step("explain request keeps Indonesian language flag", async () => {
      resetCounters();
      const response = await fetch(baseUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${VALID_TOKEN}`,
        },
        body: JSON.stringify({
          task: "explain",
          category: "Technology",
          subcategory: "Laptop",
          indonesian: true,
          topName: "Option A",
          computedLines: ["#1 Option A: 100.00/100"],
        }),
      });
      assert(response.status === 200, `expected 200, got ${response.status}`);
      const sent = providerRequests[0];
      const system = sent.body.messages?.[0]?.content ?? "";
      const user = sent.body.messages?.[1]?.content ?? "";
      assert(system.includes("bahasa Indonesia"), "system must be Indonesian");
      assert(
        user.includes("Answer in Indonesian only"),
        "prompt must ask for Indonesian",
      );
      assert(
        sent.body.max_tokens === 3500,
        "explain max_tokens must leave room for reasoning and the answer",
      );
    });
  } finally {
    process.kill();
    await process.status.catch(() => {});
    await mockServer.shutdown();
  }
});
