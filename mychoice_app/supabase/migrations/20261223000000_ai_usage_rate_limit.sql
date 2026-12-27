-- ============================================================
-- AI usage quota (rate limit) for the ai-proxy edge function
-- ============================================================
-- The edge function calls consume_ai_quota for every AI request from a
-- signed-in user. Only the service_role may read or change this table, so
-- users cannot change their own quota from the app.
--
-- This migration has NOT been applied to the remote database when it was
-- written. Apply it only after approval.

create table if not exists public.ai_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  request_count integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

alter table public.ai_usage enable row level security;

-- No policies: only service_role (used by the edge function) can access it.
revoke all on table public.ai_usage from anon, authenticated;

create or replace function public.consume_ai_quota(
  p_user_id uuid,
  p_limit integer
)
returns table (allowed boolean, used integer, remaining integer)
language plpgsql
security definer
set search_path = public
as $$
declare
  new_count integer;
  limit_value integer := greatest(coalesce(p_limit, 40), 1);
begin
  insert into public.ai_usage (user_id, day, request_count, updated_at)
  values (p_user_id, (now() at time zone 'utc')::date, 1, now())
  on conflict (user_id, day)
  do update set request_count = public.ai_usage.request_count + 1,
                updated_at = now()
  returning request_count into new_count;

  return query
    select new_count <= limit_value,
           new_count,
           greatest(limit_value - new_count, 0);
end;
$$;

revoke all on function public.consume_ai_quota(uuid, integer)
  from public, anon, authenticated;
grant execute on function public.consume_ai_quota(uuid, integer)
  to service_role;
