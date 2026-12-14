-- ============================================================
-- Kuota What-If: sertakan plan yang dipakai server
-- ============================================================
-- Sebelumnya aplikasi hanya menerima limit (1/3/1000), sehingga sulit
-- membedakan "basic" dan "premium yang kuotanya habis". Sekarang respons
-- juga membawa nama plan efektif yang dihitung server.
-- ============================================================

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
  v_plan text;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  v_limit := public.what_if_simulation_limit(v_user);
  select count(*) into v_used
  from public.what_if_simulations
  where user_id = v_user and decision_key = p_decision_key;

  select case
      when role = 'admin' then 'admin'
      when public.has_active_premium(id_pengguna) then 'premium'
      else 'basic'
    end
    into v_plan
    from public.users
    where id_pengguna = v_user;

  return jsonb_build_object(
    'allowed', v_used < v_limit,
    'used', v_used,
    'limit', v_limit,
    'remaining', greatest(v_limit - v_used, 0),
    'plan', coalesce(v_plan, 'basic')
  );
end;
$$;

revoke all on function public.get_user_what_if_quota(text) from public;
grant execute on function public.get_user_what_if_quota(text) to authenticated;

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
  v_plan text;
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

  select case
      when role = 'admin' then 'admin'
      when public.has_active_premium(id_pengguna) then 'premium'
      else 'basic'
    end
    into v_plan
    from public.users
    where id_pengguna = v_user;

  if v_used >= v_limit then
    return jsonb_build_object(
      'allowed', false,
      'used', v_used,
      'limit', v_limit,
      'remaining', 0,
      'plan', coalesce(v_plan, 'basic')
    );
  end if;

  insert into public.what_if_simulations (user_id, decision_key)
  values (v_user, p_decision_key);

  return jsonb_build_object(
    'allowed', true,
    'used', v_used + 1,
    'limit', v_limit,
    'remaining', greatest(v_limit - v_used - 1, 0),
    'plan', coalesce(v_plan, 'basic')
  );
end;
$$;

revoke all on function public.reserve_user_what_if_simulation(text) from public;
grant execute on function public.reserve_user_what_if_simulation(text) to authenticated;
