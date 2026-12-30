-- ============================================================
-- Add Upperwear and Lowerwear to the Fashion taxonomy
-- ============================================================
-- Syncs categories.json, Seed_Kategori_Supabase.sql, catalog filters,
-- SubcategoryDefaults, and the default explanation templates with the
-- workbook v12 taxonomy (8 Fashion subcategories).
--
-- Table names follow 20261126000000_normalize_table_names.sql:
-- categories, subcategories, criteria, catalog_options.
-- Idempotent: safe to run more than once.

-- ------------------------------------------------------------
-- 1. Fashion subcategories
-- ------------------------------------------------------------
insert into public.subcategories (id_kategori, nama_sub_kategori)
select k.id_kategori, s.nama_sub_kategori
from public.categories k
cross join (values
  ('Upperwear'),
  ('Lowerwear')
) as s(nama_sub_kategori)
where k.nama_kategori = 'Fashion'
on conflict (id_kategori, nama_sub_kategori) do nothing;

-- ------------------------------------------------------------
-- 2. Default criteria for the new subcategories
--    Kept in sync with SubcategoryDefaults.criteriaBySubcategory.
-- ------------------------------------------------------------
with new_criteria(
  nama_sub_kategori,
  nama_kriteria,
  atribut_key,
  jenis_kriteria
) as (
  values
    ('Upperwear', 'Price', 'harga', 'cost'),
    ('Upperwear', 'Fit', 'fit', 'benefit'),
    ('Upperwear', 'Material', 'material', 'benefit'),
    ('Upperwear', 'Comfort', 'comfort', 'benefit'),
    ('Upperwear', 'Durability', 'durability', 'benefit'),
    ('Lowerwear', 'Price', 'harga', 'cost'),
    ('Lowerwear', 'Style', 'style', 'benefit'),
    ('Lowerwear', 'Material', 'material', 'benefit'),
    ('Lowerwear', 'Comfort', 'comfort', 'benefit'),
    ('Lowerwear', 'Durability', 'durability', 'benefit')
)
insert into public.criteria (
  id_sub_kategori,
  nama_kriteria,
  atribut_key,
  jenis_kriteria,
  satuan
)
select
  sk.id_sub_kategori,
  c.nama_kriteria,
  c.atribut_key,
  c.jenis_kriteria,
  null
from new_criteria c
join public.categories k
  on k.nama_kategori = 'Fashion'
join public.subcategories sk
  on sk.id_kategori = k.id_kategori
 and sk.nama_sub_kategori = c.nama_sub_kategori
on conflict (id_sub_kategori, nama_kriteria) do update
set atribut_key = coalesce(public.criteria.atribut_key, excluded.atribut_key),
    jenis_kriteria = excluded.jenis_kriteria;

-- ------------------------------------------------------------
-- 3. Default explanation templates for Upperwear and Lowerwear
--    Priority signatures must match SubcategoryDefaults.prioritiesBySubcategory.
--    test/template_signature_test.dart checks them against the Flutter defaults.
-- ------------------------------------------------------------
insert into public.decision_explanation_templates (
  subcategory,
  priority_signature,
  explanation
)
values
(
  'upperwear',
  'comfort=15|durability=15|fit=20|material=20|price=30',
  '{{summary}} {{head_to_head}} For upperwear, the weighted balance between price, fit, material, comfort and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'lowerwear',
  'comfort=15|durability=10|material=20|price=30|style=25',
  '{{summary}} {{head_to_head}} For lowerwear, the weighted balance between price, style, material, comfort and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
)
on conflict do nothing;
