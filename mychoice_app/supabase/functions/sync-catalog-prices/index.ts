import { createClient } from "@supabase/supabase-js";

/**
 * sync-catalog-prices
 * -------------------
 * Menyinkronkan harga + sumber (official store merek) ke tabel
 * `catalog_options`, lalu menyimpan snapshot ke `catalog_price_snapshots`.
 *
 * Dua cara pakai:
 *   1. POST body { items: [...] }  -> admin memasukkan hasil pengecekan manual.
 *   2. POST body {}                -> server mengambil feed dari env
 *      CATALOG_PRICE_FEED_URL (dipakai untuk sync terjadwal / real time).
 *
 * Format item:
 *   {
 *     "catalog_option_id": "uuid",        // opsional
 *     "nama_pilihan": "Adidas Samba OG",  // dipakai bila id tidak ada
 *     "subcategory": "Shoes",             // opsional, membantu pencocokan
 *     "price_idr": 1899000,
 *     "marketplace": "adidas.co.id",      // domain situs resmi, atau nama toko
 *     "store_name": "adidas Official Store",
 *     "product_url": "https://...",
 *     "note": "Harga promo ...",          // opsional
 *     "checked_at": "2026-11-27T10:00:00Z" // opsional
 *   }
 *
 * Aturan status verifikasi:
 *   - `verified` HANYA bila domain `product_url` (atau `marketplace` bila
 *     berupa domain) cocok dengan situs resmi merek pada tabel
 *     `catalog_official_stores` — dan mereknya sama dengan merek item.
 *   - Item dari marketplace (Shopee, Tokopedia, Blibli, dll.) tetap disimpan,
 *     tetapi berstatus `unverified` dengan catatan bahwa harganya bukan dari
 *     situs resmi merek. `price_checked_at` hanya diisi untuk harga resmi;
 *     waktu cek harga non-resmi tetap tercatat di catatan + snapshot.
 *
 * Hanya admin yang boleh memanggil function ini. Feed eksternal harus berisi
 * data resmi dari situs official store merek; jangan mengisi harga tebakan.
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

type PriceItem = {
  catalog_option_id?: string;
  nama_pilihan?: string;
  subcategory?: string;
  price_idr?: number;
  marketplace?: string;
  store_name?: string;
  product_url?: string;
  note?: string;
  checked_at?: string;
};

type OfficialStore = {
  brand: string;
  host: string;
};

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

/** Hostname dari URL lengkap, mis. https://www.nike.com/id/... -> nike.com */
function hostFromUrl(value?: string | null): string | null {
  if (!isNonEmptyString(value)) return null;
  try {
    const url = new URL(value.trim());
    if (url.protocol !== "http:" && url.protocol !== "https:") return null;
    return url.hostname.toLowerCase().replace(/^www\./, "");
  } catch {
    return null;
  }
}

/** Hostname dari nilai yang mungkin hanya domain, mis. "nike.com". */
function hostFromDomainLike(value?: string | null): string | null {
  if (!isNonEmptyString(value)) return null;
  const raw = value.trim().toLowerCase();
  if (!raw.includes(".") || /\s/.test(raw)) return null;
  try {
    return new URL(`https://${raw}`).hostname.replace(/^www\./, "");
  } catch {
    return null;
  }
}

/** True bila `host` adalah domain resmi itu sendiri atau subdomainnya. */
function hostMatches(host: string, officialHost: string): boolean {
  return host === officialHost || host.endsWith(`.${officialHost}`);
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const accessToken = request.headers
    .get("Authorization")
    ?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!accessToken) {
    return jsonResponse({ error: "Authentication is required." }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: "Price sync is not configured." }, 500);
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: authData, error: authError } = await admin.auth.getUser(
    accessToken,
  );
  if (authError || !authData.user) {
    return jsonResponse({ error: "The login session is invalid or expired." }, 401);
  }

  const { data: actor, error: actorError } = await admin
    .from("users")
    .select("role,status_akun")
    .eq("id_pengguna", authData.user.id)
    .maybeSingle();
  if (actorError) {
    return jsonResponse({ error: "Could not verify administrator access." }, 500);
  }
  if (!actor || actor.role !== "admin" || actor.status_akun !== "aktif") {
    return jsonResponse({ error: "Administrator access is required." }, 403);
  }

  let payload: { items?: unknown } = {};
  try {
    payload = await request.json();
  } catch {
    payload = {};
  }

  let items: PriceItem[] = [];
  if (Array.isArray(payload.items)) {
    items = payload.items as PriceItem[];
  } else {
    const feedUrl = Deno.env.get("CATALOG_PRICE_FEED_URL");
    if (!feedUrl) {
      return jsonResponse(
        {
          error:
            "No items were sent and CATALOG_PRICE_FEED_URL is not configured.",
        },
        400,
      );
    }
    const feedToken = Deno.env.get("CATALOG_PRICE_FEED_TOKEN");
    const feedResponse = await fetch(feedUrl, {
      headers: feedToken ? { Authorization: `Bearer ${feedToken}` } : {},
    });
    if (!feedResponse.ok) {
      return jsonResponse(
        { error: `Price feed returned HTTP ${feedResponse.status}.` },
        502,
      );
    }
    const feed = await feedResponse.json();
    const feedItems = Array.isArray(feed) ? feed : feed?.items;
    if (!Array.isArray(feedItems)) {
      return jsonResponse(
        { error: "The price feed must be an array or { items: [...] }." },
        502,
      );
    }
    items = feedItems as PriceItem[];
  }

  if (items.length === 0) {
    return jsonResponse({ updated: 0, failed: 0, results: [] }, 200);
  }

  // Daftar domain resmi per merek. Status `verified` hanya diberikan bila
  // domain harga cocok dengan salah satu situs ini.
  const { data: storeRows, error: storeError } = await admin
    .from("catalog_official_stores")
    .select("brand,site_url");
  if (storeError) {
    return jsonResponse(
      { error: "Could not load the official store directory." },
      500,
    );
  }
  const officialStores: OfficialStore[] = (storeRows ?? [])
    .map((row) => {
      const host = hostFromUrl(row.site_url as string);
      const brand = isNonEmptyString(row.brand) ? row.brand.trim() : "";
      return host && brand ? { brand, host } : null;
    })
    .filter((store): store is OfficialStore => store !== null);

  let updated = 0;
  let failed = 0;
  let unverified = 0;
  const results: Array<Record<string, unknown>> = [];

  for (const item of items) {
    const price = Number(item.price_idr);
    if (
      !Number.isFinite(price) ||
      price < 0 ||
      !isNonEmptyString(item.marketplace) ||
      !isNonEmptyString(item.store_name)
    ) {
      failed += 1;
      results.push({
        name: item.nama_pilihan ?? item.catalog_option_id ?? null,
        error: "INVALID_ITEM",
      });
      continue;
    }

    let optionId = isNonEmptyString(item.catalog_option_id)
      ? item.catalog_option_id
      : null;
    let optionBrand: string | null = null;

    if (!optionId) {
      if (!isNonEmptyString(item.nama_pilihan)) {
        failed += 1;
        results.push({ name: null, error: "NAME_REQUIRED" });
        continue;
      }
      const { data: matches, error: matchError } = await admin
        .from("catalog_options")
        .select(
          "id_pilihan_katalog,nama_pilihan,brand,subcategories(nama_sub_kategori)",
        )
        .ilike("nama_pilihan", item.nama_pilihan.trim())
        .limit(10);
      if (matchError) {
        failed += 1;
        results.push({ name: item.nama_pilihan, error: "LOOKUP_FAILED" });
        continue;
      }
      const wantedSub = item.subcategory?.trim().toLowerCase();
      const match = (matches ?? []).find((row) => {
        if (!wantedSub) return true;
        const sub = row.subcategories as { nama_sub_kategori?: string } | null;
        return sub?.nama_sub_kategori?.trim().toLowerCase() === wantedSub;
      });
      optionId = (match?.id_pilihan_katalog as string | undefined) ?? null;
      optionBrand = isNonEmptyString(match?.brand)
        ? (match?.brand as string).trim()
        : null;
      if (!optionId) {
        failed += 1;
        results.push({ name: item.nama_pilihan, error: "OPTION_NOT_FOUND" });
        continue;
      }
    }

    if (!optionBrand) {
      const { data: optionRow, error: brandError } = await admin
        .from("catalog_options")
        .select("brand")
        .eq("id_pilihan_katalog", optionId)
        .maybeSingle();
      if (brandError) {
        failed += 1;
        results.push({ name: item.nama_pilihan, error: "LOOKUP_FAILED" });
        continue;
      }
      optionBrand = isNonEmptyString(optionRow?.brand)
        ? (optionRow?.brand as string).trim()
        : null;
    }

    const checkedAt = isNonEmptyString(item.checked_at)
      ? item.checked_at
      : new Date().toISOString();
    const checkedDate = checkedAt.slice(0, 10);

    const host =
      hostFromUrl(item.product_url) ?? hostFromDomainLike(item.marketplace);
    const officialMatch = host
      ? officialStores.find(
          (store) =>
            hostMatches(host, store.host) &&
            (optionBrand == null ||
              store.brand.toLowerCase() === optionBrand.toLowerCase()),
        )
      : undefined;
    const isVerified = officialMatch !== undefined;

    // Catatan selalu menjelaskan asal harga, terutama saat bukan situs resmi.
    const note = isNonEmptyString(item.note)
      ? item.note.trim()
      : isVerified
        ? `Harga diambil dari situs resmi ${officialMatch!.brand} (${officialMatch!.host}), dicek ${checkedDate}.`
        : `Harga dari ${item.store_name.trim()} (${host ?? item.marketplace.trim()}), `
          + `bukan situs resmi merek; belum terverifikasi (dicek ${checkedDate}).`;

    const { error: updateError } = await admin
      .from("catalog_options")
      .update({
        harga: price,
        mata_uang: "IDR",
        source_marketplace: item.marketplace.trim(),
        source_store_name: item.store_name.trim(),
        source_product_url: item.product_url?.trim() || null,
        // Hanya harga dari situs resmi merek yang punya tanggal cek resmi.
        price_checked_at: isVerified ? checkedAt : null,
        price_verification_status: isVerified ? "verified" : "unverified",
        price_note: note,
      })
      .eq("id_pilihan_katalog", optionId);

    if (updateError) {
      failed += 1;
      results.push({ name: item.nama_pilihan, error: "UPDATE_FAILED" });
      continue;
    }

    const { error: snapshotError } = await admin
      .from("catalog_price_snapshots")
      .insert({
        catalog_option_id: optionId,
        price_idr: price,
        marketplace: item.marketplace.trim(),
        store_name: item.store_name.trim(),
        product_url: item.product_url?.trim() || null,
        checked_at: checkedAt,
      });

    if (snapshotError) {
      // Harga utama sudah diperbarui; snapshot gagal tetap dilaporkan.
      failed += 1;
      results.push({ name: item.nama_pilihan, error: "SNAPSHOT_FAILED" });
      continue;
    }

    updated += 1;
    if (!isVerified) unverified += 1;
    results.push({
      name: item.nama_pilihan,
      status: isVerified ? "UPDATED" : "UPDATED_UNVERIFIED",
      verified: isVerified,
      ...(isVerified
        ? { official_store: officialMatch!.host }
        : { reason: "NOT_OFFICIAL_STORE" }),
    });
  }

  return jsonResponse({ updated, failed, unverified, results }, 200);
});
