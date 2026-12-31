-- DRAFT migration: criteria data types + value mapping (belum dijalankan).
--
-- Sesuai dokumen requirement SAW. File ini disiapkan untuk tahap database
-- berikutnya. Aplikasi mobile saat ini BELUM membaca kolom/tabel baru ini:
-- tipe data masih ditentukan di aplikasi dari nama dan atribut_key kriteria.
-- Jalankan hanya setelah disetujui, lewat `npm run migrate -- --yes`.
--
-- Isi:
--   1. public.criteria: tambah data_type, is_user_selectable, is_active.
--      Kolom arah Benefit/Cost sudah ada: jenis_kriteria (benefit/cost).
--      Kolom satuan sudah ada: satuan.
--   2. public.criteria_value_mappings: aturan konversi nilai kategori.
--   3. public.decision_criteria_preferences: preferensi pengguna per
--      keputusan/kriteria (belum dipakai aplikasi; disiapkan untuk simpan
--      preferensi di riwayat).

begin;

-- 1. Konfigurasi tipe data kriteria -----------------------------------------
alter table public.criteria
  add column if not exists data_type text not null default 'numeric',
  add column if not exists is_user_selectable boolean not null default true,
  add column if not exists is_active boolean not null default true;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'ck_criteria_data_type'
      and conrelid = 'public.criteria'::regclass
  ) then
    alter table public.criteria
      add constraint ck_criteria_data_type
      check (data_type in ('numeric', 'categorical', 'rating', 'boolean'));
  end if;
end
$$;

comment on column public.criteria.data_type is
  'numeric, categorical, rating, boolean. Menentukan cara nilai mentah diubah menjadi angka SAW.';
comment on column public.criteria.jenis_kriteria is
  'Arah SAW: benefit (makin besar makin baik) atau cost (makin kecil makin baik).';

-- Isi awal dari nama kriteria yang sudah dikenal. Hanya mengisi nilai default
-- yang masih numeric, tidak menimpa konfigurasi manual.
update public.criteria
set data_type = case
  when lower(nama_kriteria) in ('sertifikat', 'certificate', 'isa', 'beasiswa', 'scholarship') then 'boolean'
  when lower(nama_kriteria) in ('metode pembelajaran', 'learning method', 'format', 'bahan', 'material', 'gaya', 'style', 'jenis', 'type', 'potongan', 'fit', 'warna', 'color', 'ukuran', 'size') then 'categorical'
  when lower(nama_kriteria) in ('rating', 'kenyamanan', 'comfort', 'ketahanan', 'durability', 'kualitas', 'quality', 'kepuasan', 'satisfaction') then 'rating'
  else data_type
end
where data_type = 'numeric';

-- 2. Aturan konversi nilai kategori -----------------------------------------
create table if not exists public.criteria_value_mappings (
  id_mapping bigint generated always as identity primary key,
  id_kriteria bigint not null references public.criteria(id_kriteria) on delete cascade,
  raw_value text not null,
  mapped_score numeric(10,4) not null check (mapped_score >= 0),
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id_kriteria, raw_value)
);

comment on table public.criteria_value_mappings is
  'Aturan konversi nilai kategori menjadi angka. Untuk kriteria categorical yang bergantung preferensi pengguna, skor runtime memakai preferensi (cocok = 5, lain = 1).';

alter table public.criteria_value_mappings enable row level security;

drop policy if exists criteria_value_mappings_read on public.criteria_value_mappings;
create policy criteria_value_mappings_read
  on public.criteria_value_mappings
  for select
  to anon, authenticated
  using (is_active = true);

-- 3. Preferensi pengguna per kriteria keputusan -----------------------------
-- Disiapkan untuk menyimpan preferensi (mis. Learning Method = Online) bersama
-- bobot dan tipe SAW keputusan. Belum dipakai aplikasi mobile.
do $$
begin
  if to_regclass('public.decision_criteria') is not null then
    execute 'alter table public.decision_criteria '
      'add column if not exists preference_value text';
    execute 'alter table public.decision_criteria '
      'add column if not exists saw_type text';
  end if;
end
$$;

commit;
