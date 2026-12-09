-- ============================================================
-- Direktori admin: sertakan tanggal berakhir premium
-- ============================================================
-- Supaya admin bisa melihat kapan akun premium akan turun ke basic,
-- admin_list_users() ikut mengembalikan plan_expires_at.
-- ============================================================

drop function if exists public.admin_list_users();

create function public.admin_list_users()
returns table (
  id_pengguna uuid,
  nama text,
  email text,
  role text,
  plan text,
  status_akun text,
  tanggal_dibuat timestamptz,
  plan_expires_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_admin_user() then
    raise exception using errcode = '42501', message = 'ADMIN_REQUIRED';
  end if;

  return query
    select
      u.id_pengguna::uuid,
      u.nama::text,
      u.email::text,
      u.role::text,
      u.plan::text,
      u.status_akun::text,
      u.tanggal_dibuat::timestamptz,
      u.plan_expires_at::timestamptz
    from public.users as u
    order by u.tanggal_dibuat desc;
end
$$;

revoke all on function public.admin_list_users() from public;
grant execute on function public.admin_list_users() to authenticated;
