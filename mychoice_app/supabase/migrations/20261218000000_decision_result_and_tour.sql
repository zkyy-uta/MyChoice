-- ============================================================
-- Simpan hasil keputusan asli + dukung buka ulang dari History
-- ============================================================
-- Kolom `result_payload` menyimpan alternatif, kriteria, bobot, matriks,
-- peringkat, dan rincian perhitungan asli. Dengan begitu tombol
-- "View Decision Result" di History menampilkan hasil yang tersimpan,
-- bukan menghitung ulang keputusan.
-- ============================================================

alter table public.decision_histories
  add column if not exists result_payload jsonb not null default '{}'::jsonb;

comment on column public.decision_histories.result_payload is
  'Hasil keputusan asli (alternatif, kriteria, bobot, peringkat, analisis) '
  'untuk dibuka kembali dari History.';

-- Simpan riwayat keputusan baru beserta hasil aslinya.
drop function if exists public.create_user_decision_history(
  text, text, text, double precision, text, timestamptz, jsonb
);

create or replace function public.create_user_decision_history(
  p_category text,
  p_subcategory text,
  p_title text,
  p_score double precision,
  p_final_option text,
  p_decision_date timestamptz,
  p_priorities jsonb,
  p_result_payload jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  current_role text;
  account_status text;
  today_jakarta date := (clock_timestamp() at time zone 'Asia/Jakarta')::date;
  day_start timestamptz;
  day_end timestamptz;
  existing_count integer;
  created public.decision_histories;
begin
  if current_user_id is null then
    raise exception using errcode = '28000', message = 'AUTHENTICATION_REQUIRED';
  end if;
  if nullif(trim(p_title), '') is null
    or p_score is null
    or p_score < 0
    or p_score > 1 then
    raise exception using errcode = '22023', message = 'INVALID_DECISION';
  end if;

  select role, status_akun
    into current_role, account_status
    from public.users
    where id_pengguna = current_user_id
    for update;
  if not found or account_status <> 'aktif' then
    raise exception using errcode = '42501', message = 'ACCOUNT_NOT_ACTIVE';
  end if;

  if coalesce(current_role, 'user') <> 'admin'
    and not public.has_active_premium(current_user_id) then
    day_start := today_jakarta::timestamp at time zone 'Asia/Jakarta';
    day_end := (today_jakarta + 1)::timestamp at time zone 'Asia/Jakarta';

    select decision_count
      into existing_count
      from public.decision_daily_usage
      where user_id = current_user_id and local_date = today_jakarta;
    if not found then
      select count(*)::integer
        into existing_count
        from public.decision_histories
        where user_id = current_user_id
          and created_at >= day_start
          and created_at < day_end;
    end if;

    if existing_count >= 1 then
      raise exception using errcode = 'P0001',
        message = 'BASIC_DAILY_DECISION_LIMIT';
    end if;

    insert into public.decision_daily_usage (user_id, local_date, decision_count)
      values (current_user_id, today_jakarta, 1)
      on conflict (user_id, local_date)
      do update set decision_count = decision_daily_usage.decision_count + 1;
  end if;

  insert into public.decision_histories (
    user_id,
    category,
    subcategory,
    title,
    score,
    final_option,
    decision_date,
    priorities,
    result_payload
  )
  values (
    current_user_id,
    p_category,
    p_subcategory,
    trim(p_title),
    p_score,
    p_final_option,
    coalesce(p_decision_date, now()),
    coalesce(p_priorities, '{}'::jsonb),
    coalesce(p_result_payload, '{}'::jsonb)
  )
  returning * into created;

  return to_jsonb(created);
end
$$;

revoke all on function public.create_user_decision_history(
  text, text, text, double precision, text, timestamptz, jsonb, jsonb
) from public;
grant execute on function public.create_user_decision_history(
  text, text, text, double precision, text, timestamptz, jsonb, jsonb
) to authenticated;

-- Daftar riwayat perlu mengembalikan result_payload. Return type berubah,
-- jadi fungsi lama dihapus lebih dulu.
drop function if exists public.get_user_decision_histories();

create function public.get_user_decision_histories()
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
  result_payload jsonb,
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
      dh.result_payload,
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

drop function if exists public.get_user_decision_history(uuid);

create function public.get_user_decision_history(p_id uuid)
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
  result_payload jsonb,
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
      dh.result_payload,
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

drop function if exists public.get_user_decision_history_with_review();

create function public.get_user_decision_history_with_review()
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
  result_payload jsonb,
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
    dh.result_payload,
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
