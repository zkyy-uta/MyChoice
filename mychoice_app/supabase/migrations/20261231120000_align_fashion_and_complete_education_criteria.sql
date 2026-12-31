-- DRAFT: selaraskan kriteria Fashion dengan atribut yang benar-benar ada
-- di public.catalog_options.atribut, dan lengkapi kriteria Education.
-- Idempotent. Hanya mengubah baris kriteria katalog, bukan data pilihan.
--
-- Fashion: semua subkategori memakai kriteria yang ada datanya:
--   Price (harga), Color (colors), Size (size; Bags memakai dimensions),
--   Type (type), Material (material), dan Fit (fit) untuk subkategori yang
--   punya data fit.
-- Education: tambahkan Format untuk University bila belum ada.
--
-- Kriteria categorical tetap opsional di aplikasi dan hanya tampil bila
-- opsi punya minimal dua nilai berbeda.

begin;

-- 1. Hapus kriteria Fashion yang tidak punya data di katalog atau memakai
--    nama lama, lalu isi ulang dengan nama dan atribut_key yang benar.
delete from public.criteria c
using public.subcategories sk
join public.categories k on k.id_kategori = sk.id_kategori
where c.id_sub_kategori = sk.id_sub_kategori
  and k.nama_kategori = 'Fashion'
  and lower(coalesce(c.atribut_key, '')) in (
    'harga', 'price',
    'material', 'bahan',
    'size', 'sizes', 'ukuran', 'dimensions',
    'fit', 'potongan',
    'color', 'colors', 'colour', 'warna',
    'type', 'jenis', 'jenis sepatu', 'jenis_sepatu', 'jenis perhiasan', 'jenis_perhiasan',
    'care_instructions', 'petunjuk perawatan', 'petunjuk_perawatan',
    'style', 'gaya', 'origin', 'asal produk', 'asal_produk',
    'fill', 'bahan pengisi', 'bahan_pengisi',
    'water_resistance', 'ketahanan air', 'ketahanan_air',
    'weight', 'berat', 'capacity', 'kapasitas',
    'features', 'fitur', 'comfort', 'kenyamanan',
    'durability', 'ketahanan', 'rating', 'warmth', 'kehangatan'
  );

with fashion_criteria(
  nama_sub_kategori, nama_kriteria, atribut_key, jenis_kriteria
) as (
  values
    ('Dress', 'Price', 'price', 'cost'),
    ('Dress', 'Color', 'colors', 'benefit'),
    ('Dress', 'Size', 'size', 'benefit'),
    ('Dress', 'Material', 'material', 'benefit'),
    ('Dress', 'Fit', 'fit', 'benefit'),
    ('Dress', 'Type', 'type', 'benefit'),
    ('Shoes', 'Price', 'price', 'cost'),
    ('Shoes', 'Color', 'colors', 'benefit'),
    ('Shoes', 'Size', 'size', 'benefit'),
    ('Shoes', 'Material', 'material', 'benefit'),
    ('Shoes', 'Fit', 'fit', 'benefit'),
    ('Shoes', 'Type', 'type', 'benefit'),
    ('Accessories', 'Price', 'price', 'cost'),
    ('Accessories', 'Color', 'colors', 'benefit'),
    ('Accessories', 'Size', 'size', 'benefit'),
    ('Accessories', 'Material', 'material', 'benefit'),
    ('Accessories', 'Type', 'type', 'benefit'),
    ('Bags', 'Price', 'price', 'cost'),
    ('Bags', 'Color', 'colors', 'benefit'),
    ('Bags', 'Size', 'dimensions', 'benefit'),
    ('Bags', 'Material', 'material', 'benefit'),
    ('Bags', 'Type', 'type', 'benefit'),
    ('Jewelry', 'Price', 'price', 'cost'),
    ('Jewelry', 'Color', 'colors', 'benefit'),
    ('Jewelry', 'Size', 'size', 'benefit'),
    ('Jewelry', 'Material', 'material', 'benefit'),
    ('Jewelry', 'Type', 'type', 'benefit'),
    ('Outerwear', 'Price', 'price', 'cost'),
    ('Outerwear', 'Color', 'colors', 'benefit'),
    ('Outerwear', 'Size', 'size', 'benefit'),
    ('Outerwear', 'Material', 'material', 'benefit'),
    ('Outerwear', 'Fit', 'fit', 'benefit'),
    ('Outerwear', 'Type', 'type', 'benefit'),
    ('Upperwear', 'Price', 'price', 'cost'),
    ('Upperwear', 'Color', 'colors', 'benefit'),
    ('Upperwear', 'Size', 'size', 'benefit'),
    ('Upperwear', 'Material', 'material', 'benefit'),
    ('Upperwear', 'Fit', 'fit', 'benefit'),
    ('Upperwear', 'Type', 'type', 'benefit'),
    ('Lowerwear', 'Price', 'price', 'cost'),
    ('Lowerwear', 'Color', 'colors', 'benefit'),
    ('Lowerwear', 'Size', 'size', 'benefit'),
    ('Lowerwear', 'Material', 'material', 'benefit'),
    ('Lowerwear', 'Fit', 'fit', 'benefit'),
    ('Lowerwear', 'Type', 'type', 'benefit')
)
insert into public.criteria (
  id_sub_kategori, nama_kriteria, atribut_key, jenis_kriteria, satuan
)
select
  sk.id_sub_kategori,
  c.nama_kriteria,
  c.atribut_key,
  c.jenis_kriteria,
  null
from fashion_criteria c
join public.categories k on k.nama_kategori = 'Fashion'
join public.subcategories sk
  on sk.id_kategori = k.id_kategori
 and sk.nama_sub_kategori = c.nama_sub_kategori
on conflict (id_sub_kategori, nama_kriteria) do update
set atribut_key = excluded.atribut_key,
    jenis_kriteria = excluded.jenis_kriteria,
    satuan = excluded.satuan;

-- 2. Education: lengkapi Format untuk University (data format ada di katalog).
insert into public.criteria (
  id_sub_kategori, nama_kriteria, atribut_key, jenis_kriteria, satuan
)
select
  sk.id_sub_kategori,
  'Format',
  'format',
  'benefit',
  null
from public.subcategories sk
join public.categories k on k.id_kategori = sk.id_kategori
where k.nama_kategori = 'Education'
  and sk.nama_sub_kategori = 'University'
on conflict (id_sub_kategori, nama_kriteria) do update
set atribut_key = excluded.atribut_key,
    jenis_kriteria = excluded.jenis_kriteria,
    satuan = excluded.satuan;

commit;
