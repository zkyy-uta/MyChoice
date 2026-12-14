-- ============================================================
-- Detail barang + harga resmi untuk kategori Fashion dan Education
-- ============================================================
-- Latar belakang:
--   Banyak baris Fashion/Education masih memakai nama model generik dan
--   harga estimasi seed (mis. "Nike Air Max" Rp 2.400.000), sehingga saat
--   pengguna membuka halaman official store, model dan harganya tidak sama.
--
-- Migration ini hanya mengisi harga yang BENAR-BENAR terlihat di halaman
-- produk resmi pada tanggal pengecekan. Harga yang tidak ditemukan di situs
-- resmi tidak diubah; item itu tetap `unverified` dengan catatan.
--
-- Kurs yang dipakai untuk harga berdenominasi USD: USD 1 = Rp 16.000
-- (kurs ilustratif, sama dengan konvensi seed katalog). Harga asli dalam USD
-- disimpan di `atribut.official_price_usd` dan di `price_note`.
--
-- Tanggal pengecekan: 4 Desember 2026 (Fashion), 8 Desember 2026 (Education).
-- ============================================================

-- ------------------------------------------------------------
-- 1. Fashion: model resmi, URL produk, harga, dan atribut detail
-- ------------------------------------------------------------
update public.catalog_options as c
set harga = v.price_idr,
    mata_uang = 'IDR',
    source_marketplace = v.domain,
    source_store_name = v.store_name,
    source_product_url = v.product_url,
    price_checked_at = v.checked_at,
    price_verification_status = 'verified',
    price_note = v.note,
    atribut = coalesce(c.atribut, '{}'::jsonb) || v.atribut
from (
  values
    (
      'Nike Air Max',
      2389000::numeric,
      'nike.com',
      'Nike Indonesia Official Store',
      'https://www.nike.com/id/t/air-max-plus-mens-shoes-Z0D37G',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Nike Air Max Plus Men's Shoes di nike.com/id, Rp 2.389.000. Model ini yang dipakai sebagai acuan "Nike Air Max". Ukuran/warna lain bisa berbeda harga.$note$,
      '{"model": "Air Max Plus Men''s Shoes", "material": "Mesh + TPU overlay", "cushioning": "Tuned Air", "fit": "Runs small - go half a size up"}'::jsonb
    ),
    (
      'Adidas Ultraboost',
      3000000::numeric,
      'adidas.co.id',
      'adidas Official Store',
      'https://www.adidas.co.id/en/ultraboost-5-shoes/ID8812.html',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Sepatu Ultraboost 5 (ID8812) di adidas.co.id, Rp 3.000.000. Seri Ultraboost lain punya harga berbeda.$note$,
      '{"model": "Ultraboost 5 (ID8812)", "use": "Road running 0-21 km", "cushioning": "BOOST midsole", "fit": "True to size"}'::jsonb
    ),
    (
      'New Balance 574',
      1799000::numeric,
      'newbalance.co.id',
      'New Balance Official Store',
      'https://www.newbalance.co.id/new-balance-574-unisex-sneakers-white-40.html',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: New Balance 574 Unisex Sneakers - White di newbalance.co.id, Rp 1.799.000. Varian promo bisa lebih murah.$note$,
      '{"model": "574 Unisex Sneakers - White", "type": "Lifestyle sneaker", "material": "Suede + mesh"}'::jsonb
    ),
    (
      'Converse Chuck Taylor',
      859000::numeric,
      'converse.id',
      'Converse Indonesia Official Store',
      'https://www.converse.id/chuck-taylor-all-star-low-unisex-black.html',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Chuck Taylor All Star Low Top Unisex Black di converse.id, Rp 859.000.$note$,
      '{"model": "Chuck Taylor All Star Low Top", "material": "Canvas upper", "insole": "OrthoLite", "fit": "Unisex sizing based on men''s US sizes"}'::jsonb
    ),
    (
      'Puma RS-X',
      679600::numeric,
      'id.puma.com',
      'PUMA Indonesia Official Store',
      'https://id.puma.com/in/pd/sepatu-sneaker-rs-x-efekt-lights-on-reflect/400995.html',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: RS-X Efekt Lights On Reflect di id.puma.com, Rp 679.600 (harga promo saat dicek). Halaman menandai stok habis; harga dapat berubah.$note$,
      '{"model": "RS-X Efekt Lights On Reflect", "material": "Mesh + synthetic overlay", "cushioning": "PUMA RS cushioning"}'::jsonb
    ),
    (
      'Uniqlo Linen Dress',
      129000::numeric,
      'uniqlo.com',
      'UNIQLO Indonesia Official Store',
      'https://www.uniqlo.com/id/id/products/E477618-000/00',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Gaun Rileks Linen Blend Lengan Pendek (E477618) di uniqlo.com/id, Rp 129.000 (harga promo dari Rp 699.000). Harga promo dapat berubah.$note$,
      '{"model": "Gaun Rileks Linen Blend Lengan Pendek (E477618)", "material": "Linen blend dengan katun dan rayon", "style": "Relaxed kaftan, ikat pinggang senada"}'::jsonb
    ),
    (
      'Zara Midi Dress',
      1599000::numeric,
      'zara.com',
      'ZARA Indonesia Official Store',
      'https://www.zara.com/id/id/gaun-midi-bordiran-berpori-p02715977.html',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Gaun Midi Bordiran Berpori di zara.com/id, Rp 1.599.000.$note$,
      '{"model": "Gaun Midi Bordiran Berpori", "style": "Midi dress dengan bordir dan openwork", "fit": "Regular"}'::jsonb
    ),
    (
      'Mango Floral Dress',
      1199000::numeric,
      'mango.com',
      'MANGO Indonesia Official Store',
      'https://shop.mango.com/id/en/p/women/dresses-and-jumpsuits/casual/floral-embroidery-dress_27042539',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Floral embroidery dress di shop.mango.com/id, Rp 1.199.000 (harga promo dari Rp 1.699.000).$note$,
      '{"model": "Floral embroidery dress", "material": "100% cotton", "style": "Midi A-line, bordir floral, sleeveless, lined"}'::jsonb
    ),
    (
      'Uniqlo Ultra Light Down',
      399000::numeric,
      'uniqlo.com',
      'UNIQLO Indonesia Official Store',
      'https://www.uniqlo.com/id/en/products/E429454-000/00',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Women's Ultra Light Down Parka (E429454) di uniqlo.com/id, Rp 399.000 (harga promo dari Rp 999.000).$note$,
      '{"model": "Women''s Ultra Light Down Parka (E429454)", "fill": "Down", "warmth": "Medium", "style": "Parka"}'::jsonb
    ),
    (
      'Eiger Adventure',
      447300::numeric,
      'eigeradventure.com',
      'EIGER Adventure Official Store',
      'https://www.eigeradventure.com/d/rookie-backpack-20l',
      timestamptz '2026-12-04 00:00:00+00',
      $note$Harga acuan: Rookie Backpack 20L di eigeradventure.com, Rp 447.300 (harga promo dari Rp 639.000).$note$,
      '{"model": "Rookie Backpack 20L", "capacity": "20 L", "material": "Water-repellent recycled polyester", "compartments": "Main + front + side pockets"}'::jsonb
    )
) as v(
  nama_pilihan,
  price_idr,
  domain,
  store_name,
  product_url,
  checked_at,
  note,
  atribut
)
where c.nama_pilihan = v.nama_pilihan;

-- ------------------------------------------------------------
-- 2. Education: harga resmi program/kursus + detail program
-- ------------------------------------------------------------
update public.catalog_options as c
set harga = v.price_idr,
    mata_uang = 'IDR',
    source_marketplace = v.domain,
    source_store_name = v.store_name,
    source_product_url = v.product_url,
    price_checked_at = v.checked_at,
    price_verification_status = 'verified',
    price_note = v.note,
    atribut = coalesce(c.atribut, '{}'::jsonb) || v.atribut
from (
  values
    (
      'AWS Solutions Architect',
      2400000::numeric,
      'aws.amazon.com',
      'AWS Certification',
      'https://aws.amazon.com/certification/certified-solutions-architect-associate/',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$150 per percobaan ujian (AWS Certified Solutions Architect - Associate), dikonversi Rp 16.000/US$. Harga resmi dalam dolar, bukan rupiah.$note$,
      '{"provider": "Amazon Web Services", "program": "AWS Certified Solutions Architect - Associate", "duration": "130 minutes exam", "level": "Associate", "official_price_usd": "150 per exam attempt"}'::jsonb
    ),
    (
      'Google Cloud Professional',
      3200000::numeric,
      'cloud.google.com',
      'Google Cloud Certification',
      'https://cloud.google.com/learn/certification/cloud-architect',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$200 untuk Professional Cloud Architect, dikonversi Rp 16.000/US$ (belum termasuk pajak).$note$,
      '{"provider": "Google Cloud", "program": "Professional Cloud Architect", "duration": "2 hours exam", "level": "Professional", "official_price_usd": "200"}'::jsonb
    ),
    (
      'Microsoft Azure AZ-900',
      1584000::numeric,
      'learn.microsoft.com',
      'Microsoft Learn',
      'https://learn.microsoft.com/en-us/credentials/certifications/azure-fundamentals/',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$99 (harga Amerika Serikat) untuk exam AZ-900, dikonversi Rp 16.000/US$. Harga ujian berbeda per negara.$note$,
      '{"provider": "Microsoft", "program": "Microsoft Certified: Azure Fundamentals (AZ-900)", "duration": "45 minutes exam", "level": "Beginner", "official_price_usd": "99 (US)"}'::jsonb
    ),
    (
      'CompTIA Security+',
      6464000::numeric,
      'comptia.org',
      'CompTIA',
      'https://www.comptia.org/en-us/certifications/security/v8',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$404 untuk voucher ujian Security+ (harga Amerika Serikat), dikonversi Rp 16.000/US$. Harga regional berbeda.$note$,
      '{"provider": "CompTIA", "program": "CompTIA Security+", "duration": "90 minutes exam", "level": "No formal level; 2 years experience recommended", "official_price_usd": "404 (US voucher)"}'::jsonb
    ),
    (
      'Cisco CCNA',
      4800000::numeric,
      'cisco.com',
      'Cisco Certification',
      'https://www.cisco.com/site/us/en/learn/training-certifications/exams/ccna.html',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$300 per ujian CCNA, dikonversi Rp 16.000/US$.$note$,
      '{"provider": "Cisco", "program": "Cisco Certified Network Associate (CCNA)", "duration": "120 minutes exam", "level": "Associate", "official_price_usd": "300 per exam"}'::jsonb
    ),
    (
      'PMI PMP',
      6480000::numeric,
      'pmi.org',
      'Project Management Institute',
      'https://www.pmi.org/certifications/project-management-pmp',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$405 untuk anggota PMI dan US$655 untuk non-anggota. Angka katalog memakai harga anggota, dikonversi Rp 16.000/US$.$note$,
      '{"provider": "Project Management Institute", "program": "Project Management Professional (PMP)", "duration": "240 minutes exam", "level": "Professional", "official_price_usd": "405 member / 655 non-member"}'::jsonb
    ),
    (
      'Coursera Google Data Analytics',
      784000::numeric,
      'coursera.org',
      'Coursera',
      'https://www.coursera.org/professional-certificates/google-data-analytics',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$49 per bulan setelah uji coba 7 hari (harga Amerika Serikat/Kanada), dikonversi Rp 16.000/US$. Biaya total mengikuti lama berlangganan.$note$,
      '{"provider": "Coursera / Google", "program": "Google Data Analytics Professional Certificate", "duration": "About 6 months, 10 hours/week", "level": "Beginner", "official_price_usd": "49 per month"}'::jsonb
    ),
    (
      'Pluralsight',
      784000::numeric,
      'pluralsight.com',
      'Pluralsight',
      'https://www.pluralsight.com/individuals/pricing',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$49 per bulan atau US$449 per tahun (ditagih setahun), dikonversi Rp 16.000/US$. Angka katalog memakai harga bulanan.$note$,
      '{"provider": "Pluralsight", "program": "Pluralsight subscription", "duration": "Course-specific", "level": "Varies by course", "official_price_usd": "49 per month or 449 per year"}'::jsonb
    ),
    (
      'O''Reilly Learning',
      7984000::numeric,
      'oreilly.com',
      'O''Reilly Media',
      'https://www.oreilly.com/online-learning/pricing',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: US$499 per tahun (juga tersedia US$49 per bulan atau US$129 per 3 bulan), dikonversi Rp 16.000/US$. Angka katalog memakai paket tahunan.$note$,
      '{"provider": "O''Reilly Media", "program": "O''Reilly Learning", "duration": "Course-specific", "level": "Varies by course", "official_price_usd": "499 per year"}'::jsonb
    ),
    (
      'Hacktiv8',
      43000000::numeric,
      'hacktiv8.com',
      'Hacktiv8',
      'https://www.hacktiv8.com/full-stack-javascript-immersive',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: AI-Enhanced Full Stack Developer Bootcamp, Rp 43.000.000 early bird dan Rp 45.000.000 reguler.$note$,
      '{"provider": "Hacktiv8", "program": "AI-Enhanced Full Stack Developer Bootcamp", "duration": "16 weeks", "level": "Beginner to experienced", "regular_price_idr": "45000000"}'::jsonb
    ),
    (
      'RevoU',
      14999000::numeric,
      'revou.co',
      'RevoU',
      'https://www.revou.co/data-analytics',
      timestamptz '2026-12-08 00:00:00+00',
      $note$Harga acuan: Full Stack Data Analytics, Rp 14.999.000 early bird dan Rp 17.999.000 normal.$note$,
      '{"provider": "RevoU", "program": "Full Stack Data Analytics", "duration": "4 months", "level": "Beginner-friendly", "regular_price_idr": "17999000"}'::jsonb
    )
) as v(
  nama_pilihan,
  price_idr,
  domain,
  store_name,
  product_url,
  checked_at,
  note,
  atribut
)
where c.nama_pilihan = v.nama_pilihan;

-- ------------------------------------------------------------
-- 3. Item Fashion/Education lain: tetap estimasi, beri catatan jelas
-- ------------------------------------------------------------
update public.catalog_options as c
set price_verification_status = 'unverified',
    price_checked_at = null,
    price_note = 'Harga estimasi katalog. Model/harga resmi belum ditemukan di '
      'halaman official store saat pengecekan, jadi angka ini bukan klaim '
      'harga resmi.'
from public.subcategories as sk
join public.categories as k on k.id_kategori = sk.id_kategori
where c.id_sub_kategori = sk.id_sub_kategori
  and k.nama_kategori in ('Fashion', 'Education')
  and c.price_verification_status is distinct from 'verified';

-- Catatan khusus untuk program yang halaman resminya tidak menampilkan
-- harga pasti.
update public.catalog_options
set price_note =
  'Harga belum diverifikasi: halaman resmi Coursera menampilkan kisaran '
  'US$49-79 per bulan untuk kursus/program, bukan harga pasti program ini '
  '(dicek 8 Desember 2026).'
where nama_pilihan = 'Coursera ML Specialization';

update public.catalog_options
set price_note =
  'Harga belum diverifikasi: harga program Dicoding tidak dicantumkan di '
  'halaman learning path (dicek 8 Desember 2026).'
where nama_pilihan = 'Dicoding Flutter Developer';

update public.catalog_options
set price_note =
  'Harga belum diverifikasi: halaman resmi Purwadhika tidak menampilkan '
  'nominal biaya program (dicek 8 Desember 2026).'
where nama_pilihan = 'Purwadhika';

-- ------------------------------------------------------------
-- 4. Snapshot harga resmi untuk audit (idempoten)
-- ------------------------------------------------------------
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
join public.subcategories as sk on sk.id_sub_kategori = c.id_sub_kategori
join public.categories as k on k.id_kategori = sk.id_kategori
where k.nama_kategori in ('Fashion', 'Education')
  and c.price_verification_status = 'verified'
  and c.harga is not null
  and c.price_checked_at is not null
  and not exists (
    select 1
    from public.catalog_price_snapshots as s
    where s.catalog_option_id = c.id_pilihan_katalog
      and s.checked_at = c.price_checked_at
  );

do $$
begin
  raise notice 'Harga Fashion/Education terverifikasi: % item',
    (
      select count(*)
      from public.catalog_options as c
      join public.subcategories as sk on sk.id_sub_kategori = c.id_sub_kategori
      join public.categories as k on k.id_kategori = sk.id_kategori
      where k.nama_kategori in ('Fashion', 'Education')
        and c.price_verification_status = 'verified'
    );
end
$$;
