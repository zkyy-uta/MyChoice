# Supabase MyChoice — Catatan Skema

Berkas ini menjawab satu kebingungan yang sering muncul saat membuka
Supabase Table Editor: **kenapa ada tiga tabel berawalan `catalog_`?**

Ketiganya bukan duplikat. Masing-masing punya satu tugas.

| Tabel | Dibaca aplikasi? | Fungsi | Diisi manual? |
|---|---|---|---|
| `catalog_options` | **Ya** (hanya tabel ini) | Satu baris = satu barang katalog: nama, spesifikasi, `atribut` (jsonb), harga, mata uang, sumber, tanggal cek, status verifikasi | Ya |
| `catalog_official_stores` | Tidak | Daftar situs official store per merek (`brand`, `store_name`, `marketplace_label`, `site_url`), dipakai edge function untuk mencocokkan sumber | Tidak (referensi) |
| `catalog_price_snapshots` | Tidak | Riwayat harga: satu baris setiap kali harga dicek atau diubah (audit) | Tidak (otomatis saat sync) |

## Aturan singkat

1. Untuk melihat atau mengubah **barang dan harga**, buka `catalog_options`.
2. Untuk melihat **situs resmi per merek**, buka `catalog_official_stores`.
3. Untuk melihat **riwayat harga**, buka `catalog_price_snapshots`.
4. Jangan menambah barang baru ke dua tabel pendukung.

Alur data:

```
situs official store
        │  (dicek manual, atau lewat edge function sync-catalog-prices)
        ▼
catalog_options  ──►  aplikasi Flutter
        │
        └──────────►  catalog_price_snapshots (riwayat/audit)

catalog_official_stores ──► acuan URL & nama toko untuk fungsi sync
```

## Kolom penting di `catalog_options`

| Kolom | Arti |
|---|---|
| `harga`, `mata_uang` | Harga tampil dan mata uangnya (`IDR`) |
| `source_marketplace` | Domain sumber, mis. `nike.com` |
| `source_store_name` | Nama official store, mis. `Nike Official Store` |
| `source_product_url` | URL halaman produk |
| `price_checked_at` | Tanggal harga dibaca dari sumber |
| `price_verification_status` | `verified` atau `unverified` |
| `price_note` | Catatan varian/acuan harga |

## Menjalankan migration

Urutan file mengikuti nama (timestamp). Jalankan lewat Supabase SQL Editor
sesuai urutan, atau:

```bash
supabase db push
```

Migration yang menambah data katalog dan harga terbaru:
`20261209020000_official_details_fashion_education.sql`.

Catatan: migration ini hanya menulis data. Migration tidak mengambil data dari
internet. Angka di dalamnya adalah hasil pengecekan manual ke halaman resmi,
dan setiap baris menyimpan URL serta tanggal cek.

## Edge function

`functions/sync-catalog-prices` memperbarui `catalog_options` dan menulis
snapshot. Function ini tidak mengarang harga: item yang tidak ada di kiriman
akan dilewati dan dilaporkan gagal.

`functions/ai-proxy` adalah satu-satunya jalur panggilan AI dari aplikasi.
API key provider hanya disimpan sebagai secret server (`AI_API_KEY`,
`AI_API_BASE_URL`, `AI_MODEL`), bukan di aplikasi. Function memeriksa token
login pengguna dan membatasi pemakaian per pengguna.

```bash
supabase secrets set \
  --project-ref mwthzxveegbjpiujolzb \
  AI_API_KEY=sk-xxxx \
  AI_API_BASE_URL=https://ai.sumopod.com/v1 \
  AI_MODEL=deepseek-v4-flash
supabase functions deploy ai-proxy --project-ref mwthzxveegbjpiujolzb
```

Migration `20261223000000_ai_usage_rate_limit.sql` menambah tabel kuota harian
`ai_usage` dan RPC `consume_ai_quota`. Migration ini belum diterapkan ke
database remote.

Dokumen penjelasan lengkap: [`../../SUMBER_DATA_DAN_HARGA_REAL_TIME.md`](../../SUMBER_DATA_DAN_HARGA_REAL_TIME.md)
untuk katalog, dan [`../docs/AI_SAW_IMPLEMENTATION.md`](../docs/AI_SAW_IMPLEMENTATION.md)
untuk alur AI dan keamanannya.
