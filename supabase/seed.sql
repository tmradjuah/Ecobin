-- =====================================================================
-- EcoBin UIM - Seed 12 Smart Bins + 4 Tugas Awal
-- Jalankan setelah migration dan setelah akun Auth dibuat.
-- =====================================================================

insert into public.smart_bins (
  id, code_name, building, location_detail, latitude, longitude,
  capacity_liter, current_volume_liter, fill_percentage, category,
  status, raw_distance_cm, battery_level, is_online, last_emptied_at
) values
  ('TS-001', 'Kantin Utama - Area Barat', 'Kantin Barat', 'Dekat Meja Utama',
   -7.1668200, 113.4859100, 120, 114.00, 95, 'Organik', 'KRITIS', 5, 92, true, now() - interval '6 hours'),
  ('TS-002', 'Gedung A - Lantai 1', 'Gedung A', 'Lobby Depan',
   -7.1663400, 113.4864200, 120, 110.40, 92, 'Anorganik & Plastik', 'KRITIS', 8, 88, true, now() - interval '8 hours'),
  ('TS-003', 'Gedung B - Perpustakaan', 'Gedung B', 'Lantai 2 Koridor Perpustakaan',
   -7.1661100, 113.4867500, 120, 98.40, 82, 'Kertas & Plastik', 'PERLU_DIPANTAU', 18, 95, true, now() - interval '12 hours'),
  ('TS-004', 'Tong TB-04 (Rektorat)', 'Gedung Rektorat Lt. 1, UIM', 'Lobby Utama Rektorat',
   -7.1665200, 113.4861800, 120, 115.20, 96, 'Anorganik & Plastik', 'KRITIS', 4, 96, true, now() - interval '14 hours'),
  ('TS-005', 'Fakultas Teknik & Sains', 'Gedung FST', 'Hall Depan Laboratorium Komputer',
   -7.1669500, 113.4866500, 120, 54.00, 45, 'Anorganik & Plastik', 'AMAN', 55, 98, true, now() - interval '1 day'),
  ('TS-006', 'Fakultas Pertanian (FP)', 'Gedung FP', 'Samping Green House Kampus',
   -7.1672000, 113.4863000, 120, 36.00, 30, 'Organik', 'AMAN', 70, 90, true, now() - interval '1 day'),
  ('TS-007', 'Masjid Kampus UIM', 'Masjid Jami UIM', 'Serambi Tempat Wudhu & Taman Depan',
   -7.1662000, 113.4856000, 120, 72.00, 60, 'Kertas & Plastik', 'AMAN', 40, 94, true, now() - interval '18 hours'),
  ('TS-008', 'Gedung Pascasarjana', 'Gedung Pasca', 'Lobby Tengah Lt. 1',
   -7.1659000, 113.4862000, 120, 30.00, 25, 'Anorganik & Plastik', 'AMAN', 75, 97, true, now() - interval '2 days'),
  ('TS-009', 'Asrama Mahasiswa Putra', 'Asrama Putra', 'Pintu Gerbang Barat Asrama',
   -7.1674000, 113.4858000, 120, 60.00, 50, 'Organik', 'AMAN', 50, 91, true, now() - interval '1 day'),
  ('TS-010', 'Asrama Mahasiswa Putri', 'Asrama Putri', 'Pintu Gerbang Timur Asrama',
   -7.1673500, 113.4869000, 120, 48.00, 40, 'Organik', 'AMAN', 60, 93, true, now() - interval '1 day'),
  ('TS-011', 'Gedung Olahraga & Seni (GOR)', 'GOR UIM', 'Area Pintu Masuk Lapangan Futsal',
   -7.1667000, 113.4872000, 120, 66.00, 55, 'Anorganik & Plastik', 'AMAN', 45, 89, true, now() - interval '20 hours'),
  ('TS-012', 'Gerbang Utama & Pos Keamanan', 'Pos Satpam Utama', 'Pintu Masuk Utama Kampus UIM',
   -7.1657000, 113.4855000, 120, 42.00, 35, 'Campuran', 'AMAN', 65, 99, true, now() - interval '2 days')
on conflict (id) do update set
  code_name = excluded.code_name,
  building = excluded.building,
  location_detail = excluded.location_detail,
  latitude = excluded.latitude,
  longitude = excluded.longitude,
  capacity_liter = excluded.capacity_liter,
  current_volume_liter = excluded.current_volume_liter,
  fill_percentage = excluded.fill_percentage,
  category = excluded.category,
  status = excluded.status,
  raw_distance_cm = excluded.raw_distance_cm,
  battery_level = excluded.battery_level,
  is_online = excluded.is_online,
  last_emptied_at = excluded.last_emptied_at,
  updated_at = now();

insert into public.tasks (
  id, bin_id, driver_id, status, priority, note, locked_at, lock_expires_at
) values
  ('TSK-20261021-001', 'TS-001', null, 'WAITING', 'URGENT',
   'Kantin Barat terisi 95%, sisa makanan jam makan siang perlu segera diangkut.', null, null),
  ('TSK-20261021-002', 'TS-002', null, 'WAITING', 'URGENT',
   'Gedung A terisi 92%, perlu segera dikosongkan.', null, null),
  ('TSK-20261021-003', 'TS-003', null, 'WAITING', 'WARNING',
   'Gedung Perpustakaan mencapai 82% hampir penuh, masukkan ke antrean pantau.', null, null),
  ('TSK-20261021-004', 'TS-004', null, 'WAITING', 'URGENT',
   'Tong TB-04 Gedung Rektorat 96% penuh (115/120L). Butuh penanganan segera.', null, null)
on conflict (id) do nothing;

-- Setelah akun Ahmad Fauzi (employee_code PTG-02) dibuat, kunci TSK-002
-- agar demo "Sudah Diambil Ahmad Fauzi" langsung terlihat.
do $$
declare
  v_ahmad uuid;
begin
  select id into v_ahmad
    from public.profiles
   where employee_code = 'PTG-02'
   limit 1;

  if v_ahmad is not null then
    update public.tasks
       set status = 'LOCKED',
           driver_id = v_ahmad,
           locked_at = now() - interval '5 minutes',
           lock_expires_at = now() + interval '25 minutes'
     where id = 'TSK-20261021-002'
       and status = 'WAITING';
  end if;
end $$;

-- Progres poin dan motto awal (opsional, jika profil sudah ada).
update public.profiles
   set points = 1250,
       motto = 'Menjaga kampus asri, langkah kecil bernilai ibadah.'
 where employee_code = 'PTG-01' and points = 0;

update public.profiles
   set points = 980,
       motto = 'Kebersihan adalah sebagian dari iman.'
 where employee_code = 'PTG-02' and points = 0;
