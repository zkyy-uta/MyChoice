-- ============================================================
-- Harga Laptop dari official store (dicek 21 Desember 2026)
-- ============================================================
-- Latar belakang:
--   Pengguna meminta semua harga Laptop diganti dengan harga resmi
--   terbaru dari official store. Halaman resmi dibuka pada 21 Des 2026.
--
-- Hasil pengecekan:
--   - ASUS VivoBook 15  -> Rp 13.299.000 (tetap; asus.com/id)
--   - ASUS VivoBook 16X -> Rp 10.499.000 (harga khusus, normal
--                          Rp 10.799.000; id.store.asus.com, seri K3605)
--   - Acer Swift 5      -> Rp 15.499.000 (harga khusus, normal
--                          Rp 18.999.000; store.acer.com, SF514-56T,
--                          stok habis saat dicek)
--   - Acer Aspire 5     -> Rp 13.299.000 (harga khusus, normal
--                          Rp 15.799.000; store.acer.com, Aspire 5 Slim
--                          A515-58M, stok habis saat dicek)
--   - HP Envy x360      -> halaman produk di hp.com/id-id sudah tidak
--                          tersedia (seri Envy digantikan HP OmniBook).
--                          Status turun ke `unverified`; angka
--                          Rp 19.509.000 adalah harga resmi terakhir
--                          yang tercatat (7 Des 2026), bukan angka baru.
--   - Item Laptop lain  -> halaman resmi tidak menampilkan harga Rupiah
--                          saat dicek 21 Des 2026, jadi tetap `unverified`
--                          dengan angka estimasi katalog.
--
-- Selain harga, teks harga lama di `atribut.price` dan baris `Price:` di
-- `spesifikasi` disamakan dengan kolom `harga`, supaya tidak ada dua
-- harga berbeda untuk item yang sama.
-- ============================================================

-- 1) Harga yang tampil di halaman official store pada 21 Des 2026.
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
      timestamptz '2026-12-21 00:00:00+00',
      $note$Harga acuan: ASUS Vivobook 15 (A1504) Intel Core 5 120U, 8GB+8GB, 512GB SSD, sesuai halaman produk asus.com/id (dicek ulang 21 Des 2026). Varian lain bisa berbeda harga.$note$
    ),
    (
      'ASUS VivoBook 16X',
      10499000::numeric,
      'id.store.asus.com',
      'ASUS Online Store Indonesia',
      'https://id.store.asus.com/asus-vivobook-16x-k3605-asus-vivobook-16x-k3605.html',
      timestamptz '2026-12-21 00:00:00+00',
      $note$Harga acuan: ASUS Vivobook 16X (K3605) di id.store.asus.com. Harga khusus Rp 10.499.000 dari normal Rp 10.799.000 (dicek 21 Des 2026). Konfigurasi yang dipilih di halaman toko bisa berbeda harga.$note$
    ),
    (
      'Acer Swift 5',
      15499000::numeric,
      'store.acer.com',
      'Acer Official Store Indonesia',
      'https://store.acer.com/en-id/swift-5-sf514-56t-steam-blue-core-i5-nx-k0ksn-003',
      timestamptz '2026-12-21 00:00:00+00',
      $note$Harga acuan: Acer Swift 5 SF514-56T (Core i5-1240P, 16GB, 512GB) di store.acer.com. Harga khusus Rp 15.499.000 dari normal Rp 18.999.000; stok habis saat dicek 21 Des 2026. Varian Core i7 bisa berbeda harga.$note$
    ),
    (
      'Acer Aspire 5',
      13299000::numeric,
      'store.acer.com',
      'Acer Official Store Indonesia',
      'https://store.acer.com/en-id/aspire-5-slim-a515-58m-nx-kq8sn-001',
      timestamptz '2026-12-21 00:00:00+00',
      $note$Harga acuan: Acer Aspire 5 Slim A515-58M (Core i9-13900H, 16GB, 512GB) di store.acer.com. Harga khusus Rp 13.299.000 dari normal Rp 15.799.000; stok habis saat dicek 21 Des 2026. Varian Intel Core i5 bisa berbeda harga.$note$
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
where c.nama_pilihan = v.nama_pilihan
  and c.id_sub_kategori = 1;

-- 2) HP Envy x360: halaman produk sudah tidak tersedia di hp.com/id-id.
--    Harga Rp 19.509.000 tetap harga resmi terakhir yang tercatat.
update public.catalog_options
set price_verification_status = 'unverified',
    price_checked_at = null,
    price_note = $note$Harga terakhir terverifikasi di Toko HP.com Indonesia adalah Rp 19.509.000 (7 Des 2026, HP Envy x360 14 2-in-1 9W3G5PA). Saat dicek ulang 21 Des 2026 halaman produk sudah tidak tersedia dan seri Envy digantikan HP OmniBook, jadi status dikembalikan ke belum terverifikasi.$note$
where nama_pilihan = 'HP Envy x360'
  and id_sub_kategori = 1
  and price_verification_status = 'verified';

-- 3) Item Laptop lain: halaman resmi tidak menampilkan harga Rupiah
--    pada 21 Des 2026. Angka tetap estimasi katalog (unverified).
update public.catalog_options as c
set price_note = v.note
from (
  values
    (
      'HP Pavilion 15',
      $note$Harga belum diverifikasi: halaman HP Indonesia (hp.com/id-id) tidak menampilkan harga Rupiah untuk HP Pavilion 15 saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'Lenovo ThinkPad X1 Carbon',
      $note$Harga belum diverifikasi: halaman Lenovo Indonesia (lenovo.com/id/id) tidak menampilkan harga Rupiah saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'Lenovo IdeaPad Slim 5',
      $note$Harga belum diverifikasi: halaman Lenovo Indonesia (lenovo.com/id/id) tidak menampilkan harga Rupiah saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'Dell XPS 13',
      $note$Harga belum diverifikasi: halaman Dell Indonesia (dell.com/en-id) tidak menampilkan harga Rupiah saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'MSI Stealth 16 (Gaming)',
      $note$Harga belum diverifikasi: halaman MSI Indonesia (id.msi.com) tidak menampilkan harga Rupiah saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'MSI Prestige 16',
      $note$Harga belum diverifikasi: halaman MSI Indonesia (id.msi.com) tidak menampilkan harga Rupiah saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'Huawei MateBook D16',
      $note$Harga belum diverifikasi: halaman Huawei Indonesia (consumer.huawei.com/id) tidak menampilkan harga Rupiah saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    ),
    (
      'Apple MacBook Pro 14"',
      $note$Harga belum diverifikasi: halaman Apple Indonesia (apple.com/id) tidak menampilkan harga untuk konfigurasi M3 Pro 14 inci saat dicek 21 Des 2026. Angka yang tampil adalah estimasi katalog.$note$
    )
) as v(nama_pilihan, note)
where c.nama_pilihan = v.nama_pilihan
  and c.id_sub_kategori = 1
  and c.price_verification_status = 'unverified';

-- 4) Samakan teks harga lama dengan kolom `harga` (satu harga per item).
update public.catalog_options as c
set atribut = case
      when jsonb_typeof(c.atribut) = 'object' then
        jsonb_set(
          c.atribut,
          '{price}',
          to_jsonb(
            'Rp ' || replace(to_char(c.harga, 'FM999,999,999,990'), ',', '.')
          ),
          true
        )
      else c.atribut
    end,
    spesifikasi = case
      when c.spesifikasi is not null then
        regexp_replace(
          c.spesifikasi,
          '(Price:\s*)Rp\s*[0-9.]+',
          '\1Rp ' || replace(to_char(c.harga, 'FM999,999,999,990'), ',', '.')
        )
      else c.spesifikasi
    end
where c.id_sub_kategori = 1
  and c.harga is not null;

-- 5) Snapshot harga resmi untuk audit (idempoten).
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
where c.id_sub_kategori = 1
  and c.price_verification_status = 'verified'
  and c.harga is not null
  and c.price_checked_at is not null
  and c.nama_pilihan in (
    'ASUS VivoBook 15',
    'ASUS VivoBook 16X',
    'Acer Swift 5',
    'Acer Aspire 5'
  )
  and not exists (
    select 1
    from public.catalog_price_snapshots as s
    where s.catalog_option_id = c.id_pilihan_katalog
      and s.checked_at = c.price_checked_at
  );

do $$
declare
  v_verified integer;
  v_unverified integer;
begin
  select count(*) into v_verified
  from public.catalog_options
  where id_sub_kategori = 1
    and price_verification_status = 'verified';

  select count(*) into v_unverified
  from public.catalog_options
  where id_sub_kategori = 1
    and price_verification_status = 'unverified';

  raise notice 'Harga Laptop 21 Des 2026 selesai. Laptop: % verified, % unverified.',
    v_verified, v_unverified;
end
$$;
