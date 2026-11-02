-- =====================================================================
-- EcoBin UIM - Auth, Profil, dan Atomic Lock (BR-02)
-- =====================================================================

-- Setiap user baru di Supabase Auth otomatis dibuatkan profil.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (
    id, email, name, role, employee_code, avatar_url, motto
  ) values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
    coalesce((new.raw_user_meta_data->>'role')::public.user_role, 'DRIVER'),
    new.raw_user_meta_data->>'employee_code',
    new.raw_user_meta_data->>'avatar_url',
    new.raw_user_meta_data->>'motto'
  )
  on conflict (id) do update set
    email = excluded.email,
    name = excluded.name,
    role = excluded.role,
    employee_code = excluded.employee_code,
    avatar_url = excluded.avatar_url,
    motto = excluded.motto;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'ADMIN'
  );
$$;

create or replace function public.set_shift_status(p_status text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
begin
  if auth.uid() is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED', 'message', 'Login diperlukan.');
  end if;

  if p_status not in ('AKTIF', 'NONAKTIF') then
    return jsonb_build_object('success', false, 'code', 'INVALID_STATUS', 'message', 'Status harus AKTIF atau NONAKTIF.');
  end if;

  update public.profiles
     set shift_status = p_status::public.shift_status,
         updated_at = now()
   where id = auth.uid()
   returning * into v_profile;

  return jsonb_build_object(
    'success', true,
    'shift_status', v_profile.shift_status,
    'message', 'Status shift diperbarui. GPS hanya aktif saat AKTIF.'
  );
end;
$$;

create or replace function public.update_my_profile(
  p_avatar_url text default null,
  p_motto text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
begin
  if auth.uid() is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED');
  end if;

  update public.profiles
     set avatar_url = coalesce(p_avatar_url, avatar_url),
         motto = coalesce(p_motto, motto),
         updated_at = now()
   where id = auth.uid()
   returning * into v_profile;

  return jsonb_build_object('success', true, 'profile', to_jsonb(v_profile));
end;
$$;

-- BR-02: klaim tugas secara atomik.
-- UPDATE ... WHERE status = 'WAITING' menjadi pengganti Redis SET NX.
create or replace function public.claim_task(p_task_id text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_driver public.profiles;
  v_task public.tasks;
begin
  if v_uid is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED', 'message', 'Login diperlukan.');
  end if;

  select * into v_driver from public.profiles where id = v_uid;
  if v_driver.id is null then
    return jsonb_build_object('success', false, 'code', 'PROFILE_NOT_FOUND', 'message', 'Profil petugas tidak ditemukan.');
  end if;

  if v_driver.shift_status <> 'AKTIF' then
    return jsonb_build_object('success', false, 'code', 'SHIFT_NOT_ACTIVE', 'message', 'Mulai shift terlebih dahulu sebelum mengambil tugas.');
  end if;

  update public.tasks
     set status = 'LOCKED',
         driver_id = v_uid,
         locked_at = now(),
         lock_expires_at = now() + interval '30 minutes',
         updated_at = now()
   where id = p_task_id
     and (
       status = 'WAITING'
       or (status = 'LOCKED' and lock_expires_at is not null and lock_expires_at < now())
     )
  returning * into v_task;

  if v_task.id is not null then
    return jsonb_build_object('success', true, 'task', to_jsonb(v_task), 'message', 'Tugas berhasil diklaim.');
  end if;

  select * into v_task from public.tasks where id = p_task_id;
  if v_task.id is null then
    return jsonb_build_object('success', false, 'code', 'TASK_NOT_FOUND', 'message', 'Tugas tidak ditemukan.');
  end if;

  if v_task.status = 'COMPLETED' then
    return jsonb_build_object('success', false, 'code', 'TASK_COMPLETED', 'message', 'Tugas sudah selesai.');
  end if;

  -- Idempotensi: driver yang sama tidak dianggap konflik.
  if v_task.driver_id = v_uid then
    return jsonb_build_object('success', true, 'task', to_jsonb(v_task), 'message', 'Tugas ini sudah Anda kunci.');
  end if;

  return jsonb_build_object(
    'success', false,
    'code', 'TASK_ALREADY_LOCKED',
    'locked_by', (select name from public.profiles where id = v_task.driver_id),
    'locked_at', v_task.locked_at,
    'message', 'Tugas sedang ditangani petugas lain.'
  );
end;
$$;

create or replace function public.release_task(p_task_id text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_task public.tasks;
begin
  if auth.uid() is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED');
  end if;

  update public.tasks
     set status = 'WAITING',
         driver_id = null,
         locked_at = null,
         lock_expires_at = null,
         updated_at = now()
   where id = p_task_id
     and status = 'LOCKED'
     and driver_id = auth.uid()
  returning * into v_task;

  if v_task.id is null then
    return jsonb_build_object('success', false, 'code', 'NOT_LOCK_OWNER', 'message', 'Tugas tidak sedang Anda kunci.');
  end if;

  return jsonb_build_object('success', true, 'task', to_jsonb(v_task), 'message', 'Kunci tugas dilepas.');
end;
$$;

create or replace function public.complete_task(
  p_task_id text,
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_task public.tasks;
  v_bin public.smart_bins;
begin
  if v_uid is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED');
  end if;

  select * into v_task from public.tasks where id = p_task_id for update;
  if v_task.id is null then
    return jsonb_build_object('success', false, 'code', 'TASK_NOT_FOUND');
  end if;

  if v_task.driver_id is distinct from v_uid and not public.is_admin() then
    return jsonb_build_object('success', false, 'code', 'NOT_TASK_OWNER', 'message', 'Tugas bukan milik Anda.');
  end if;

  if v_task.status = 'COMPLETED' then
    return jsonb_build_object('success', true, 'task', to_jsonb(v_task), 'message', 'Tugas sudah selesai.');
  end if;

  update public.tasks
     set status = 'COMPLETED',
         completed_at = now(),
         note = coalesce(p_note, note),
         lock_expires_at = null,
         updated_at = now()
   where id = p_task_id
  returning * into v_task;

  update public.smart_bins
     set fill_percentage = 0,
         current_volume_liter = 0,
         status = 'AMAN',
         raw_distance_cm = 95,
         last_emptied_at = now(),
         updated_at = now()
   where id = v_task.bin_id
  returning * into v_bin;

  return jsonb_build_object(
    'success', true,
    'task', to_jsonb(v_task),
    'bin', to_jsonb(v_bin),
    'message', 'Tong selesai dikosongkan.'
  );
end;
$$;
