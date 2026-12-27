-- ============================================================
-- Draft keputusan untuk "Continue Your Decision" di dasbor
-- ============================================================
-- Menyimpan progres halaman Create New Decision ketika user memilih
-- meninggalkan halaman. Satu draft per kombinasi kategori + subkategori
-- per user (draft_key), sehingga melanjutkan draft akan menimpa draft lama
-- untuk kombinasi yang sama.
-- ============================================================

create table if not exists public.decision_drafts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  draft_key text not null,
  category text not null,
  subcategory text,
  title text not null,
  options jsonb not null default '[]'::jsonb,
  criteria jsonb not null default '{}'::jsonb,
  priorities jsonb not null default '{}'::jsonb,
  progress double precision not null default 0
    check (progress >= 0 and progress <= 1),
  step_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, draft_key)
);

create index if not exists idx_decision_drafts_user_updated
  on public.decision_drafts (user_id, updated_at desc);

alter table public.decision_drafts enable row level security;

grant select, insert, update, delete on public.decision_drafts to authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_policy
    where polname = 'decision_drafts_own_all'
      and polrelid = 'public.decision_drafts'::regclass
  ) then
    create policy decision_drafts_own_all
      on public.decision_drafts
      for all
      to authenticated
      using (user_id = (select auth.uid()))
      with check (user_id = (select auth.uid()));
  end if;
end
$$;

comment on table public.decision_drafts is
  'Progres halaman Create New Decision yang disimpan saat user meninggalkan '
  'halaman, lalu ditampilkan di dasbor (Continue Your Decision).';
