/**
 * calculate-saw
 * -------------
 * Backend untuk perhitungan Simple Additive Weighting (SAW) linear max-min.
 *
 * Request body:
 * {
 *   "alternatives": [{ "id": "alt_0", "name": "Dell XPS 13", "values": { "price": 20784000 } }],
 *   "criteria": [{ "id": "price", "name": "Price", "type": "cost", "weight": 25 }],
 *   "weights": { "price": 25, "ram": 20 }   // opsional; menimpa criteria[].weight
 * }
 *
 * Rumus:
 *   benefit: r = x / max(x)
 *   cost   : r = min(x) / x
 *   skor   : sum(r * bobot/100) * 100
 *
 * Function ini tidak membaca atau menulis database. Tanpa JWT (verify_jwt =
 * false) karena hanya menghitung angka yang dikirim klien dan tidak menyimpan
 * data pengguna.
 */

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

type CriterionInput = {
  id?: unknown;
  name?: unknown;
  type?: unknown;
  weight?: unknown;
};

type AlternativeInput = {
  id?: unknown;
  name?: unknown;
  values?: unknown;
};

type ParsedCriterion = {
  id: string;
  name: string;
  type: "benefit" | "cost";
  weight: number;
};

type ParsedAlternative = {
  id: string;
  name: string;
  values: Record<string, number>;
};

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function round(value: number, places: number): number {
  const factor = 10 ** places;
  return Math.round(value * factor) / factor;
}

Deno.serve((request: Request) => {
  const startedAt = Date.now();

  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  return (async () => {
    let payload: {
      alternatives?: unknown;
      criteria?: unknown;
      weights?: unknown;
    };
    try {
      payload = await request.json();
    } catch {
      return jsonResponse({ error: "The request body must be JSON." }, 400);
    }

    if (!Array.isArray(payload.alternatives) || !Array.isArray(payload.criteria)) {
      return jsonResponse(
        { error: "alternatives and criteria must be arrays." },
        400,
      );
    }

    const weightOverrides =
      payload.weights && typeof payload.weights === "object"
        ? (payload.weights as Record<string, unknown>)
        : {};

    const criteria: ParsedCriterion[] = [];
    for (const raw of payload.criteria as CriterionInput[]) {
      if (!isNonEmptyString(raw.id) || !isNonEmptyString(raw.name)) {
        return jsonResponse(
          { error: "Every criterion needs an id and a name." },
          400,
        );
      }
      const type = raw.type === "cost" ? "cost" : "benefit";
      const override = weightOverrides[raw.id];
      const weight = Number(override ?? raw.weight);
      if (!Number.isFinite(weight) || weight < 0) {
        return jsonResponse(
          { error: `Criterion ${raw.id} has an invalid weight.` },
          400,
        );
      }
      criteria.push({
        id: raw.id.trim(),
        name: raw.name.trim(),
        type,
        weight,
      });
    }

    if (criteria.length === 0) {
      return jsonResponse({ error: "At least one criterion is required." }, 400);
    }

    const alternatives: ParsedAlternative[] = [];
    for (const raw of payload.alternatives as AlternativeInput[]) {
      if (!isNonEmptyString(raw.id) || !isNonEmptyString(raw.name)) {
        return jsonResponse(
          { error: "Every alternative needs an id and a name." },
          400,
        );
      }
      if (!raw.values || typeof raw.values !== "object") {
        return jsonResponse(
          { error: `Alternative ${raw.id} has no values.` },
          400,
        );
      }
      const values: Record<string, number> = {};
      for (const criterion of criteria) {
        const value = Number(
          (raw.values as Record<string, unknown>)[criterion.id],
        );
        if (!Number.isFinite(value) || value < 0) {
          return jsonResponse(
            {
              error:
                `Alternative ${raw.id} has no valid value for ${criterion.id}.`,
            },
            400,
          );
        }
        values[criterion.id] = value;
      }
      alternatives.push({ id: raw.id.trim(), name: raw.name.trim(), values });
    }

    if (alternatives.length === 0) {
      return jsonResponse({ error: "At least one alternative is required." }, 400);
    }

    // Total bobot harus 100. Klien sudah menormalisasi, tetapi backend tetap
    // memeriksa supaya hasil tidak diam-diam memakai bobot yang salah.
    const weightSum = criteria.reduce((sum, criterion) => sum + criterion.weight, 0);
    if (Math.abs(weightSum - 100) > 0.01) {
      return jsonResponse(
        { error: `Criteria weights must add up to 100 (got ${weightSum}).` },
        400,
      );
    }

    const maxByCriterion: Record<string, number> = {};
    const minByCriterion: Record<string, number> = {};
    for (const criterion of criteria) {
      const values = alternatives.map((alt) => alt.values[criterion.id]);
      maxByCriterion[criterion.id] = Math.max(...values);
      minByCriterion[criterion.id] = Math.min(...values);
    }

    for (const criterion of criteria) {
      if (
        criterion.type === "benefit" &&
        maxByCriterion[criterion.id] <= 0
      ) {
        return jsonResponse(
          {
            error:
              `Criterion ${criterion.id} cannot be normalized: all benefit values are zero.`,
          },
          400,
        );
      }
      if (criterion.type === "cost" && minByCriterion[criterion.id] <= 0) {
        return jsonResponse(
          {
            error:
              `Criterion ${criterion.id} cannot be normalized: a cost value is zero.`,
          },
          400,
        );
      }
    }

    const breakdown = alternatives.map((alternative) => {
      const rows = criteria.map((criterion) => {
        const raw = alternative.values[criterion.id];
        const normalized = criterion.type === "benefit"
          ? raw / maxByCriterion[criterion.id]
          : minByCriterion[criterion.id] / raw;
        // Samakan pembulatan dengan SAWCalculator Dart (normalisasi 3 angka,
        // kontribusi 4 angka) supaya hasil backend dan fallback lokal identik.
        const normalizedRounded = round(normalized, 3);
        const weightFraction = criterion.weight / 100;
        const weighted = normalizedRounded * weightFraction;
        return {
          criterion_id: criterion.id,
          criterion_name: criterion.name,
          type: criterion.type,
          raw_value: raw,
          normalized: normalizedRounded,
          weight: criterion.weight,
          weighted: round(weighted, 4),
          contribution: round(weighted * 100, 4),
        };
      });
      const score = rows.reduce((sum, row) => sum + row.weighted, 0) * 100;
      return {
        alternative_id: alternative.id,
        alternative_name: alternative.name,
        score: round(score, 2),
        criteria: rows,
      };
    });

    const ranking = [...breakdown]
      .sort((a, b) =>
        b.score - a.score ||
        a.alternative_name.localeCompare(b.alternative_name)
      )
      .map((row, index) => ({
        rank: index + 1,
        alternative_id: row.alternative_id,
        alternative_name: row.alternative_name,
        score: row.score,
      }));

    return jsonResponse(
      {
        algorithm_version: "saw-linear-max-min-1.0",
        calculated_at: new Date().toISOString(),
        server_duration_ms: Date.now() - startedAt,
        ranking,
        breakdown,
      },
      200,
    );
  })();
});
