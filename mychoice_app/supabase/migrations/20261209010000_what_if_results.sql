-- ============================================================
-- What-If: kuota per keputusan + simpan hasil simulasi
-- ============================================================
-- Sebelumnya `decision_key` adalah sidik jari kategori + subkategori +
-- daftar alternatif. Akibatnya simulasi dari keputusan lama dengan
-- alternatif yang sama ikut terhitung, dan kuota Basic tidak pernah
-- kembali walau user membuat keputusan baru.
--
-- Sekarang aplikasi mengirim kunci unik per keputusan (satu kunci untuk
-- satu hasil keputusan), sehingga:
--   Basic   : 1 simulasi per keputusan
--   Premium : 3 simulasi per keputusan
--   Admin   : 1000 simulasi per keputusan
--
-- Hasil setiap simulasi juga disimpan supaya bisa ditampilkan di detail
-- riwayat keputusan (prioritas asli vs prioritas What-If).
-- ============================================================

-- ------------------------------------------------------------
-- 1. Kolom hasil simulasi + tautan ke riwayat keputusan
-- ------------------------------------------------------------
alter table public.what_if_simulations
  add column if not exists decision_history_id uuid
    references public.decision_histories (id) on delete cascade,
  add column if not exists original_weights jsonb,
  add column if not exists simulated_weights jsonb,
  add column if not exists original_ranking jsonb,
  add column if not exists simulated_ranking jsonb;

create index if not exists idx_what_if_simulations_history
  on public.what_if_simulations (decision_history_id);

comment on column public.what_if_simulations.decision_history_id is
  'Riwayat keputusan pemilik simulasi. Diisi lewat '
  'link_user_what_if_simulations() setelah keputusan disimpan.';

-- ------------------------------------------------------------
-- 2. Batas simulasi: konsisten dengan masa aktif premium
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
-- 3. Reserve: kembalikan id simulasi agar hasil bisa disimpan
-- ------------------------------------------------------------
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
  v_id uuid;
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
  values (v_user, p_decision_key)
  returning id into v_id;

  return jsonb_build_object(
    'allowed', true,
    'used', v_used + 1,
    'limit', v_limit,
    'remaining', greatest(v_limit - v_used - 1, 0),
    'plan', coalesce(v_plan, 'basic'),
    'simulation_id', v_id
  );
end;
$$;

revoke all on function public.reserve_user_what_if_simulation(text) from public;
grant execute on function public.reserve_user_what_if_simulation(text)
  to authenticated;

-- ------------------------------------------------------------
-- 4. Simpan hasil simulasi (dipanggil setelah perhitungan selesai)
-- ------------------------------------------------------------
create or replace function public.save_user_what_if_result(
  p_simulation_id uuid,
  p_original_weights jsonb,
  p_simulated_weights jsonb,
  p_original_ranking jsonb,
  p_simulated_ranking jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  update public.what_if_simulations
    set original_weights = p_original_weights,
        simulated_weights = p_simulated_weights,
        original_ranking = p_original_ranking,
        simulated_ranking = p_simulated_ranking
    where id = p_simulation_id and user_id = v_user;

  if not found then
    raise exception 'SIMULATION_NOT_FOUND';
  end if;
end;
$$;

revoke all on function public.save_user_what_if_result(
  uuid, jsonb, jsonb, jsonb, jsonb
) from public;
grant execute on function public.save_user_what_if_result(
  uuid, jsonb, jsonb, jsonb, jsonb
) to authenticated;

-- ------------------------------------------------------------
-- 5. Tautkan simulasi ke riwayat keputusan saat keputusan disimpan
-- ------------------------------------------------------------
create or replace function public.link_user_what_if_simulations(
  p_decision_key text,
  p_decision_history_id uuid
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_linked integer;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  if not exists (
    select 1 from public.decision_histories
    where id = p_decision_history_id and user_id = v_user
  ) then
    raise exception 'DECISION_HISTORY_NOT_FOUND';
  end if;

  update public.what_if_simulations
    set decision_history_id = p_decision_history_id
    where user_id = v_user
      and decision_key = p_decision_key
      and decision_history_id is null;
  get diagnostics v_linked = row_count;

  return v_linked;
end;
$$;

revoke all on function public.link_user_what_if_simulations(text, uuid)
  from public;
grant execute on function public.link_user_what_if_simulations(text, uuid)
  to authenticated;

-- ------------------------------------------------------------
-- 6. Ambil hasil What-If untuk satu riwayat keputusan
-- ------------------------------------------------------------
create or replace function public.get_user_what_if_results(
  p_decision_history_id uuid
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', s.id,
        'created_at', s.created_at,
        'original_weights', s.original_weights,
        'simulated_weights', s.simulated_weights,
        'original_ranking', s.original_ranking,
        'simulated_ranking', s.simulated_ranking
      )
      order by s.created_at
    ),
    '[]'::jsonb
  )
  from public.what_if_simulations as s
  join public.decision_histories as h
    on h.id = p_decision_history_id
   and h.user_id = (select auth.uid())
  where s.user_id = (select auth.uid())
    and s.decision_history_id = p_decision_history_id
    and s.simulated_ranking is not null;
$$;

revoke all on function public.get_user_what_if_results(uuid) from public;
grant execute on function public.get_user_what_if_results(uuid)
  to authenticated;
