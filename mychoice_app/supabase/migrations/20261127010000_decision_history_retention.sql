-- ============================================================
-- Retensi riwayat keputusan: Basic 7 hari, Premium/Admin 30 hari
-- ============================================================
-- Riwayat yang lebih tua dari batas paket dihapus saat daftar dimuat.
-- Penghapusan dilakukan di server (security definer) agar user tidak bisa
-- mengakali batas dengan mengubah query di aplikasi.
-- ============================================================

create or replace function public.decision_history_retention_days()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (
      select case
        when u.role = 'admin' then 30
        when u.plan = 'premium' then 30
        else 7
      end
      from public.users as u
      where u.id_pengguna = (select auth.uid())
    ),
    7
  );
$$;

revoke all on function public.decision_history_retention_days() from public;
grant execute on function public.decision_history_retention_days() to authenticated;

comment on function public.decision_history_retention_days() is
  'Batas simpan riwayat keputusan: 7 hari untuk Basic, 30 hari untuk Premium/Admin.';

-- Daftar riwayat + ulasan, sekaligus membersihkan baris yang sudah kedaluwarsa.
create or replace function public.get_user_decision_histories()
returns table (
  id uuid,
  user_id uuid,
  category text,
  subcategory text,
  title text,
  score double precision,
  final_option text,
  decision_date timestamptz,
  priorities jsonb,
  created_at timestamptz,
  updated_at timestamptz,
  rating smallint,
  review text
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_retention_days integer;
begin
  if v_user_id is null then
    raise exception using
      errcode = '42501',
      message = 'AUTH_REQUIRED';
  end if;

  v_retention_days := public.decision_history_retention_days();

  delete from public.decision_histories as dh
  where dh.user_id = v_user_id
    and dh.created_at < now() - make_interval(days => v_retention_days);

  return query
    select
      dh.id,
      dh.user_id,
      dh.category,
      dh.subcategory,
      dh.title,
      dh.score,
      dh.final_option,
      dh.decision_date,
      dh.priorities,
      dh.created_at,
      dh.updated_at,
      coalesce(dhr.rating, 0)::smallint as rating,
      dhr.review
    from public.decision_histories as dh
    left join public.decision_history_reviews as dhr
      on dhr.decision_history_id = dh.id
     and dhr.user_id = dh.user_id
    where dh.user_id = v_user_id
    order by dh.created_at desc;
end;
$$;

revoke all on function public.get_user_decision_histories() from public;
grant execute on function public.get_user_decision_histories() to authenticated;

comment on function public.get_user_decision_histories() is
  'Riwayat keputusan milik user login, difilter sesuai retensi paket, '
  'sekaligus menghapus riwayat yang sudah kedaluwarsa.';

-- Satu detail riwayat, tetap menghormati batas retensi.
create or replace function public.get_user_decision_history(p_id uuid)
returns table (
  id uuid,
  user_id uuid,
  category text,
  subcategory text,
  title text,
  score double precision,
  final_option text,
  decision_date timestamptz,
  priorities jsonb,
  created_at timestamptz,
  updated_at timestamptz,
  rating smallint,
  review text
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_retention_days integer;
begin
  if v_user_id is null then
    raise exception using
      errcode = '42501',
      message = 'AUTH_REQUIRED';
  end if;

  v_retention_days := public.decision_history_retention_days();

  return query
    select
      dh.id,
      dh.user_id,
      dh.category,
      dh.subcategory,
      dh.title,
      dh.score,
      dh.final_option,
      dh.decision_date,
      dh.priorities,
      dh.created_at,
      dh.updated_at,
      coalesce(dhr.rating, 0)::smallint as rating,
      dhr.review
    from public.decision_histories as dh
    left join public.decision_history_reviews as dhr
      on dhr.decision_history_id = dh.id
     and dhr.user_id = dh.user_id
    where dh.user_id = v_user_id
      and dh.id = p_id
      and dh.created_at >= now() - make_interval(days => v_retention_days)
    limit 1;
end;
$$;

revoke all on function public.get_user_decision_history(uuid) from public;
grant execute on function public.get_user_decision_history(uuid) to authenticated;

-- Pertahankan fungsi lama tetap konsisten dengan retensi baru.
create or replace function public.get_user_decision_history_with_review()
returns table (
  id uuid,
  user_id uuid,
  category text,
  subcategory text,
  title text,
  score double precision,
  final_option text,
  decision_date timestamptz,
  priorities jsonb,
  created_at timestamptz,
  updated_at timestamptz,
  rating smallint,
  review text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    dh.id,
    dh.user_id,
    dh.category,
    dh.subcategory,
    dh.title,
    dh.score,
    dh.final_option,
    dh.decision_date,
    dh.priorities,
    dh.created_at,
    dh.updated_at,
    coalesce(dhr.rating, 0)::smallint as rating,
    dhr.review
  from public.decision_histories as dh
  left join public.decision_history_reviews as dhr
    on dhr.decision_history_id = dh.id
   and dhr.user_id = dh.user_id
  where dh.user_id = (select auth.uid())
    and dh.created_at >= now() - make_interval(
      days => public.decision_history_retention_days()
    )
  order by dh.created_at desc;
$$;

revoke all on function public.get_user_decision_history_with_review() from public;
grant execute on function public.get_user_decision_history_with_review() to authenticated;
