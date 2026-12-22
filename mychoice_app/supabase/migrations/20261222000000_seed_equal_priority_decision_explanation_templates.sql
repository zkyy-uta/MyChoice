-- ============================================================
-- Equal priority explanation templates for every subcategory
-- ============================================================
-- The table and the default priority rows come from
-- 20261212000000_decision_explanation_templates.sql and
-- 20261213000000_seed_decision_explanation_templates.sql. Both files already
-- ran on the remote database, so this new file adds the next template set.
--
-- Each subcategory gets one row for the set that the "Split evenly" button in
-- Create Decision makes: the 100 percent is shared equally between the default
-- criteria. Whole percents add up to 100, and the extra point goes to the
-- criteria in the order of `SubcategoryDefaults.criteriaBySubcategory`.
-- `test/template_signature_test.dart` fails when these rows and the app do not
-- match.
--
-- priority_signature uses the same format as the default set:
--   criterion_name=weight|criterion_name=weight|...
--   sorted by criterion name, lower case, spaces become "_".
-- The text only uses the placeholders that DecisionExplanationService fills
-- with the real SAW numbers, so the text never invents a value.

insert into public.decision_explanation_templates (
  subcategory,
  priority_signature,
  explanation
)
values
-- ------------------------------------------------------------
-- Technology
-- ------------------------------------------------------------
(
  'laptop',
  'battery=16|price=17|processor=17|ram=17|storage=17|weight=16',
  '{{summary}} {{head_to_head}} With equal priorities, price, memory, storage, processor class, battery life and weight count the same for a laptop, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'smartphone',
  'battery=17|camera=16|display=16|price=17|ram=17|storage=17',
  '{{summary}} {{head_to_head}} With equal priorities, price, memory, storage, battery, camera and display count the same for a smartphone, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'tablet',
  'battery=20|price=20|ram=20|screen_size=20|storage=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, memory, storage, battery and screen size count the same for a tablet, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'monitor',
  'panel=20|price=20|refresh_rate=20|resolution=20|screen_size=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, screen size, refresh rate, resolution and panel type count the same for a monitor, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'gaming pc',
  'cpu_score=20|gpu=20|price=20|ram=20|storage=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, memory, storage, graphics card and CPU score count the same for a gaming PC, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'processor',
  'base_clock=20|cores=20|price=20|tdp=20|threads=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, cores, threads, base clock and power draw count the same for a processor, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'graphics card',
  'boost_clock=20|cuda_cores=20|price=20|tdp=20|vram=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, memory, compute units, boost clock and power draw count the same for a graphics card, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
-- ------------------------------------------------------------
-- Education
-- ------------------------------------------------------------
(
  'course',
  'duration=25|instructor_experience=25|price=25|rating=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, rating, duration and instructor experience count the same for a course, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'certification',
  'industry_recognition=25|preparation_time=25|price=25|validity=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, industry recognition, validity and preparation time count the same for a certification, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'bootcamp',
  'duration=25|job_placement=25|price=25|rating=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, rating, duration and job placement count the same for a bootcamp, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'university',
  'campus_safety=25|job_placement_rate=25|price=25|student_satisfaction=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, campus safety, student satisfaction and job placement rate count the same for a university, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'training program',
  'curriculum_quality=25|duration=25|price=25|rating=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, rating, duration and curriculum quality count the same for a training program, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
-- ------------------------------------------------------------
-- Fashion
-- ------------------------------------------------------------
(
  'dress',
  'comfort=20|durability=20|material=20|price=20|style=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, style, material, comfort and durability count the same for a dress, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'shoes',
  'comfort=20|durability=20|price=20|rating=20|weight=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, rating, comfort, weight and durability count the same for shoes, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'accessories',
  'durability=25|material=25|price=25|style=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, material, style and durability count the same for accessories, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'bags',
  'capacity=20|durability=20|price=20|rating=20|weight=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, rating, capacity, weight and durability count the same for bags, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'jewelry',
  'durability=25|material=25|price=25|style=25',
  '{{summary}} {{head_to_head}} With equal priorities, price, material, style and durability count the same for jewelry, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
),
(
  'outerwear',
  'durability=20|material=20|price=20|warmth=20|water_resistance=20',
  '{{summary}} {{head_to_head}} With equal priorities, price, warmth, water resistance, material and durability count the same for outerwear, and {{top}} has the best overall balance across those criteria. {{key_insight}}'
)
on conflict do nothing;
