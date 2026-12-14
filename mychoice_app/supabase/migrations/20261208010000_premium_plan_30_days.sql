-- ============================================================
-- Premium berlaku 30 hari, lalu otomatis kembali ke Basic
-- ============================================================
-- 1. Kolom plan_expires_at menyimpan kapan premium berakhir.
--    null pada plan premium = tanpa batas (khusus data lama/manual).
-- 2. has_active_premium() adalah satu-satunya acuan "premium aktif".
-- 3. sync_expired_premium_plans() mengubah premium yang sudah lewat
--    masa aktifnya menjadi basic. Fungsi ini aman dipanggil berkali-kali.
-- ============================================================

alter table public.users
  add column if not exists plan_expires_at timestamptz;

comment on column public.users.plan_expires_at is
  'Batas akhir masa aktif premium. Setelah lewat, plan otomatis kembali ke basic.';

-- Premium yang sudah ada diberi masa aktif 30 hari sejak migration ini jalan.
update public.users
  set plan_expires_at = now() + interval '30 days'
  where plan = 'premium' and plan_expires_at is null;

-- ------------------------------------------------------------
-- Helper: apakah user sedang premium dan masih dalam masa aktif
-- ------------------------------------------------------------
create or replace function public.has_active_premium(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.users
    where id_pengguna = p_user_id
      and plan = 'premium'
      and (plan_expires_at is null or plan_expires_at > now())
  );
$$;

revoke all on function public.has_active_premium(uuid) from public;
grant execute on function public.has_active_premium(uuid) to authenticated;

-- ------------------------------------------------------------
-- Ubah premium yang sudah kedaluwarsa menjadi basic
-- ------------------------------------------------------------
create or replace function public.sync_expired_premium_plans()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  update public.users
    set plan = 'basic',
        plan_expires_at = null
    where plan = 'premium'
      and plan_expires_at is not null
      and plan_expires_at <= now();
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

revoke all on function public.sync_expired_premium_plans() from public;
grant execute on function public.sync_expired_premium_plans() to authenticated;

-- Kalau pg_cron tersedia, jalankan pengecekan tiap jam supaya plan
-- benar-benar turun ke basic tanpa menunggu user membuka aplikasi.
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if exists (select 1 from cron.job where jobname = 'expire-premium-plans') then
      execute 'select cron.unschedule(''expire-premium-plans'')';
    end if;
    execute 'select cron.schedule(''expire-premium-plans'', ''17 * * * *'', '
      '''select public.sync_expired_premium_plans()'')';
  end if;
end
$$;

-- ------------------------------------------------------------
-- is_premium_user(): pakai masa aktif, bukan hanya kolom plan
-- ------------------------------------------------------------
create or replace function public.is_premium_user()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.has_active_premium((select auth.uid()));
$$;

revoke all on function public.is_premium_user() from public;
grant execute on function public.is_premium_user() to authenticated;

-- ------------------------------------------------------------
-- Profil: tampilkan plan yang benar-benar berlaku + tanggal berakhir
-- ------------------------------------------------------------
drop function if exists public.get_user_profile();

create function public.get_user_profile()
returns table (
  id_pengguna uuid,
  nama text,
  email text,
  role text,
  plan text,
  tanggal_dibuat timestamptz,
  avatar_path text,
  plan_expires_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    u.id_pengguna,
    u.nama,
    u.email,
    u.role,
    case
      when u.plan = 'premium'
        and u.plan_expires_at is not null
        and u.plan_expires_at <= now() then 'basic'
      else u.plan
    end as plan,
    u.tanggal_dibuat,
    u.avatar_path,
    u.plan_expires_at
  from public.users as u
  where u.id_pengguna = (select auth.uid());
$$;

revoke all on function public.get_user_profile() from public;
grant execute on function public.get_user_profile() to authenticated;

-- ------------------------------------------------------------
-- Kuota What-If: premium hanya dihitung selama masa aktif
-- ------------------------------------------------------------
create or replace function public.what_if_simulation_limit(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (
      select 1 from public.users
      where id_pengguna = p_user_id and role = 'admin'
    ) then 1000
    when public.has_active_premium(p_user_id) then 3
    else 1
  end;
$$;

revoke all on function public.what_if_simulation_limit(uuid) from public;
grant execute on function public.what_if_simulation_limit(uuid) to authenticated;

-- ------------------------------------------------------------
-- Retensi riwayat keputusan mengikuti premium aktif
-- ------------------------------------------------------------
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
        when public.has_active_premium(u.id_pengguna) then 30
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

-- ------------------------------------------------------------
-- Admin mengubah plan: premium selalu diberi 30 hari
-- ------------------------------------------------------------
create or replace function public.admin_update_user_access(
  p_target_user_id uuid,
  p_role text,
  p_plan text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.users;
begin
  if not public.is_admin_user() then
    raise exception using errcode = '42501', message = 'ADMIN_REQUIRED';
  end if;
  if p_role is null or p_plan is null
    or p_role not in ('user', 'admin')
    or p_plan not in ('basic', 'premium') then
    raise exception using errcode = '22023', message = 'INVALID_ACCESS_SETTINGS';
  end if;

  select *
    into target
    from public.users
    where id_pengguna = p_target_user_id
    for update;
  if not found then
    raise exception using errcode = 'P0002', message = 'USER_NOT_FOUND';
  end if;
  if target.id_pengguna = (select auth.uid()) and p_role <> 'admin' then
    raise exception using errcode = '42501', message = 'CANNOT_DEMOTE_SELF';
  end if;
  if target.role = 'admin' and p_role = 'user' and (
    select count(*)
    from public.users
    where role = 'admin' and status_akun = 'aktif'
  ) <= 1 then
    raise exception using errcode = '23514', message = 'LAST_ACTIVE_ADMIN';
  end if;

  update public.users
    set role = p_role,
        plan = p_plan,
        plan_expires_at = case
          -- Premium baru / perpanjangan: mulai 30 hari dari sekarang.
          when p_plan = 'premium'
            and (
              target.plan <> 'premium'
              or target.plan_expires_at is null
              or target.plan_expires_at <= now()
            )
            then now() + interval '30 days'
          -- Masih premium dan masa aktif masih jalan: jangan direset.
          when p_plan = 'premium' then target.plan_expires_at
          else null
        end
    where id_pengguna = p_target_user_id
    returning * into target;
  return to_jsonb(target);
end
$$;

revoke all on function public.admin_update_user_access(uuid, text, text)
  from public;
grant execute on function public.admin_update_user_access(uuid, text, text)
  to authenticated;

-- ------------------------------------------------------------
-- Batas keputusan harian Basic tidak berlaku untuk premium aktif
-- ------------------------------------------------------------
create or replace function public.can_create_user_decision_today()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  current_role text;
  account_status text;
  today_jakarta date := (now() at time zone 'Asia/Jakarta')::date;
  day_start timestamptz;
  day_end timestamptz;
  existing_count integer;
begin
  if current_user_id is null then
    raise exception using errcode = '28000', message = 'AUTHENTICATION_REQUIRED';
  end if;

  select role, status_akun
    into current_role, account_status
    from public.users
    where id_pengguna = current_user_id;
  if not found or account_status <> 'aktif' then
    raise exception using errcode = '42501', message = 'ACCOUNT_NOT_ACTIVE';
  end if;

  if coalesce(current_role, 'user') = 'admin'
    or public.has_active_premium(current_user_id) then
    return true;
  end if;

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

  return existing_count < 1;
end
$$;

revoke all on function public.can_create_user_decision_today() from public;
grant execute on function public.can_create_user_decision_today()
  to authenticated;

create or replace function public.create_user_decision_history(
  p_category text,
  p_subcategory text,
  p_title text,
  p_score double precision,
  p_final_option text,
  p_decision_date timestamptz,
  p_priorities jsonb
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
    priorities
  )
  values (
    current_user_id,
    p_category,
    p_subcategory,
    trim(p_title),
    p_score,
    p_final_option,
    coalesce(p_decision_date, now()),
    coalesce(p_priorities, '{}'::jsonb)
  )
  returning * into created;

  return to_jsonb(created);
end
$$;

revoke all on function public.create_user_decision_history(
  text, text, text, double precision, text, timestamptz, jsonb
) from public;
grant execute on function public.create_user_decision_history(
  text, text, text, double precision, text, timestamptz, jsonb
) to authenticated;
