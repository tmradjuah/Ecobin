-- =====================================================================
-- EcoBin UIM - Supabase Schema
-- Jalankan lewat Supabase CLI: supabase db push
-- =====================================================================

create extension if not exists pgcrypto;

do $$ begin
  create type public.user_role as enum ('ADMIN', 'DRIVER', 'CITIZEN');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.shift_status as enum ('AKTIF', 'NONAKTIF');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.bin_status as enum ('AMAN', 'PERLU_DIPANTAU', 'KRITIS');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.task_status as enum ('WAITING', 'LOCKED', 'COMPLETED');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.task_priority as enum ('NORMAL', 'WARNING', 'URGENT');
exception when duplicate_object then null; end $$;

-- Profil publik yang terhubung ke auth.users
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  employee_code text unique,
  name text not null,
  email text unique not null,
  role public.user_role not null default 'DRIVER',
  shift_status public.shift_status not null default 'NONAKTIF',
  shift_start time not null default '06:00',
  shift_end time not null default '14:00',
  points integer not null default 0,
  avatar_url text,
  motto text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.smart_bins (
  id text primary key,
  code_name text not null,
  building text not null,
  location_detail text not null,
  latitude numeric(10, 7) not null,
  longitude numeric(10, 7) not null,
  capacity_liter integer not null default 120,
  current_volume_liter numeric(6, 2) not null default 0,
  fill_percentage integer not null default 0 check (fill_percentage between 0 and 100),
  category text not null default 'Anorganik & Plastik',
  status public.bin_status not null default 'AMAN',
  raw_distance_cm integer default 100,
  battery_level integer not null default 95,
  is_online boolean not null default true,
  last_emptied_at timestamptz,
  last_telemetry_at timestamptz default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id text primary key,
  bin_id text not null,
  driver_id uuid,
  status public.task_status not null default 'WAITING',
  priority public.task_priority not null default 'NORMAL',
  note text,
  locked_at timestamptz,
  lock_expires_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint tasks_bin_id_fkey foreign key (bin_id)
    references public.smart_bins(id) on delete cascade,
  constraint tasks_driver_id_fkey foreign key (driver_id)
    references public.profiles(id) on delete set null
);

-- Satu tong hanya boleh punya satu tugas aktif.
create unique index if not exists uniq_active_task_per_bin
  on public.tasks(bin_id)
  where status in ('WAITING', 'LOCKED');

create table if not exists public.telemetry_logs (
  id bigserial primary key,
  bin_id text not null references public.smart_bins(id) on delete cascade,
  raw_distance_cm integer not null,
  fill_percentage integer not null,
  battery_level integer,
  created_at timestamptz not null default now()
);

create table if not exists public.fleet_locations (
  id bigserial primary key,
  driver_id uuid not null,
  latitude numeric(10, 7) not null,
  longitude numeric(10, 7) not null,
  heading numeric(5, 2) default 0,
  speed_kmh numeric(5, 2) default 0,
  battery_level integer default 100,
  is_charging boolean default false,
  created_at timestamptz not null default now(),
  constraint fleet_locations_driver_id_fkey foreign key (driver_id)
    references public.profiles(id) on delete cascade
);

create table if not exists public.sync_audit_logs (
  id bigserial primary key,
  device_id text not null,
  driver_id uuid not null references public.profiles(id) on delete cascade,
  client_item_id text not null,
  action_type text not null,
  payload jsonb not null default '{}'::jsonb,
  device_timestamp timestamptz not null,
  server_timestamp timestamptz not null default now(),
  status text not null default 'SUCCESS',
  unique (driver_id, client_item_id)
);

create index if not exists idx_smart_bins_status on public.smart_bins(status);
create index if not exists idx_smart_bins_fill on public.smart_bins(fill_percentage);
create index if not exists idx_tasks_bin on public.tasks(bin_id);
create index if not exists idx_tasks_driver on public.tasks(driver_id);
create index if not exists idx_tasks_status on public.tasks(status);
create index if not exists idx_telemetry_bin_time on public.telemetry_logs(bin_id, created_at desc);
create index if not exists idx_fleet_driver_time on public.fleet_locations(driver_id, created_at desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
before update on public.profiles
for each row execute procedure public.set_updated_at();

drop trigger if exists trg_smart_bins_updated_at on public.smart_bins;
create trigger trg_smart_bins_updated_at
before update on public.smart_bins
for each row execute procedure public.set_updated_at();

drop trigger if exists trg_tasks_updated_at on public.tasks;
create trigger trg_tasks_updated_at
before update on public.tasks
for each row execute procedure public.set_updated_at();
