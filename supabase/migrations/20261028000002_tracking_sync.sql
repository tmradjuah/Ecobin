-- =====================================================================
-- EcoBin UIM - Tracking GPS, Telemetri BR-01, dan Offline Sync BR-03
-- =====================================================================

create or replace function public.haversine_km(
  lat1 numeric,
  lon1 numeric,
  lat2 numeric,
  lon2 numeric
)
returns numeric
language sql
immutable
as $$
  select 6371 * 2 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) *
    power(sin(radians(lon2 - lon1) / 2), 2)
  ));
$$;

-- BR-Track-01 & BR-Track-02
create or replace function public.ping_location(
  p_latitude numeric,
  p_longitude numeric,
  p_heading numeric default 0,
  p_speed_kmh numeric default 0,
  p_battery_level integer default 100
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles;
  v_last public.fleet_locations;
  v_distance_km numeric;
  v_seconds numeric;
  v_speed numeric;
begin
  if v_uid is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED');
  end if;

  select * into v_profile from public.profiles where id = v_uid;
  if v_profile.id is null then
    return jsonb_build_object('success', false, 'code', 'PROFILE_NOT_FOUND');
  end if;

  if v_profile.shift_status <> 'AKTIF' then
    return jsonb_build_object(
      'success', false,
      'code', 'PRIVACY_PROTECTION_ACTIVE',
      'message', 'GPS hanya boleh dikirim saat shift AKTIF.'
    );
  end if;

  select * into v_last
    from public.fleet_locations
   where driver_id = v_uid
   order by created_at desc
   limit 1;

  if v_last.id is not null then
    v_distance_km := public.haversine_km(
      v_last.latitude, v_last.longitude, p_latitude, p_longitude
    );
    v_seconds := extract(epoch from (now() - v_last.created_at));

    if v_seconds > 0 then
      v_speed := v_distance_km / (v_seconds / 3600.0);
      if v_speed > 80 then
        return jsonb_build_object(
          'success', false,
          'code', 'GLITCH_FILTER_REJECTED',
          'speed_kmh', round(v_speed, 1),
          'message', 'Lonjakan GPS melebihi 80 km/jam. Koordinat ditolak.'
        );
      end if;
    end if;
  end if;

  insert into public.fleet_locations (
    driver_id, latitude, longitude, heading, speed_kmh, battery_level
  ) values (
    v_uid, p_latitude, p_longitude,
    coalesce(p_heading, 0),
    coalesce(v_speed, p_speed_kmh, 0),
    coalesce(p_battery_level, 100)
  )
  returning * into v_last;

  return jsonb_build_object('success', true, 'data', to_jsonb(v_last));
end;
$$;

-- BR-01: hitung fill dari jarak, update tong, buat task otomatis.
create or replace function public.process_telemetry()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_fill integer;
  v_status public.bin_status;
  v_bin public.smart_bins;
begin
  v_fill := round(((100 - least(greatest(new.raw_distance_cm, 0), 100)) / 100.0) * 100)::integer;
  new.fill_percentage := v_fill;

  if v_fill >= 90 then
    v_status := 'KRITIS';
  elsif v_fill >= 80 then
    v_status := 'PERLU_DIPANTAU';
  else
    v_status := 'AMAN';
  end if;

  update public.smart_bins
     set raw_distance_cm = new.raw_distance_cm,
         fill_percentage = v_fill,
         current_volume_liter = round((v_fill / 100.0) * capacity_liter, 2),
         status = v_status,
         last_telemetry_at = now(),
         battery_level = coalesce(new.battery_level, battery_level),
         updated_at = now()
   where id = new.bin_id
  returning * into v_bin;

  if v_fill >= 90 and not exists (
    select 1 from public.tasks
    where bin_id = new.bin_id and status in ('WAITING', 'LOCKED')
  ) then
    insert into public.tasks (id, bin_id, status, priority, note)
    values (
      'TSK-' || to_char(now(), 'YYYYMMDD-HH24MISS') || '-' || substr(md5(random()::text), 1, 4),
      new.bin_id,
      'WAITING',
      'URGENT',
      '[Otomatis BR-01] Kapasitas ' || v_fill || '% melewati ambang 90%.'
    )
    on conflict do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_process_telemetry on public.telemetry_logs;
create trigger trg_process_telemetry
before insert on public.telemetry_logs
for each row execute procedure public.process_telemetry();

-- BR-03: burst upload dari SQLite lokal Flutter.
create or replace function public.sync_burst(
  p_device_id text,
  p_items jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_item jsonb;
  v_action text;
  v_payload jsonb;
  v_client_id text;
  v_device_ts timestamptz;
  v_task public.tasks;
  v_last public.fleet_locations;
  v_distance_km numeric;
  v_seconds numeric;
  v_speed numeric;
  v_result jsonb;
  v_results jsonb := '[]'::jsonb;
  v_status text;
begin
  if v_uid is null then
    return jsonb_build_object('success', false, 'code', 'AUTH_REQUIRED');
  end if;

  if p_device_id is null or length(trim(p_device_id)) = 0 then
    return jsonb_build_object('success', false, 'code', 'DEVICE_ID_REQUIRED');
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' then
    return jsonb_build_object('success', false, 'code', 'INVALID_PAYLOAD');
  end if;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_action := v_item->>'action_type';
    v_payload := v_item->'payload';
    v_client_id := coalesce(v_item->>'id', gen_random_uuid()::text);
    v_device_ts := coalesce((v_item->>'device_timestamp')::timestamptz, now());
    v_status := 'SKIPPED';
    v_result := jsonb_build_object('item_id', v_client_id);

    if v_action is null then
      v_results := v_results || jsonb_build_object(
        'item_id', v_client_id, 'status', 'INVALID_ITEM',
        'message', 'action_type wajib diisi.'
      );
      continue;
    end if;

    if v_payload is null or jsonb_typeof(v_payload) <> 'object' then
      v_payload := '{}'::jsonb;
    end if;

    if exists (
      select 1 from public.sync_audit_logs
      where driver_id = v_uid and client_item_id = v_client_id
    ) then
      v_results := v_results || v_result || jsonb_build_object(
        'status', 'DUPLICATE', 'message', 'Item sudah pernah diproses.'
      );
      continue;
    end if;

    if v_action = 'COMPLETE_TASK' then
      select * into v_task
        from public.tasks
       where id = (v_payload->>'task_id')
       for update;

      if v_task.id is null then
        v_result := v_result || jsonb_build_object('status', 'SKIPPED', 'message', 'Task tidak ditemukan.');
      elsif v_task.driver_id is distinct from v_uid then
        v_result := v_result || jsonb_build_object('status', 'CONFLICT', 'message', 'Task bukan milik petugas ini.');
      elsif v_task.status = 'COMPLETED'
            and v_task.completed_at is not null
            and v_task.completed_at >= v_device_ts then
        v_result := v_result || jsonb_build_object('status', 'IGNORED_STALE', 'message', 'Server memiliki data lebih baru (LWW).');
      else
        update public.tasks
           set status = 'COMPLETED',
               completed_at = v_device_ts,
               note = coalesce(v_payload->>'note', note),
               lock_expires_at = null,
               updated_at = now()
         where id = v_task.id
        returning * into v_task;

        update public.smart_bins
           set fill_percentage = 0,
               current_volume_liter = 0,
               status = 'AMAN',
               raw_distance_cm = 95,
               last_emptied_at = v_device_ts,
               updated_at = now()
         where id = v_task.bin_id;

        v_result := v_result || jsonb_build_object('status', 'PROCESSED', 'message', 'Tugas selesai (LWW).');
      end if;
      v_status := v_result->>'status';

    elsif v_action = 'CLAIM_TASK' then
      v_result := public.claim_task(v_payload->>'task_id') || v_result;
      if coalesce((v_result->>'success')::boolean, false) then
        v_result := v_result || jsonb_build_object('status', 'PROCESSED');
      else
        v_result := v_result || jsonb_build_object('status', 'CONFLICT');
      end if;
      v_status := v_result->>'status';

    elsif v_action = 'BREADCRUMB_GPS' then
      if (v_payload->>'latitude') is null or (v_payload->>'longitude') is null then
        v_result := v_result || jsonb_build_object('status', 'INVALID_ITEM', 'message', 'latitude/longitude wajib diisi.');
        v_status := 'INVALID_ITEM';
      else
        select * into v_last
          from public.fleet_locations
         where driver_id = v_uid
         order by created_at desc
         limit 1;

        if v_last.id is null then
          v_distance_km := 0;
          v_seconds := 0;
          v_speed := 0;
        else
          v_distance_km := public.haversine_km(
            v_last.latitude, v_last.longitude,
            (v_payload->>'latitude')::numeric,
            (v_payload->>'longitude')::numeric
          );
          v_seconds := extract(epoch from (v_device_ts - v_last.created_at));
          v_speed := case
            when v_seconds > 0 then v_distance_km / (v_seconds / 3600.0)
            else 0
          end;
        end if;

        if v_seconds > 0 and v_speed > 80 then
          v_result := v_result || jsonb_build_object(
            'status', 'IGNORED_GLITCH',
            'speed_kmh', round(v_speed, 1),
            'message', 'Lonjakan GPS melebihi 80 km/jam.'
          );
        else
          insert into public.fleet_locations (
            driver_id, latitude, longitude, heading, speed_kmh, battery_level, created_at
          ) values (
            v_uid,
            (v_payload->>'latitude')::numeric,
            (v_payload->>'longitude')::numeric,
            coalesce((v_payload->>'heading')::numeric, 0),
            coalesce(v_speed, (v_payload->>'speed_kmh')::numeric, 0),
            coalesce((v_payload->>'battery_level')::integer, 100),
            v_device_ts
          );
          v_result := v_result || jsonb_build_object('status', 'PROCESSED', 'message', 'Breadcrumb GPS tersimpan.');
        end if;
        v_status := v_result->>'status';
      end if;

    else
      v_result := v_result || jsonb_build_object('status', 'UNKNOWN_ACTION', 'message', 'Aksi tidak didukung.');
      v_status := 'UNKNOWN_ACTION';
    end if;

    insert into public.sync_audit_logs (
      device_id, driver_id, client_item_id, action_type, payload, device_timestamp, status
    ) values (
      p_device_id, v_uid, v_client_id, v_action, v_payload, v_device_ts, v_status
    )
    on conflict (driver_id, client_item_id) do nothing;

    v_results := v_results || v_result;
  end loop;

  return jsonb_build_object(
    'success', true,
    'total_items', jsonb_array_length(p_items),
    'results', v_results
  );
end;
$$;
