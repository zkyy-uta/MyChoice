-- ============================================================
-- AI Suggestion quota per decision (retry limit)
-- ============================================================
-- Basic: 1 retry (2 attempts total).
-- Premium/Admin: 3 retries (4 attempts total).
--
-- The ai-proxy edge function calls consume_ai_suggestion_quota for every
-- task "suggest" request. Only service_role may read or change this table,
-- so the limit cannot be bypassed from the app.
-- ============================================================

create table if not exists public.ai_suggestion_usage (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  decision_key text not null,
  created_at timestamptz not null default now()
);

create index if not exists ai_suggestion_usage_user_decision_idx
  on public.ai_suggestion_usage (user_id, decision_key);

alter table public.ai_suggestion_usage enable row level security;

-- No policies: only service_role (used by the edge function) can access it.
revoke all on table public.ai_suggestion_usage from anon, authenticated;

create or replace function public.consume_ai_suggestion_quota(
  p_user_id uuid,
  p_decision_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit integer;
  v_used integer;
  v_plan text;
begin
  if p_user_id is null then
    raise exception 'USER_REQUIRED';
  end if;
  if p_decision_key is null or btrim(p_decision_key) = '' then
    raise exception 'DECISION_KEY_REQUIRED';
  end if;

  select case
      when role = 'admin' then 'admin'
      when public.has_active_premium(id_pengguna) then 'premium'
      else 'basic'
    end
    into v_plan
    from public.users
    where id_pengguna = p_user_id;

  v_plan := coalesce(v_plan, 'basic');
  v_limit := case when v_plan in ('premium', 'admin') then 4 else 2 end;

  delete from public.ai_suggestion_usage
  where created_at < now() - interval '30 days';

  select count(*) into v_used
  from public.ai_suggestion_usage
  where user_id = p_user_id and decision_key = p_decision_key;

  if v_used >= v_limit then
    return jsonb_build_object(
      'allowed', false,
      'used', v_used,
      'limit', v_limit,
      'remaining', 0,
      'plan', v_plan
    );
  end if;

  insert into public.ai_suggestion_usage (user_id, decision_key)
  values (p_user_id, p_decision_key);

  return jsonb_build_object(
    'allowed', true,
    'used', v_used + 1,
    'limit', v_limit,
    'remaining', greatest(v_limit - v_used - 1, 0),
    'plan', v_plan
  );
end;
$$;

revoke all on function public.consume_ai_suggestion_quota(uuid, text)
  from public, anon, authenticated;
grant execute on function public.consume_ai_suggestion_quota(uuid, text)
  to service_role;
