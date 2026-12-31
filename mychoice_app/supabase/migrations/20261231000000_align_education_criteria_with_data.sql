-- DITERAPKAN 31 Desember 2026 ke proyek MyChoice (mwthzxveegbjpiujolzb).
-- Selaraskan kriteria Education dengan atribut yang benar-benar ada
-- di public.catalog_options.atribut.
--
-- Masalah sebelumnya:
--   - Bootcamp punya kriteria "Instruction set" (isa) dan "Learning track"
--     (tracks) yang tidak ada datanya di katalog Education.
--   - University punya "Featured program", "Institution type", "Ranking"
--     yang tidak ada di data; data justru punya study_program, level, field,
--     cluster, accreditation.
--   - Certification punya Level/Validity yang kosong, padahal data punya
--     type, format, duration, exam_fee/price.
--   - Course punya Language yang kosong di semua baris.
--   - Training Program punya Certificate/Language yang kosong.
--
-- Migration ini idempotent dan hanya mengubah baris kriteria milik
-- subkategori Education.

begin;

do $$
declare
  edu_course bigint;
  edu_cert bigint;
  edu_bootcamp bigint;
  edu_university bigint;
  edu_training bigint;
begin
  select sk.id_sub_kategori into edu_course
  from public.subcategories sk
  join public.categories k on k.id_kategori = sk.id_kategori
  where k.nama_kategori = 'Education' and sk.nama_sub_kategori = 'Course';

  select sk.id_sub_kategori into edu_cert
  from public.subcategories sk
  join public.categories k on k.id_kategori = sk.id_kategori
  where k.nama_kategori = 'Education' and sk.nama_sub_kategori = 'Certification';

  select sk.id_sub_kategori into edu_bootcamp
  from public.subcategories sk
  join public.categories k on k.id_kategori = sk.id_kategori
  where k.nama_kategori = 'Education' and sk.nama_sub_kategori = 'Bootcamp';

  select sk.id_sub_kategori into edu_university
  from public.subcategories sk
  join public.categories k on k.id_kategori = sk.id_kategori
  where k.nama_kategori = 'Education' and sk.nama_sub_kategori = 'University';

  select sk.id_sub_kategori into edu_training
  from public.subcategories sk
  join public.categories k on k.id_kategori = sk.id_kategori
  where k.nama_kategori = 'Education' and sk.nama_sub_kategori = 'Training Program';

  -- 1. Hapus kriteria yang tidak punya data di katalog Education.
  delete from public.criteria
  where id_sub_kategori = edu_course
    and lower(trim(nama_kriteria)) in ('language', 'bahasa');

  delete from public.criteria
  where id_sub_kategori = edu_cert
    and lower(trim(nama_kriteria)) in ('level', 'validity period', 'masa berlaku');

  delete from public.criteria
  where id_sub_kategori = edu_bootcamp
    and lower(trim(nama_kriteria)) in ('instruction set', 'isa tersedia', 'learning track', 'jalur belajar');

  delete from public.criteria
  where id_sub_kategori = edu_university
    and lower(trim(nama_kriteria)) in ('featured program', 'program unggulan', 'institution type', 'jenis institusi', 'ranking', 'peringkat');

  delete from public.criteria
  where id_sub_kategori = edu_training
    and lower(trim(nama_kriteria)) in ('certificate', 'sertifikat', 'language', 'bahasa');

  -- 2. Pastikan kunci atribut kriteria yang tersisa benar.
  update public.criteria set atribut_key = 'price', jenis_kriteria = 'cost'
  where id_sub_kategori in (edu_course, edu_bootcamp, edu_training)
    and lower(trim(nama_kriteria)) = 'price';

  update public.criteria set atribut_key = 'duration', jenis_kriteria = 'cost'
  where id_sub_kategori in (edu_course, edu_bootcamp, edu_training)
    and lower(trim(nama_kriteria)) = 'duration';

  update public.criteria set atribut_key = 'format', jenis_kriteria = 'benefit'
  where id_sub_kategori in (edu_course, edu_bootcamp, edu_training)
    and lower(trim(nama_kriteria)) = 'format';

  update public.criteria set atribut_key = 'exam_fee', jenis_kriteria = 'cost'
  where id_sub_kategori = edu_cert
    and lower(trim(nama_kriteria)) = 'exam fee';

  update public.criteria set nama_kriteria = 'Study duration', atribut_key = 'duration', jenis_kriteria = 'cost'
  where id_sub_kategori = edu_cert
    and lower(trim(nama_kriteria)) in ('study duration', 'durasi belajar');

  update public.criteria set atribut_key = 'level', jenis_kriteria = 'benefit'
  where id_sub_kategori = edu_course
    and lower(trim(nama_kriteria)) = 'level';

  update public.criteria set atribut_key = 'certificate', jenis_kriteria = 'benefit'
  where id_sub_kategori = edu_course
    and lower(trim(nama_kriteria)) = 'certificate';

  update public.criteria set atribut_key = 'location', jenis_kriteria = 'benefit'
  where id_sub_kategori = edu_university
    and lower(trim(nama_kriteria)) = 'location';

  update public.criteria set atribut_key = 'tuition', jenis_kriteria = 'cost'
  where id_sub_kategori = edu_university
    and lower(trim(nama_kriteria)) = 'tuition fee';

  -- 3. Tambahkan kriteria yang cocok dengan data katalog.
  insert into public.criteria (id_sub_kategori, nama_kriteria, atribut_key, jenis_kriteria, satuan)
  values
    (edu_course, 'Format', 'format', 'benefit', null),
    (edu_cert, 'Format', 'format', 'benefit', null),
    (edu_cert, 'Type', 'type', 'benefit', null),
    (edu_bootcamp, 'Curriculum', 'curriculum', 'benefit', null),
    (edu_university, 'Study program', 'study_program', 'benefit', null),
    (edu_university, 'Level', 'level', 'benefit', null),
    (edu_university, 'Field', 'field', 'benefit', null),
    (edu_university, 'Cluster', 'cluster', 'benefit', null),
    (edu_university, 'Accreditation', 'accreditation', 'benefit', null),
    (edu_training, 'Type', 'type', 'benefit', null),
    (edu_training, 'Learning materials', 'materials', 'benefit', null)
  on conflict (id_sub_kategori, nama_kriteria) do update
    set atribut_key = excluded.atribut_key,
        jenis_kriteria = excluded.jenis_kriteria,
        satuan = excluded.satuan;
end
$$;

commit;
