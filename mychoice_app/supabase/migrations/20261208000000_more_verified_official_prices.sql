-- ============================================================
-- Tambahan harga yang terverifikasi di situs official store merek
-- ============================================================
-- Hanya item yang halaman produk resminya benar-benar menampilkan
-- harga Rupiah saat dicek (7 Desember 2026) yang diisi. Item lain
-- dibiarkan `unverified` dengan angka estimasi katalog.
--
--   - ASUS VivoBook 15        -> ASUS Vivobook 15 (A1504), Rp 13.299.000
--   - HP Envy x360            -> HP Envy x360 14 2-in-1 (9W3G5PA),
--                                Rp 19.509.000 (harga normal Rp 29.509.000)
--   - Uniqlo Linen Dress      -> Linen Blend Tiered Dress Sleeveless (482788),
--                                Rp 399.000 (harga promo, normal Rp 699.000)
--
-- Model acuan dan harga normal/promo dicatat di `price_note` supaya
-- angka tidak diklaim sebagai harga semua varian.
-- ============================================================

update public.catalog_options as c
set harga = v.price_idr,
    mata_uang = 'IDR',
    source_marketplace = v.domain,
    source_store_name = v.store_name,
    source_product_url = v.product_url,
    price_checked_at = v.checked_at,
    price_verification_status = 'verified',
    price_note = v.note
from (
  values
    (
      'ASUS VivoBook 15',
      13299000::numeric,
      'asus.com',
      'ASUS Official Store',
      'https://www.asus.com/id/laptops/for-home/vivobook/asus-vivobook-15-a1504',
      timestamptz '2026-12-07 00:00:00+00',
      $note$Harga acuan: ASUS Vivobook 15 (A1504) Intel Core 5 120U, 8GB+8GB, 512GB SSD, sesuai halaman produk asus.com/id. Varian lain bisa berbeda harga.$note$
    ),
    (
      'HP Envy x360',
      19509000::numeric,
      'hp.com',
      'HP Official Store',
      'https://www.hp.com/id-id/shop/hp-envy-x360-2-in-1-laptop-14-fc0888tu-9w3g5pa-1.html',
      timestamptz '2026-12-07 00:00:00+00',
      $note$Harga acuan: HP Envy x360 14 2-in-1 (9W3G5PA) di Toko HP.com Indonesia. Harga normal Rp 29.509.000; yang dicatat adalah harga jual saat dicek.$note$
    ),
    (
      'Uniqlo Linen Dress',
      399000::numeric,
      'uniqlo.com',
      'UNIQLO Official Store',
      'https://www.uniqlo.com/id/en/products/E482788-000/00',
      timestamptz '2026-12-07 00:00:00+00',
      $note$Harga acuan: Linen Blend Tiered Dress Sleeveless (product ID 482788) di uniqlo.com/id. Harga promo Rp 399.000 dari normal Rp 699.000, dapat berubah mengikuti periode promo.$note$
    )
) as v(
  nama_pilihan,
  price_idr,
  domain,
  store_name,
  product_url,
  checked_at,
  note
)
where c.nama_pilihan = v.nama_pilihan;

-- Snapshot harga resmi untuk audit (idempoten).
insert into public.catalog_price_snapshots (
  catalog_option_id,
  price_idr,
  marketplace,
  store_name,
  product_url,
  checked_at
)
select
  c.id_pilihan_katalog,
  c.harga,
  c.source_marketplace,
  c.source_store_name,
  c.source_product_url,
  c.price_checked_at
from public.catalog_options as c
where c.nama_pilihan in (
    'ASUS VivoBook 15',
    'HP Envy x360',
    'Uniqlo Linen Dress'
  )
  and c.price_verification_status = 'verified'
  and c.harga is not null
  and c.price_checked_at is not null
  and not exists (
    select 1
    from public.catalog_price_snapshots as s
    where s.catalog_option_id = c.id_pilihan_katalog
      and s.checked_at = c.price_checked_at
  );

-- Item lain sengaja tidak disentuh: tetap `unverified` dengan angka
-- estimasi katalog dan catatan "belum diverifikasi".
