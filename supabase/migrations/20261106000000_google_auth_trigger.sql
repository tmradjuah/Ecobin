-- =====================================================================
-- EcoBin UIM - Trigger Otomatis Pembuatan Profil via Google Auth
-- File: supabase/migrations/20261106000000_google_auth_trigger.sql
-- =====================================================================

-- 1. Fungsi trigger otomatis saat user login/register dengan Google
create or replace function public.handle_new_user()
returns trigger as $$
declare
  v_name text;
  v_avatar text;
  v_code text;
begin
  -- Ekstrak nama dari metadata Google atau email
  v_name := coalesce(
    new.raw_user_meta_data->>'full_name',
    new.raw_user_meta_data->>'name',
    split_part(new.email, '@', 1)
  );

  -- Ekstrak avatar foto dari Google
  v_avatar := coalesce(
    new.raw_user_meta_data->>'avatar_url',
    new.raw_user_meta_data->>'picture',
    ''
  );

  -- Generate kode petugas unik
  v_code := 'PTG-' || upper(substr(md5(random()::text), 1, 4));

  -- Insert ke public.profiles
  insert into public.profiles (
    id,
    employee_code,
    name,
    email,
    role,
    shift_status,
    shift_start,
    shift_end,
    points,
    avatar_url,
    motto,
    created_at,
    updated_at
  )
  values (
    new.id,
    v_code,
    v_name,
    new.email,
    'DRIVER',
    'AKTIF',
    '06:00',
    '14:00',
    100,
    v_avatar,
    'Menjaga kampus asri, langkah kecil bernilai ibadah.',
    now(),
    now()
  )
  on conflict (id) do update
  set
    name = coalesce(excluded.name, profiles.name),
    email = excluded.email,
    avatar_url = case when excluded.avatar_url <> '' then excluded.avatar_url else profiles.avatar_url end,
    updated_at = now();

  return new;
end;
$$ language plpgsql security definer;

-- 2. Pasang trigger pada tabel auth.users
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert or update on auth.users
  for each row execute procedure public.handle_new_user();

-- 3. Izin RLS untuk pengguna mengupdate profil dan shift-nya sendiri
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own
on public.profiles for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

