-- ============================================================
-- Sumber harga & detail katalog yang bisa diperbarui (real time)
-- ============================================================
-- Tujuan:
--   1. Menyimpan asal harga (marketplace + nama official store + URL produk).
--   2. Menyimpan waktu terakhir harga dicek, sehingga aplikasi bisa
--      membedakan "harga resmi terverifikasi" dari "harga katalog awal".
--   3. Menyimpan riwayat snapshot harga agar perubahan harga bisa diaudit.
--
-- Catatan penting:
--   - Kolom source_* di bawah adalah REFERENSI toko resmi, bukan klaim bahwa
--     harga sudah dicek. Harga baru dianggap terverifikasi ketika
--     price_checked_at terisi (diisi oleh edge function sync-catalog-prices).
--   - Aplikasi tidak mengarang harga: selama price_checked_at NULL, UI
--     menampilkan label "harga katalog awal (belum diverifikasi)".
-- ============================================================

alter table public.catalog_options
  add column if not exists brand text,
  add column if not exists release_year smallint,
  add column if not exists source_marketplace text,
  add column if not exists source_store_name text,
  add column if not exists source_product_url text,
  add column if not exists price_checked_at timestamptz;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'ck_catalog_options_release_year'
      and conrelid = 'public.catalog_options'::regclass
  ) then
    alter table public.catalog_options
      add constraint ck_catalog_options_release_year
      check (release_year is null or release_year between 2000 and 2100);
  end if;
end
$$;

comment on column public.catalog_options.brand is
  'Merek produk, mis. Adidas, Samsung, Apple. NULL bila bukan produk bermerek.';
comment on column public.catalog_options.release_year is
  'Tahun rilis model. Dipakai untuk kurasi katalog 2017/2018-2026.';
comment on column public.catalog_options.source_marketplace is
  'Marketplace/sumber harga, mis. Shopee, Tokopedia, Official website.';
comment on column public.catalog_options.source_store_name is
  'Nama official store di marketplace, mis. adidas Official Store.';
comment on column public.catalog_options.source_product_url is
  'URL halaman produk di official store; dipakai untuk membuka/menyalin sumber.';
comment on column public.catalog_options.price_checked_at is
  'Waktu harga terakhir diambil dari sumber resmi. NULL = belum terverifikasi.';

-- Riwayat harga: satu baris setiap kali sync berhasil mengambil harga.
create table if not exists public.catalog_price_snapshots (
  id uuid primary key default gen_random_uuid(),
  catalog_option_id uuid not null
    references public.catalog_options(id_pilihan_katalog) on delete cascade,
  price_idr numeric(16, 2) not null check (price_idr >= 0),
  marketplace text,
  store_name text,
  product_url text,
  checked_at timestamptz not null default now()
);

create index if not exists idx_catalog_price_snapshots_option_checked
  on public.catalog_price_snapshots (catalog_option_id, checked_at desc);

alter table public.catalog_price_snapshots enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policy
    where polname = 'catalog_price_snapshots_read'
      and polrelid = 'public.catalog_price_snapshots'::regclass
  ) then
    create policy catalog_price_snapshots_read
      on public.catalog_price_snapshots
      for select
      to anon, authenticated
      using (true);
  end if;
end
$$;

grant select on public.catalog_price_snapshots to anon, authenticated;

comment on table public.catalog_price_snapshots is
  'Snapshot harga resmi per official store. Ditulis oleh edge function '
  'sync-catalog-prices (service role), dibaca aplikasi untuk audit harga.';

-- ============================================================
-- Referensi merek + official store
-- ============================================================
-- Ini hanya mengisi metadata sumber (nama toko resmi), BUKAN harga.
-- price_checked_at sengaja dibiarkan NULL sampai sync harga berjalan.
-- Nama toko dapat berbeda antar marketplace; perbarui lewat sync/admin bila
-- official store memakai nama lain.

update public.catalog_options
set brand = 'Apple',
    source_marketplace = coalesce(source_marketplace, 'Tokopedia'),
    source_store_name = coalesce(source_store_name, 'iBox Official Store')
where brand is null
  and (
    nama_pilihan ilike 'Apple %'
    or nama_pilihan ilike 'iPhone %'
    or nama_pilihan ilike 'iPad %'
    or nama_pilihan ilike 'MacBook %'
  );

update public.catalog_options
set brand = 'Samsung',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Samsung Official Store')
where brand is null and nama_pilihan ilike 'Samsung %';

update public.catalog_options
set brand = 'Xiaomi',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Xiaomi Official Store')
where brand is null
  and (nama_pilihan ilike 'Xiaomi %' or nama_pilihan ilike 'Poco %');

update public.catalog_options
set brand = 'OPPO',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'OPPO Official Store')
where brand is null and nama_pilihan ilike 'OPPO %';

update public.catalog_options
set brand = 'Vivo',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Vivo Official Store')
where brand is null and nama_pilihan ilike 'Vivo %';

update public.catalog_options
set brand = 'Realme',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Realme Official Store')
where brand is null and nama_pilihan ilike 'Realme %';

update public.catalog_options
set brand = 'OnePlus',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'OnePlus Official Store')
where brand is null and nama_pilihan ilike 'OnePlus %';

update public.catalog_options
set brand = 'ASUS',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'ASUS Official Store')
where brand is null
  and (nama_pilihan ilike 'ASUS %' or nama_pilihan ilike 'ROG %');

update public.catalog_options
set brand = 'Lenovo',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Lenovo Official Store')
where brand is null and nama_pilihan ilike 'Lenovo %';

update public.catalog_options
set brand = 'HP',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'HP Official Store')
where brand is null
  and (nama_pilihan ilike 'HP %' or nama_pilihan ilike 'HP OMEN %');

update public.catalog_options
set brand = 'Dell',
    source_marketplace = coalesce(source_marketplace, 'Tokopedia'),
    source_store_name = coalesce(source_store_name, 'Dell Official Store')
where brand is null
  and (nama_pilihan ilike 'Dell %' or nama_pilihan ilike 'Alienware %');

update public.catalog_options
set brand = 'Acer',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Acer Official Store')
where brand is null and nama_pilihan ilike 'Acer %';

update public.catalog_options
set brand = 'MSI',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'MSI Official Store')
where brand is null and nama_pilihan ilike 'MSI %';

update public.catalog_options
set brand = 'Huawei',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Huawei Official Store')
where brand is null and nama_pilihan ilike 'Huawei %';

update public.catalog_options
set brand = 'Microsoft',
    source_marketplace = coalesce(source_marketplace, 'Tokopedia'),
    source_store_name = coalesce(source_store_name, 'Microsoft Official Store')
where brand is null and nama_pilihan ilike 'Microsoft %';

update public.catalog_options
set brand = 'LG',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'LG Official Store')
where brand is null and nama_pilihan ilike 'LG %';

update public.catalog_options
set brand = 'BenQ',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'BenQ Official Store')
where brand is null and nama_pilihan ilike 'BenQ %';

update public.catalog_options
set brand = 'Philips',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Philips Official Store')
where brand is null and nama_pilihan ilike 'Philips %';

update public.catalog_options
set brand = 'Nike',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Nike Official Store')
where brand is null and nama_pilihan ilike 'Nike %';

update public.catalog_options
set brand = 'Adidas',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'adidas Official Store')
where brand is null and nama_pilihan ilike 'Adidas %';

update public.catalog_options
set brand = 'New Balance',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'New Balance Official Store')
where brand is null and nama_pilihan ilike 'New Balance %';

update public.catalog_options
set brand = 'Converse',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Converse Official Store')
where brand is null and nama_pilihan ilike 'Converse %';

update public.catalog_options
set brand = 'Vans',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Vans Official Store')
where brand is null and nama_pilihan ilike 'Vans %';

update public.catalog_options
set brand = 'PUMA',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'PUMA Official Store')
where brand is null and nama_pilihan ilike 'Puma %';

update public.catalog_options
set brand = 'ASICS',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'ASICS Official Store')
where brand is null and nama_pilihan ilike 'Asics %';

update public.catalog_options
set brand = 'HOKA',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'HOKA Official Store')
where brand is null and nama_pilihan ilike 'Hoka %';

update public.catalog_options
set brand = 'Dr. Martens',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Dr. Martens Official Store')
where brand is null and nama_pilihan ilike 'Dr. Martens %';

update public.catalog_options
set brand = 'Birkenstock',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Birkenstock Official Store')
where brand is null and nama_pilihan ilike 'Birkenstock %';

update public.catalog_options
set brand = 'UNIQLO',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'UNIQLO Official Store')
where brand is null and nama_pilihan ilike 'Uniqlo %';

update public.catalog_options
set brand = 'H&M',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'H&M Official Store')
where brand is null and nama_pilihan ilike 'H&M %';

update public.catalog_options
set brand = 'Zara',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Zara Official Store')
where brand is null and nama_pilihan ilike 'Zara %';

update public.catalog_options
set brand = 'Mango',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Mango Official Store')
where brand is null and nama_pilihan ilike 'Mango %';

update public.catalog_options
set brand = 'The North Face',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'The North Face Official Store')
where brand is null and nama_pilihan ilike 'The North Face %';

update public.catalog_options
set brand = 'Columbia',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Columbia Official Store')
where brand is null and nama_pilihan ilike 'Columbia %';

update public.catalog_options
set brand = 'Ray-Ban',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Ray-Ban Official Store')
where brand is null and nama_pilihan ilike 'Ray-Ban %';

update public.catalog_options
set brand = 'Casio',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Casio Official Store')
where brand is null and nama_pilihan ilike 'Casio %';

update public.catalog_options
set brand = 'Seiko',
    source_marketplace = coalesce(source_marketplace, 'Shopee'),
    source_store_name = coalesce(source_store_name, 'Seiko Official Store')
where brand is null and nama_pilihan ilike 'Seiko %';

-- Index bantu untuk rekomendasi harga termurah per subkategori.
create index if not exists idx_catalog_options_price_checked
  on public.catalog_options (id_sub_kategori, price_checked_at desc, harga);

comment on index public.idx_catalog_options_price_checked is
  'Mempercepat pencarian harga terverifikasi/termurah per subkategori.';
