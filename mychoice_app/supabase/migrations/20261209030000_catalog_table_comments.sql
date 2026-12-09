-- ============================================================
-- Komentar tabel agar tiga tabel berawalan catalog_ tidak
-- tertukar saat dibuka di Supabase Table Editor.
-- ============================================================
-- Latar belakang:
--   Table Editor menampilkan tiga tabel: catalog_options,
--   catalog_official_stores, dan catalog_price_snapshots.
--   Ketiganya bukan duplikat. Migration ini hanya menulis
--   deskripsi tabel (COMMENT), tidak mengubah data.
-- ============================================================

comment on table public.catalog_options is
  'SATU-SATUNYA tabel katalog yang dibaca aplikasi. Satu baris = satu barang: nama, spesifikasi, atribut, harga aktif, sumber, tanggal cek, status verifikasi. Tambah/ubah barang dan harga di sini.';

comment on table public.catalog_official_stores is
  'Tabel referensi: daftar situs official store per merek (brand, store_name, site_url). Dipakai edge function sync-catalog-prices. Jangan menambah barang di sini.';

comment on table public.catalog_price_snapshots is
  'Riwayat harga untuk audit: satu baris setiap kali harga dicek atau diubah. Terisi otomatis oleh sync-catalog-prices dan migration harga. Jangan menambah barang di sini.';

comment on column public.catalog_options.harga is
  'Harga tampil di aplikasi, dalam mata_uang yang tercatat (saat ini IDR).';
comment on column public.catalog_options.source_product_url is
  'URL halaman produk di official store, dipakai untuk mengecek ulang harga.';
comment on column public.catalog_options.price_checked_at is
  'Tanggal harga dibaca dari sumber resmi. Kosong = harga belum diverifikasi.';

do $$
begin
  raise notice 'Komentar tabel catalog_* diperbarui. Tidak ada data yang diubah.';
end
$$;
