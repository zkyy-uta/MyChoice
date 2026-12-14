-- ============================================================
-- Template rows for every subcategory (3 categories, 18 rows)
-- ============================================================
-- The table itself was created by
-- 20261212000000_decision_explanation_templates.sql. That file already ran on
-- the remote database, so Supabase does not run it again. This new file owns
-- the seed rows and can be pushed like any other migration.
--
-- priority_signature uses the priorities the user sets (percent), sorted by
-- criterion id. The values below are the default priorities of each
-- subcategory in `SubcategoryDefaults.prioritiesBySubcategory`
-- (lib/features/criteria_selection/domain/services/subcategory_defaults.dart).
-- `test/template_signature_test.dart` fails when the two do not match.

-- Remove the two starter rows from the first migration. They were replaced by
-- the rows below. The smartphone starter row has the same signature as the new
-- default set, so it is removed here before it is inserted again with the new
-- text.
delete from public.decision_explanation_templates
where (lower(btrim(subcategory)), priority_signature) in (
  ('laptop', 'battery=12.5|price=31.25|ram=25|storage=25|weight=6.25'),
  ('smartphone', 'battery=20|camera=15|display=10|price=25|ram=15|storage=15')
);

-- ------------------------------------------------------------
-- Technology
-- ------------------------------------------------------------
insert into public.decision_explanation_templates (
  subcategory,
  priority_signature,
  explanation
)
values
(
  'laptop',
  'battery=10|price=25|processor=20|ram=20|storage=20|weight=5',
  '{{summary}} {{head_to_head}} For a laptop, the weighted balance between price, memory, storage, processor class, battery life and weight decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'smartphone',
  'battery=20|camera=15|display=10|price=25|ram=15|storage=15',
  '{{summary}} {{head_to_head}} For a smartphone, the weighted balance between price, memory, storage, battery, camera and display decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'tablet',
  'battery=25|price=25|ram=15|screen_size=20|storage=15',
  '{{summary}} {{head_to_head}} For a tablet, the weighted balance between price, memory, storage, battery and screen size decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'monitor',
  'panel=20|price=25|refresh_rate=15|resolution=20|screen_size=20',
  '{{summary}} {{head_to_head}} For a monitor, the weighted balance between price, screen size, refresh rate, resolution and panel type decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'gaming pc',
  'cpu_score=20|gpu=25|price=20|ram=20|storage=15',
  '{{summary}} {{head_to_head}} For a gaming PC, the weighted balance between price, memory, storage, graphics card and CPU score decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'processor',
  'base_clock=20|cores=20|price=25|tdp=20|threads=15',
  '{{summary}} {{head_to_head}} For a processor, the weighted balance between price, cores, threads, base clock and power draw decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'graphics card',
  'boost_clock=15|cuda_cores=20|price=20|tdp=20|vram=25',
  '{{summary}} {{head_to_head}} For a graphics card, the weighted balance between price, memory, compute units, boost clock and power draw decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
-- ------------------------------------------------------------
-- Education
-- ------------------------------------------------------------
(
  'course',
  'duration=20|instructor_experience=25|price=30|rating=25',
  '{{summary}} {{head_to_head}} For a course, the weighted balance between price, rating, duration and instructor experience decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'certification',
  'industry_recognition=25|preparation_time=20|price=30|validity=25',
  '{{summary}} {{head_to_head}} For a certification, the weighted balance between price, industry recognition, validity and preparation time decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'bootcamp',
  'duration=20|job_placement=25|price=30|rating=25',
  '{{summary}} {{head_to_head}} For a bootcamp, the weighted balance between price, rating, duration and job placement decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'university',
  'campus_safety=15|job_placement_rate=35|price=25|student_satisfaction=25',
  '{{summary}} {{head_to_head}} For a university, the weighted balance between price, campus safety, student satisfaction and job placement rate decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'training program',
  'curriculum_quality=25|duration=20|price=30|rating=25',
  '{{summary}} {{head_to_head}} For a training program, the weighted balance between price, rating, duration and curriculum quality decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
-- ------------------------------------------------------------
-- Fashion
-- ------------------------------------------------------------
(
  'dress',
  'comfort=15|durability=10|material=20|price=30|style=25',
  '{{summary}} {{head_to_head}} For a dress, the weighted balance between price, style, material, comfort and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'shoes',
  'comfort=25|durability=15|price=30|rating=20|weight=10',
  '{{summary}} {{head_to_head}} For shoes, the weighted balance between price, rating, comfort, weight and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'accessories',
  'durability=25|material=20|price=30|style=25',
  '{{summary}} {{head_to_head}} For accessories, the weighted balance between price, material, style and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'bags',
  'capacity=20|durability=20|price=25|rating=20|weight=15',
  '{{summary}} {{head_to_head}} For bags, the weighted balance between price, rating, capacity, weight and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'jewelry',
  'durability=25|material=20|price=30|style=25',
  '{{summary}} {{head_to_head}} For jewelry, the weighted balance between price, material, style and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
),
(
  'outerwear',
  'durability=20|material=20|price=25|warmth=20|water_resistance=15',
  '{{summary}} {{head_to_head}} For outerwear, the weighted balance between price, warmth, water resistance, material and durability decides the result, and {{top}} keeps the best balance of those points. {{key_insight}}'
)
on conflict do nothing;
