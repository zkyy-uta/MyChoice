-- ============================================================
-- Onboarding guide tour: satu kali per akun (disimpan di database)
-- ============================================================
-- `tour_completed_at` menyimpan waktu user menyelesaikan atau melewati
-- panduan. NULL berarti panduan belum selesai, sehingga panduan tetap
-- muncul pada login pertama. Kolom ditambahkan tanpa menghapus atau
-- menimpa data user yang sudah ada.
-- ============================================================

alter table public.users
  add column if not exists tour_completed_at timestamptz;

comment on column public.users.tour_completed_at is
  'Waktu user menyelesaikan atau melewati onboarding guide tour. NULL = belum selesai.';

-- Status panduan untuk user yang sedang login.
create or replace function public.is_guided_tour_completed()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.users
    where id_pengguna = (select auth.uid())
      and tour_completed_at is not null
  );
$$;

revoke all on function public.is_guided_tour_completed() from public;
grant execute on function public.is_guided_tour_completed() to authenticated;

-- Tandai panduan selesai (dipanggil saat Finish atau Skip). Nilai yang sudah
-- terisi tidak ditimpa, sehingga status tetap stabil di semua perangkat.
create or replace function public.complete_guided_tour()
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_completed_at timestamptz;
begin
  if (select auth.uid()) is null then
    raise exception using
      errcode = '28000',
      message = 'AUTHENTICATION_REQUIRED';
  end if;

  update public.users
    set tour_completed_at = coalesce(tour_completed_at, now())
    where id_pengguna = (select auth.uid())
    returning tour_completed_at into v_completed_at;

  if v_completed_at is null then
    raise exception using
      errcode = 'P0002',
      message = 'USER_NOT_FOUND';
  end if;

  return v_completed_at;
end;
$$;

revoke all on function public.complete_guided_tour() from public;
grant execute on function public.complete_guided_tour() to authenticated;
