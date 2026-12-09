-- ============================================================
-- Kuota What-If Simulation per keputusan
-- ============================================================
-- Basic : maksimal 1 simulasi per keputusan
-- Premium : maksimal 3 simulasi per keputusan
-- Admin : tidak dibatasi (1000 sebagai pengaman)
--
-- `decision_key` adalah sidik jari keputusan (kategori + subkategori +
-- daftar alternatif), sehingga simulasi untuk keputusan yang sama dihitung
-- bersama dan tidak bisa diakali dengan membuka ulang halaman.
-- ============================================================

create table if not exists public.what_if_simulations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  decision_key text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_what_if_simulations_user_key
  on public.what_if_simulations (user_id, decision_key, created_at desc);

alter table public.what_if_simulations enable row level security;

grant select on public.what_if_simulations to authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_policy
    where polname = 'what_if_simulations_own_read'
      and polrelid = 'public.what_if_simulations'::regclass
  ) then
    create policy what_if_simulations_own_read
      on public.what_if_simulations
      for select
      to authenticated
      using (user_id = (select auth.uid()));
  end if;
end
$$;

comment on table public.what_if_simulations is
  'Catatan pemakaian What-If Simulation per user per keputusan. '
  'Ditulis lewat RPC reserve_user_what_if_simulation().';

-- Batas simulasi mengikuti paket user.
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
    when exists (
      select 1 from public.users
      where id_pengguna = p_user_id and plan = 'premium'
    ) then 3
    else 1
  end;
$$;

revoke all on function public.what_if_simulation_limit(uuid) from public;
grant execute on function public.what_if_simulation_limit(uuid) to authenticated;

-- Sisa kuota tanpa memakai jatah (dipakai UI untuk menampilkan status).
create or replace function public.get_user_what_if_quota(p_decision_key text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_limit integer;
  v_used integer;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  v_limit := public.what_if_simulation_limit(v_user);
  select count(*) into v_used
  from public.what_if_simulations
  where user_id = v_user and decision_key = p_decision_key;

  return jsonb_build_object(
    'allowed', v_used < v_limit,
    'used', v_used,
    'limit', v_limit,
    'remaining', greatest(v_limit - v_used, 0)
  );
end;
$$;

revoke all on function public.get_user_what_if_quota(text) from public;
grant execute on function public.get_user_what_if_quota(text) to authenticated;

-- Pakai satu jatah simulasi. Mengembalikan allowed=false bila kuota habis.
create or replace function public.reserve_user_what_if_simulation(
  p_decision_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_limit integer;
  v_used integer;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if p_decision_key is null or btrim(p_decision_key) = '' then
    raise exception 'DECISION_KEY_REQUIRED';
  end if;

  v_limit := public.what_if_simulation_limit(v_user);
  select count(*) into v_used
  from public.what_if_simulations
  where user_id = v_user and decision_key = p_decision_key;

  if v_used >= v_limit then
    return jsonb_build_object(
      'allowed', false,
      'used', v_used,
      'limit', v_limit,
      'remaining', 0
    );
  end if;

  insert into public.what_if_simulations (user_id, decision_key)
  values (v_user, p_decision_key);

  return jsonb_build_object(
    'allowed', true,
    'used', v_used + 1,
    'limit', v_limit,
    'remaining', greatest(v_limit - v_used - 1, 0)
  );
end;
$$;

revoke all on function public.reserve_user_what_if_simulation(text) from public;
grant execute on function public.reserve_user_what_if_simulation(text) to authenticated;
