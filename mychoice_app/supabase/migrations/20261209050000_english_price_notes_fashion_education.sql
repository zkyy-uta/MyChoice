-- ============================================================
-- English price notes for Fashion & Education (9 December 2026)
-- ============================================================
-- Latar belakang:
--   `price_note` tampil apa adanya di panel detail katalog. Sebagian
--   besar catatan Fashion/Education masih berbahasa Indonesia, padahal
--   seluruh teks UI aplikasi berbahasa Inggris.
--
-- Migration ini hanya mengubah teks `price_note`. Harga, status
-- verifikasi, URL sumber, dan tanggal pengecekan TIDAK diubah.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Catatan umum untuk item Fashion/Education yang belum terverifikasi
-- ------------------------------------------------------------
update public.catalog_options as c
set price_note =
  'Catalog estimate. The model and official price were not found on the '
  'official store page on the check date, so this number is not a claim '
  'of the official price.'
from public.subcategories as sk
join public.categories as k on k.id_kategori = sk.id_kategori
where c.id_sub_kategori = sk.id_sub_kategori
  and k.nama_kategori in ('Fashion', 'Education')
  and c.price_verification_status is distinct from 'verified';

-- ------------------------------------------------------------
-- 2. Catatan khusus per item (verified dan unverified)
-- ------------------------------------------------------------
update public.catalog_options as c
set price_note = v.note
from (
  values
    (
      'Nike Air Max',
      $note$Reference price: Nike Air Max Plus Men's Shoes on nike.com/id, Rp 2.389.000. This model is the reference for "Nike Air Max". Other sizes and colours can have a different price.$note$
    ),
    (
      'Adidas Ultraboost',
      $note$Price not re-verified: adidas.co.id/ID8812 could not be opened on the 9 December 2026 check (HTTP 403, bot blocking). The Rp 3.000.000 figure comes from the 4 December 2026 check and is not confirmed again.$note$
    ),
    (
      'New Balance 574',
      $note$Reference price: New Balance 574 Unisex Sneakers - White on newbalance.co.id, Rp 1.799.000. Promo variants can be cheaper.$note$
    ),
    (
      'Converse Chuck Taylor',
      $note$Reference price: Chuck Taylor All Star Low Top Unisex Black on converse.id, Rp 859.000.$note$
    ),
    (
      'Puma RS-X',
      $note$Reference price: RS-X Efekt Lights On Reflect on id.puma.com, Rp 679.600 (promo price on the check date). The page marked the item as sold out; the price can change.$note$
    ),
    (
      'Uniqlo Linen Dress',
      $note$Price not re-verified: product page E477618 on uniqlo.com/id did not show a price on the 9 December 2026 check (price loaded by JavaScript / product not sold). The Rp 129.000 figure comes from the 4 December 2026 check.$note$
    ),
    (
      'Zara Midi Dress',
      $note$Price not re-verified: product page p02715977 on zara.com/id is no longer available on the 9 December 2026 check (HTTP 410, product removed). The Rp 1.599.000 figure can no longer be checked.$note$
    ),
    (
      'Mango Floral Dress',
      $note$Reference price: Floral embroidery dress on shop.mango.com/id, Rp 1.199.000 (promo price, normal price Rp 1.699.000).$note$
    ),
    (
      'Uniqlo Ultra Light Down',
      $note$Price not re-verified: product page E429454 on uniqlo.com/id did not show a price on the 9 December 2026 check. The Rp 399.000 figure comes from the 4 December 2026 check.$note$
    ),
    (
      'Eiger Adventure',
      $note$Reference price: Rookie Backpack 20L on eigeradventure.com, Rp 447.300 (promo price, normal price Rp 639.000).$note$
    ),
    (
      'AWS Solutions Architect',
      $note$Reference price: US$150 per exam attempt (AWS Certified Solutions Architect - Associate), converted at Rp 16.000/US$. The official price is in US dollars, not rupiah.$note$
    ),
    (
      'Google Cloud Professional',
      $note$Reference price: US$200 for Professional Cloud Architect, converted at Rp 16.000/US$ (tax not included).$note$
    ),
    (
      'Microsoft Azure AZ-900',
      $note$Reference price: US$99 (United States price) for the AZ-900 exam, converted at Rp 16.000/US$. The exam price differs by country.$note$
    ),
    (
      'CompTIA Security+',
      $note$Price not re-verified: the Security+ V8 certification page on comptia.org only lists exam details, with no voucher price, on the 9 December 2026 check. The US$404 figure comes from the 8 December 2026 check and is not visible on that page.$note$
    ),
    (
      'Cisco CCNA',
      $note$Reference price: US$300 per CCNA exam, converted at Rp 16.000/US$.$note$
    ),
    (
      'PMI PMP',
      $note$Price not re-verified: pmi.org/certifications/project-management-pmp could not be opened on the 9 December 2026 check (HTTP 403, bot blocking). The US$405 (member) and US$655 (non-member) figures are not confirmed again.$note$
    ),
    (
      'Coursera Google Data Analytics',
      $note$Price not re-verified: the Google Data Analytics program page did not show a price (only "Enroll for free") on the 9 December 2026 check. The Coursera Plus page shows a course/program subscription of US$49-79 per month and Coursera Plus at US$59 per month. The Rp 784.000 (US$49) figure is the low end of that range, not a fixed price for this program.$note$
    ),
    (
      'Pluralsight',
      $note$Price not re-verified: the Pluralsight pricing page did not show a price on the 9 December 2026 check (price loaded by JavaScript). The US$49 per month and US$449 per year figures come from the 8 December 2026 check.$note$
    ),
    (
      'O''Reilly Learning',
      $note$Reference price: US$499 per year (also available at US$49 per month or US$129 per 3 months), converted at Rp 16.000/US$. The catalog uses the yearly plan.$note$
    ),
    (
      'Hacktiv8',
      $note$Reference price: AI-Enhanced Full Stack Developer Bootcamp, Rp 43.000.000 early bird and Rp 45.000.000 regular.$note$
    ),
    (
      'RevoU',
      $note$Price changed: on 9 December 2026 the revou.co/data-analytics page shows Full Stack Data Analytics (4 months) at Rp 15.999.000 early bird (normal Rp 17.999.000), not Rp 14.999.000 as on the 8 December 2026 check. The promo price changed, so the status is back to unverified.$note$
    ),
    (
      'Coursera ML Specialization',
      $note$Price not verified: the official Coursera page shows a range of US$49-79 per month for courses and programs, not a fixed price for this program (checked 8 December 2026).$note$
    ),
    (
      'Dicoding Flutter Developer',
      $note$Price not verified: the learning path page on dicoding.com does not list the program price (checked 8 December 2026).$note$
    ),
    (
      'Purwadhika',
      $note$Price not verified: the official Purwadhika page does not show the program fee (checked 8 December 2026).$note$
    )
) as v(nama_pilihan, note)
where c.nama_pilihan = v.nama_pilihan;

do $$
begin
  raise notice 'English price notes updated for Fashion/Education: % rows',
    (
      select count(*)
      from public.catalog_options as c
      join public.subcategories as sk on sk.id_sub_kategori = c.id_sub_kategori
      join public.categories as k on k.id_kategori = sk.id_kategori
      where k.nama_kategori in ('Fashion', 'Education')
        and c.price_note is not null
    );
end
$$;
