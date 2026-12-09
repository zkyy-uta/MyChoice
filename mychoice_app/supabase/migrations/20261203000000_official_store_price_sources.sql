-- ============================================================
-- Sumber harga = situs official store merek (bukan marketplace)
-- ============================================================
-- Tujuan:
--   1. Menyimpan daftar situs official store per merek (samsung.com,
--      apple.com, mi.co.id, vivo.com, dst.) sebagai satu-satunya acuan
--      sumber harga & detail produk.
--   2. Mengarahkan setiap baris `catalog_options` ke situs official store
--      mereknya, bukan ke Shopee/Tokopedia/Lazada.
--
-- Catatan penting:
--   - Migration ini TIDAK mengubah angka harga. Harga baru dianggap resmi
--     setelah diambil dari situs official store lewat edge function
--     `sync-catalog-prices`.
--   - Karena sumber berpindah dari marketplace ke situs merek,
--     `price_checked_at` direset ke NULL agar harga lama tidak lagi
--     dilabeli "harga resmi". UI akan menampilkan "Initial catalog price"
--     sampai sync berikutnya mengisi harga dari official store.
-- ============================================================

create table if not exists public.catalog_official_stores (
  brand text primary key,
  store_name text not null,
  marketplace_label text not null,
  site_url text not null,
  updated_at timestamptz not null default now()
);

comment on table public.catalog_official_stores is
  'Situs official store per merek. Menjadi acuan sumber harga & detail produk.';
comment on column public.catalog_official_stores.marketplace_label is
  'Label singkat yang tampil di aplikasi, mis. samsung.com.';
comment on column public.catalog_official_stores.site_url is
  'URL halaman official store merek (halaman produk bila tersedia).';

alter table public.catalog_official_stores enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policy
    where polname = 'catalog_official_stores_read'
      and polrelid = 'public.catalog_official_stores'::regclass
  ) then
    create policy catalog_official_stores_read
      on public.catalog_official_stores
      for select
      to anon, authenticated
      using (true);
  end if;
end
$$;

grant select on public.catalog_official_stores to anon, authenticated;

insert into public.catalog_official_stores
  (brand, store_name, marketplace_label, site_url)
values
  ('Apple', 'Apple Official Store', 'apple.com', 'https://www.apple.com/id/'),
  ('Samsung', 'Samsung Official Store', 'samsung.com', 'https://www.samsung.com/id/'),
  ('Google', 'Google Store', 'store.google.com', 'https://store.google.com/id'),
  ('Xiaomi', 'Xiaomi Official Store', 'mi.co.id', 'https://www.mi.co.id/id/'),
  ('Poco', 'POCO Official Store', 'mi.co.id', 'https://www.mi.co.id/id/'),
  ('OPPO', 'OPPO Official Store', 'oppo.com', 'https://www.oppo.com/id/'),
  ('Vivo', 'vivo Official Store', 'vivo.com', 'https://www.vivo.com/id/'),
  ('Realme', 'realme Official Store', 'realme.com', 'https://www.realme.com/id/'),
  ('OnePlus', 'OnePlus Official Store', 'oneplus.com', 'https://www.oneplus.com/id/'),
  ('ASUS', 'ASUS Official Store', 'asus.com', 'https://www.asus.com/id/'),
  ('Lenovo', 'Lenovo Official Store', 'lenovo.com', 'https://www.lenovo.com/id/id/'),
  ('HP', 'HP Official Store', 'hp.com', 'https://www.hp.com/id-id/'),
  ('Dell', 'Dell Official Store', 'dell.com', 'https://www.dell.com/id-id'),
  ('Acer', 'Acer Official Store', 'acer.com', 'https://www.acer.com/id-id'),
  ('MSI', 'MSI Official Store', 'msi.com', 'https://id.msi.com/'),
  ('Huawei', 'HUAWEI Official Store', 'huawei.com', 'https://consumer.huawei.com/id/'),
  ('Microsoft', 'Microsoft Store', 'microsoft.com', 'https://www.microsoft.com/id-id/'),
  ('LG', 'LG Official Store', 'lg.com', 'https://www.lg.com/id/'),
  ('BenQ', 'BenQ Official Store', 'benq.com', 'https://www.benq.com/id-id/'),
  ('Philips', 'Philips Official Store', 'philips.co.id', 'https://www.philips.co.id/'),
  ('Nike', 'Nike Official Store', 'nike.com', 'https://www.nike.com/id/'),
  ('Adidas', 'adidas Official Store', 'adidas.co.id', 'https://www.adidas.co.id/'),
  ('New Balance', 'New Balance Official Store', 'newbalance.co.id', 'https://www.newbalance.co.id/'),
  ('Converse', 'Converse Official Store', 'converse.id', 'https://www.converse.id/'),
  ('Vans', 'Vans Official Store', 'vans.co.id', 'https://www.vans.co.id/'),
  ('PUMA', 'PUMA Official Store', 'puma.com', 'https://id.puma.com/'),
  ('ASICS', 'ASICS Official Store', 'asics.com', 'https://www.asics.com/id/id/'),
  ('HOKA', 'HOKA Official Store', 'hoka.com', 'https://www.hoka.com/en/id/'),
  ('Dr. Martens', 'Dr. Martens Official Store', 'drmartens.com', 'https://www.drmartens.com/id/id/'),
  ('Birkenstock', 'BIRKENSTOCK Official Store', 'birkenstock.com', 'https://www.birkenstock.com/id/'),
  ('UNIQLO', 'UNIQLO Official Store', 'uniqlo.com', 'https://www.uniqlo.com/id/'),
  ('H&M', 'H&M Official Store', 'hm.com', 'https://www2.hm.com/id_id/'),
  ('Zara', 'Zara Official Store', 'zara.com', 'https://www.zara.com/id/'),
  ('Mango', 'Mango Official Store', 'mango.com', 'https://shop.mango.com/id'),
  ('The North Face', 'The North Face Official Store', 'thenorthface.co.id', 'https://www.thenorthface.co.id/'),
  ('Columbia', 'Columbia Official Store', 'columbia.com', 'https://www.columbia.com/'),
  ('Ray-Ban', 'Ray-Ban Official Store', 'ray-ban.com', 'https://www.ray-ban.com/indonesia'),
  ('Casio', 'Casio Official Store', 'casio.com', 'https://www.casio.com/id/'),
  ('Seiko', 'Seiko Official Store', 'seikowatches.com', 'https://www.seikowatches.com/id-id')
on conflict (brand) do update
set store_name = excluded.store_name,
    marketplace_label = excluded.marketplace_label,
    site_url = excluded.site_url,
    updated_at = now();

-- Arahkan semua baris katalog ke situs official store mereknya.
-- Harga lama tidak diklaim resmi lagi (price_checked_at = NULL) karena
-- sumbernya berubah dari marketplace ke situs merek.
update public.catalog_options as c
set source_marketplace = s.marketplace_label,
    source_store_name = s.store_name,
    source_product_url = s.site_url,
    price_checked_at = null
from public.catalog_official_stores as s
where c.brand is not null
  and lower(c.brand) = lower(s.brand);

-- Halaman produk spesifik yang sudah terverifikasi di situs resmi.
update public.catalog_options
set source_product_url = 'https://www.samsung.com/id/smartphones/galaxy-s24-ultra/'
where nama_pilihan ilike 'Samsung Galaxy S24 Ultra%';

update public.catalog_options
set source_product_url = 'https://www.samsung.com/id/smartphones/galaxy-s23/'
where nama_pilihan ilike 'Samsung Galaxy S23%'
  and nama_pilihan not ilike 'Samsung Galaxy S23 Ultra%';

update public.catalog_options
set source_product_url = 'https://www.samsung.com/id/smartphones/galaxy-a/galaxy-a55-5g-awesome-iceblue-256gb-sm-a556elbcxid/'
where nama_pilihan ilike 'Samsung Galaxy A55%';

update public.catalog_options
set source_product_url = 'https://www.mi.co.id/id/product/xiaomi-14'
where nama_pilihan ilike 'Xiaomi 14'
  and nama_pilihan not ilike 'Xiaomi 14 Pro%';

update public.catalog_options
set source_product_url = 'https://www.mi.co.id/id/product/poco-x6-pro'
where nama_pilihan ilike 'Poco X6 Pro%';

update public.catalog_options
set source_product_url = 'https://www.vivo.com/id/products/x100pro'
where nama_pilihan ilike 'Vivo X100 Pro%';

update public.catalog_options
set source_product_url = 'https://www.apple.com/id/iphone-15-pro/'
where nama_pilihan ilike 'iPhone 15 Pro%';

update public.catalog_options
set source_product_url = 'https://www.apple.com/id/iphone-15/'
where nama_pilihan ilike 'iPhone 15'
  and nama_pilihan not ilike 'iPhone 15 Pro%';

-- Label sumber: situs official store, bukan marketplace.
comment on column public.catalog_options.source_marketplace is
  'Situs official store merek, mis. samsung.com, apple.com, mi.co.id.';
comment on column public.catalog_options.source_store_name is
  'Nama official store merek, mis. Samsung Official Store.';
comment on column public.catalog_options.source_product_url is
  'URL halaman produk di situs official store merek.';
