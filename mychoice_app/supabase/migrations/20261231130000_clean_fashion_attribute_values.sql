-- Rapikan nilai atribut Fashion di public.catalog_options.atribut.
-- Tidak mengisi nilai yang kosong dan tidak menebak bahan/fit/type yang tidak
-- tertulis di data. Hanya menormalkan penulisan, mengambil bahan utama yang
-- tertulis eksplisit, dan menghapus nilai yang jelas bukan milik kriteria.
-- Idempotent.

begin;

-- 1. FIT: seragamkan penulisan dan ambil nilai fit yang eksplisit.
with fit_mapping(old_value, new_value) as (
  values
    ('Regular Fit', 'Regular fit'),
    ('Slim Fit', 'Slim fit'),
    ('Body Fit', 'Body fit'),
    ('Oversized Fit', 'Oversized fit'),
    ('Relaxed Fit', 'Relaxed fit'),
    ('Boxy Fit', 'Boxy fit'),
    ('Fitted fit', 'Fitted'),
    ('Oversized', 'Oversized fit'),
    ('Oversized / boxy', 'Oversized fit'),
    ('Body Fit; lettuce hem', 'Body fit')
)
update public.catalog_options o
set atribut = jsonb_set(o.atribut, '{fit}', to_jsonb(m.new_value), false)
from fit_mapping m
where o.id_sub_kategori in (
    select sk.id_sub_kategori
    from public.subcategories sk
    join public.categories k on k.id_kategori = sk.id_kategori
    where k.nama_kategori = 'Fashion'
  )
  and o.atribut->>'fit' = m.old_value;

-- Hapus fit yang bukan nilai fit (tidak ada informasi fit lain untuk diisi).
update public.catalog_options o
set atribut = o.atribut - 'fit'
where o.id_sub_kategori in (
    select sk.id_sub_kategori
    from public.subcategories sk
    join public.categories k on k.id_kategori = sk.id_kategori
    where k.nama_kategori = 'Fashion'
  )
  and trim(coalesce(o.atribut->>'fit', '')) in (
    'Crew neck; Ultra Warm',
    'Polished office-casual; smooth fluid drape',
    'Slip-on'
  );

-- 2. TYPE: hapus nilai generik yang hanya mengulang nama subkategori.
update public.catalog_options o
set atribut = o.atribut - 'type'
where o.id_sub_kategori in (
    select sk.id_sub_kategori
    from public.subcategories sk
    join public.categories k on k.id_kategori = sk.id_kategori
    where k.nama_kategori = 'Fashion'
  )
  and lower(trim(coalesce(o.atribut->>'type', ''))) in (
    'accessory', 'bag', 'dress', 'jewelry', 'lowerwear', 'outerwear', 'shoes'
  );

-- Seragamkan penulisan Type yang sama.
with type_mapping(old_value, new_value) as (
  values
    ('pants', 'Pants'),
    ('T-shirt', 'T-Shirt'),
    ('Bomber', 'Bomber jacket')
)
update public.catalog_options o
set atribut = jsonb_set(o.atribut, '{type}', to_jsonb(m.new_value), false)
from type_mapping m
where o.id_sub_kategori in (
    select sk.id_sub_kategori
    from public.subcategories sk
    join public.categories k on k.id_kategori = sk.id_kategori
    where k.nama_kategori = 'Fashion'
  )
  and o.atribut->>'type' = m.old_value;

-- 3. MATERIAL: ringkas ke bahan utama yang tertulis eksplisit.
-- Persentase, detail lining/trim, dan catatan panjang dihapus dari nilai
-- preferensi. Nama bahan diterjemahkan ke istilah Inggris yang konsisten.
-- Istilah yang tidak jelas (Bajautam) dibiarkan apa adanya.
with material_mapping(old_value, new_value) as (
  values
    ('100% Cotton', 'Cotton'),
    ('100% Cotton/ Ornament: 100% Cotton', 'Cotton'),
    ('100% Cotton/ Pocket lining: 100% Cotton or 65% Polyester, 35% Cotton (varies by colour)', 'Cotton'),
    ('100% Cotton/ Pocket lining: 65% Polyester, 35% Cotton', 'Cotton'),
    ('100% Cow Grain Leather; 100% Calf Grain Leather; Rubber', 'Leather'),
    ('100% Nylon/ Inner lining: 100% Polyester/ Pocket lining: 100% Polyester', 'Nylon'),
    ('100% Oxford cotton', 'Cotton'),
    ('100% Polyurethane; 100% Polyester; Rubber', 'Polyurethane'),
    ('20s cotton', 'Cotton'),
    ('51% Acrylic, 27% Polyester, 22% Cotton', 'Acrylic'),
    ('70% Cotton, 30% Polyester', 'Cotton'),
    ('72% Cotton / 28% Polyester', 'Cotton'),
    ('73% Cotton, 27% Nylon ( 27% Uses Recycled Nylon Fiber )/ Pocket lining outer: 80% Polyester, 20% Cotton/ Pocket lining inner: 73% Cotton, 27% Nylon ( 27% Uses Recycled Nylon Fiber )', 'Cotton'),
    ('73% Cotton, 27% Polyester ( 27% Uses Recycled Polyester Fiber )/ Collar: 73% Polyester, 27% Cotton/ Cuff: 78% Cotton, 22% Polyester', 'Cotton'),
    ('74% Cotton, 24% Polyester, 2% Spandex ( 24% Uses Recycled Polyester Fiber )/ Pocket lining: 65% Polyester, 35% Cotton', 'Cotton'),
    ('75%–79% Cotton, 21%–25% Lyocell (varies by colour)/ Pocket lining: 65% Polyester, 35% Cotton or 100% Cotton (varies by colour)', 'Cotton'),
    ('76% Rayon; 24% Polyester (24% recycled polyester fiber)', 'Rayon'),
    ('95% Cotton, 5% Spandex', 'Cotton'),
    ('95% Polyester, 5% Polyurethane', 'Polyester'),
    ('95% Polyester, 5% Spandex', 'Polyester'),
    ('95% Polyester, 5% Spandex ( GRAY: 25% Uses Recycled Polyester Fiber; 95% Uses Recycled Polyester Fiber )', 'Polyester'),
    ('96% Cotton, 4% Spandex', 'Cotton'),
    ('98% Cotton, 2% Spandex/ Collar outer: 100% Cotton/ Pocket lining: 65% Polyester, 35% Cotton', 'Cotton'),
    ('99% Cotton, 1% Spandex (WHITE, GRAY)/ 98% Cotton, 2% Spandex (BLACK, BLUE, NAVY)/ Pocket lining: 65% Polyester, 35% Cotton (WHITE, BLACK, BLUE, NAVY) or 100% Cotton (GRAY)', 'Cotton'),
    ('Airflow Linen', 'Linen'),
    ('Baja 90%, Kaca 10%', 'Steel'),
    ('Bajautam 90%, Kaca 10%', 'Bajautam'),
    ('Cotton 100%', 'Cotton'),
    ('Cotton 100,0%', 'Cotton'),
    ('Cotton 20s', 'Cotton'),
    ('Cotton 95%, Elastane 5%', 'Cotton'),
    ('Cotton 97%, Elastane 3%', 'Cotton'),
    ('Cotton Combed 24s', 'Cotton'),
    ('Cotton Twill & Corduroy Collar', 'Cotton'),
    ('Cotton flannel', 'Cotton'),
    ('Cotton poplin', 'Cotton'),
    ('Denim (product name)', 'Denim'),
    ('HEATTECH Ultra Warm fabric (composition not specified on checked page)', 'HEATTECH fabric'),
    ('Kaca 60%, Kuningan 40%', 'Glass'),
    ('Katun 100%', 'Cotton'),
    ('Katun 100%; Poliester 80%, Katun 20%', 'Cotton'),
    ('Katun 52%, Poliamida 47%, Elastan 1%', 'Cotton'),
    ('Katun 62%, Poliester 38%', 'Cotton'),
    ('Katun 92%, Viskosa 5%, Elastomultiester 2%, Elastan 1%', 'Cotton'),
    ('Katun 95%, Elastan 5%', 'Cotton'),
    ('Katun 95%, Elastan 5%; Poliamida 81%, Elastan 19%', 'Cotton'),
    ('Katun 95%, Elastana 5%', 'Cotton'),
    ('Katun 95%, Elastane 5%', 'Cotton'),
    ('Katun 99%, Elastan 1%', 'Cotton'),
    ('Katun 99%, Viskosa 1%', 'Cotton'),
    ('Kulit sapi 100%', 'Leather'),
    ('Kuningan 100%; Triasetat 100%; Kuningan 90%, Akrilik 10%', 'Brass'),
    ('Kuningan 55%, Kaca 35%, Seng 10%', 'Brass'),
    ('Kuningan 65%, Kaca 30%, Baja 5%', 'Brass'),
    ('LUMA Cotton™', 'Cotton'),
    ('Lamb leather', 'Leather'),
    ('Lamb suede', 'Suede'),
    ('PVC, Polyester upper; EVA Phylon sole', 'PVC, Polyester'),
    ('Poliester 100%; Poliuretan 100%', 'Polyester'),
    ('Poliester 100%; Poliuretan 100%; Polietilena 100%', 'Polyester'),
    ('Poliester 52%, Wol 35%, Poliamida 12%, Elastan 1%', 'Polyester'),
    ('Poliester 56%, Akrilik 43%, Elastan 1%', 'Polyester'),
    ('Poliester 58%, Katun 42%', 'Polyester'),
    ('Poliester 68%, Viskosa 29%, Elastan 3%', 'Polyester'),
    ('Poliester 80%, Viskosa 18%, Elastana 2%; Poliester 100%', 'Polyester'),
    ('Poliester 95%, Elastana 5%', 'Polyester'),
    ('Polyester Elastane', 'Polyester, Elastane'),
    ('Polyester katun', 'Polyester, Cotton'),
    ('Rayon Twill', 'Rayon'),
    ('Semi Wol', 'Semi Wool'),
    ('Semi Wol (Madison Top); Semi Wool (Manhattan Pants)', 'Semi Wool'),
    ('Seng 60%, Baja 40%', 'Zinc'),
    ('Seng 60%, Polimetilmetakrilat 40%', 'Zinc'),
    ('Seng 90%, Kaca 10%', 'Zinc'),
    ('Seng 90%, Polimetilmetakrilat 5%, Baja 5%', 'Zinc'),
    ('Seng 95%, Batu ulang 5%', 'Zinc'),
    ('Seng 95%, Kaca 5%', 'Zinc'),
    ('Silk 100%; Acetate 50%, Cupro 50%', 'Silk'),
    ('Stainlesssteel 100,0%', 'Stainless steel'),
    ('Stretch denim (product name)', 'Denim'),
    ('Textile; Metallic; Rubber', 'Textile'),
    ('Waffle fabric (composition not specified on checked page)', 'Waffle fabric'),
    ('Woven leather', 'Leather')
)
update public.catalog_options o
set atribut = jsonb_set(o.atribut, '{material}', to_jsonb(m.new_value), false)
from material_mapping m
where o.id_sub_kategori in (
    select sk.id_sub_kategori
    from public.subcategories sk
    join public.categories k on k.id_kategori = sk.id_kategori
    where k.nama_kategori = 'Fashion'
  )
  and o.atribut->>'material' = m.old_value;

commit;
