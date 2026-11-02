-- =====================================================================
-- EcoBin UIM - RLS, Hak Akses, dan Realtime
-- =====================================================================

alter table public.profiles enable row level security;
alter table public.smart_bins enable row level security;
alter table public.tasks enable row level security;
alter table public.telemetry_logs enable row level security;
alter table public.fleet_locations enable row level security;
alter table public.sync_audit_logs enable row level security;

-- PROFILES: semua user login boleh membaca; hanya admin boleh menulis langsung.
drop policy if exists profiles_select_authenticated on public.profiles;
create policy profiles_select_authenticated
on public.profiles for select
to authenticated
using (true);

drop policy if exists profiles_admin_all on public.profiles;
create policy profiles_admin_all
on public.profiles for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- SMART BINS: semua user login boleh membaca; hanya admin boleh mengubah master data.
drop policy if exists bins_select_authenticated on public.smart_bins;
create policy bins_select_authenticated
on public.smart_bins for select
to authenticated
using (true);

drop policy if exists bins_admin_all on public.smart_bins;
create policy bins_admin_all
on public.smart_bins for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- TASKS: semua user login boleh membaca status tugas (perlu untuk badge "sudah diambil").
-- Penulisan dilakukan lewat RPC claim/release/complete (security definer).
drop policy if exists tasks_select_authenticated on public.tasks;
create policy tasks_select_authenticated
on public.tasks for select
to authenticated
using (true);

drop policy if exists tasks_admin_all on public.tasks;
create policy tasks_admin_all
on public.tasks for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- TELEMETRI: hanya baca lewat client. Insert hanya lewat service_role / bridge.
drop policy if exists telemetry_select_authenticated on public.telemetry_logs;
create policy telemetry_select_authenticated
on public.telemetry_logs for select
to authenticated
using (true);

-- FLEET: hanya baca lewat client. Insert hanya lewat RPC ping_location / sync_burst.
drop policy if exists fleet_select_authenticated on public.fleet_locations;
create policy fleet_select_authenticated
on public.fleet_locations for select
to authenticated
using (true);

-- AUDIT SYNC: hanya admin.
drop policy if exists sync_audit_admin_select on public.sync_audit_logs;
create policy sync_audit_admin_select
on public.sync_audit_logs for select
to authenticated
using (public.is_admin());

-- GRANT TABEL
revoke all on all tables in schema public from anon;
grant select on public.profiles, public.smart_bins, public.tasks,
  public.telemetry_logs, public.fleet_locations, public.sync_audit_logs
  to authenticated;
grant all on public.smart_bins, public.tasks to authenticated;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;

-- GRANT FUNCTION
revoke all on function public.is_admin() from public;
revoke all on function public.set_shift_status(text) from public;
revoke all on function public.update_my_profile(text, text) from public;
revoke all on function public.claim_task(text) from public;
revoke all on function public.release_task(text) from public;
revoke all on function public.complete_task(text, text) from public;
revoke all on function public.ping_location(numeric, numeric, numeric, numeric, integer) from public;
revoke all on function public.sync_burst(text, jsonb) from public;
revoke all on function public.haversine_km(numeric, numeric, numeric, numeric) from public;

grant execute on function public.is_admin() to authenticated;
grant execute on function public.set_shift_status(text) to authenticated;
grant execute on function public.update_my_profile(text, text) to authenticated;
grant execute on function public.claim_task(text) to authenticated;
grant execute on function public.release_task(text) to authenticated;
grant execute on function public.complete_task(text, text) to authenticated;
grant execute on function public.ping_location(numeric, numeric, numeric, numeric, integer) to authenticated;
grant execute on function public.sync_burst(text, jsonb) to authenticated;

-- REALTIME PUBLICATION
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'smart_bins'
  ) then
    execute 'alter publication supabase_realtime add table public.smart_bins';
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'tasks'
  ) then
    execute 'alter publication supabase_realtime add table public.tasks';
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'fleet_locations'
  ) then
    execute 'alter publication supabase_realtime add table public.fleet_locations';
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profiles'
  ) then
    execute 'alter publication supabase_realtime add table public.profiles';
  end if;
end $$;
