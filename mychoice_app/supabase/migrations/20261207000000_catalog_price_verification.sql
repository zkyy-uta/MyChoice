-- ============================================================
-- Verifikasi harga katalog terhadap situs official store merek
-- ============================================================
-- Latar belakang:
--   Setelah sumber diarahkan ke situs official store, harga seed lama
--   tidak boleh lagi tampil seolah harga resmi. Migration ini:
--     1. Menambah status verifikasi eksplisit per item
--        (verified / unverified) + catatan sumber.
--     2. Mengisi harga HANYA untuk item yang benar-benar terverifikasi
--        di halaman produk resmi merek pada tanggal pengecekan.
--     3. Menandai seluruh item lain sebagai `unverified` tanpa mengubah
--        angkanya (angka tetap estimasi katalog, bukan klaim harga resmi).
--
-- Prinsip: tidak ada harga yang dikarang. Item yang halaman resminya
-- tidak menampilkan harga (atau menandai "Tidak untuk dijual") tetap
-- `unverified`.
--
-- Harga terverifikasi (dicek 7 Desember 2026):
--   - Nike Air Max            -> Nike Air Max 90 Men's Shoe, Rp 1.799.000
--   - Adidas Ultraboost       -> adidas Ultraboost 5 Shoes, Rp 3.000.000
--   - New Balance 574         -> NB 574 EVERGREEN Men's, Rp 1.799.000
-- ============================================================

alter table public.catalog_options
  add column if not exists price_verification_status text not null
    default 'unverified',
  add column if not exists price_note text;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'ck_catalog_options_price_verification_status'
      and conrelid = 'public.catalog_options'::regclass
  ) then
    alter table public.catalog_options
      add constraint ck_catalog_options_price_verification_status
      check (
        price_verification_status in ('verified', 'unverified')
      );
  end if;
end
$$;

comment on column public.catalog_options.price_verification_status is
  'verified = harga dibaca dari halaman produk official store merek; '
  'unverified = harga estimasi katalog, belum dicek ke official store.';
comment on column public.catalog_options.price_note is
  'Catatan verifikasi, mis. varian/model yang dipakai sebagai acuan harga.';

-- Baris lama yang sudah punya price_checked_at dianggap terverifikasi.
update public.catalog_options
set price_verification_status = 'verified'
where price_checked_at is not null
  and price_verification_status is distinct from 'verified';

-- ------------------------------------------------------------
-- Harga yang terverifikasi di situs official store merek
-- ------------------------------------------------------------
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
      'Nike Air Max',
      1799000::numeric,
      'nike.com',
      'Nike Official Store',
      'https://www.nike.com/id/t/air-max-90-mens-shoe-mnCmVT',
      timestamptz '2026-12-07 00:00:00+00',
      $note$Harga acuan: Nike Air Max 90 Men's Shoe (style CN8490-003) di nike.com/id. Ukuran/warna lain bisa berbeda harga.$note$
    ),
    (
      'Adidas Ultraboost',
      3000000::numeric,
      'adidas.co.id',
      'adidas Official Store',
      'https://www.adidas.co.id/id/sepatu-ultraboost-5/ID8812.html',
      timestamptz '2026-12-07 00:00:00+00',
      $note$Harga acuan: Sepatu Ultraboost 5 (ID8812) di adidas.co.id. Seri Ultraboost lain punya harga berbeda.$note$
    ),
    (
      'New Balance 574',
      1799000::numeric,
      'newbalance.co.id',
      'New Balance Official Store',
      'https://www.newbalance.co.id/new-balance-574-evergreen-men-s-sneakers-grey-with-white-8.html',
      timestamptz '2026-12-07 00:00:00+00',
      $note$Harga acuan: New Balance 574 EVERGREEN Men's (0888-NEWML574EVG) di newbalance.co.id. Varian promo bisa lebih murah.$note$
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

-- Snapshot harga resmi untuk audit.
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
where c.price_verification_status = 'verified'
  and c.harga is not null
  and c.price_checked_at is not null
  and not exists (
    select 1
    from public.catalog_price_snapshots as s
    where s.catalog_option_id = c.id_pilihan_katalog
      and s.checked_at = c.price_checked_at
  );

-- ------------------------------------------------------------
-- Item lain: tandai belum terverifikasi, angka tidak diubah
-- ------------------------------------------------------------
update public.catalog_options
set price_checked_at = null,
    price_verification_status = 'unverified',
    price_note = coalesce(
      price_note,
      'Harga belum diverifikasi ke official store merek; angka yang tampil '
      'adalah estimasi katalog.'
    )
where price_verification_status is distinct from 'verified';

-- Bukti eksplisit: halaman Samsung Indonesia menandai produk ini
-- "Tidak untuk dijual", sehingga harganya tidak bisa diverifikasi.
update public.catalog_options
set price_note =
  'Halaman resmi Samsung Indonesia menampilkan "Tidak untuk dijual" '
  '(dicek 7 Desember 2026), jadi harga tidak dapat diverifikasi.'
where nama_pilihan ilike 'Samsung Galaxy S24 Ultra%';

-- Model Apple lama tidak lagi ada di lineup apple.com/id saat dicek.
update public.catalog_options
set price_note =
  'Tidak lagi tercantum di lineup apple.com/id saat dicek '
  '(7 Desember 2026), jadi harga resmi tidak dapat diverifikasi.'
where nama_pilihan ilike 'iPhone 15%';

do $$
begin
  if exists (
    select 1 from public.catalog_options where price_verification_status = 'verified'
  ) then
    raise notice 'Harga terverifikasi: % item',
      (select count(*) from public.catalog_options
       where price_verification_status = 'verified');
  end if;
end
$$;
