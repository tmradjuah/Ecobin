-- ====================================================================
-- SEEDING MASTER DATA ECOBIN: 12 TEMPAT SAMPAH CERDAS KAMPUS UIM
-- Universitas Islam Madura (UIM) - Kampus Asri & Cerdas
-- ====================================================================

-- 1. SEED DATA: USERS (Petugas Kebersihan & Administrator)
INSERT INTO users (id, name, email, password_hash, role, shift_status, shift_start, shift_end, points, avatar_url)
VALUES 
    (
        'PTG-01',
        'Budi Santoso',
        'budi@ecobin.id',
        '$2b$10$abcdefghijklmnopqrstuvwxyz1234567890HashBudi', -- default dev password: password123
        'DRIVER',
        'AKTIF',
        '06:00:00',
        '14:00:00',
        1250,
        'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=150&q=80'
    ),
    (
        'PTG-02',
        'Ahmad Fauzi',
        'ahmad.fauzi@ecobin.id',
        '$2b$10$abcdefghijklmnopqrstuvwxyz1234567890HashAhmad',
        'DRIVER',
        'AKTIF',
        '06:00:00',
        '14:00:00',
        980,
        'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?auto=format&fit=crop&w=150&q=80'
    ),
    (
        'ADM-01',
        'Koordinator Fasilitas UIM',
        'admin@ecobin.id',
        '$2b$10$abcdefghijklmnopqrstuvwxyz1234567890HashAdmin',
        'ADMIN',
        'NONAKTIF',
        '08:00:00',
        '16:00:00',
        0,
        'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=150&q=80'
    )
ON CONFLICT (id) DO UPDATE 
SET name = EXCLUDED.name, email = EXCLUDED.email, shift_status = EXCLUDED.shift_status;

-- 2. SEED DATA: 12 SMART BINS KAMPUS UIM
-- Koordinat berpusat di area Kampus Universitas Islam Madura, Pamekasan (-7.166x, 113.486x)
INSERT INTO smart_bins (
    id, code_name, building, location_detail, latitude, longitude, 
    capacity_liter, current_volume_liter, fill_percentage, category, 
    status, raw_distance_cm, battery_level, is_online, last_emptied_at
)
VALUES 
    (
        'TS-001',
        'Kantin Utama – Area Barat',
        'Kantin Barat',
        'Dekat Meja Utama',
        -7.1668200,
        113.4859100,
        120,
        114.00,
        95,
        'Organik',
        'KRITIS',
        5,
        92,
        true,
        CURRENT_TIMESTAMP - INTERVAL '6 hour'
    ),
    (
        'TS-002',
        'Gedung A – Lantai 1',
        'Gedung A',
        'Lobby Depan',
        -7.1663400,
        113.4864200,
        120,
        110.40,
        92,
        'Anorganik & Plastik',
        'KRITIS',
        8,
        88,
        true,
        CURRENT_TIMESTAMP - INTERVAL '8 hour'
    ),
    (
        'TS-003',
        'Gedung B – Perpustakaan',
        'Gedung B',
        'Lantai 2 Koridor Perpustakaan',
        -7.1661100,
        113.4867500,
        120,
        98.40,
        82,
        'Kertas & Plastik',
        'PERLU_DIPANTAU',
        18,
        95,
        true,
        CURRENT_TIMESTAMP - INTERVAL '12 hour'
    ),
    (
        'TS-004',
        'Tong TB-04 (Rektorat)',
        'Gedung Rektorat Lt. 1, UIM',
        'Lobby Utama Rektorat',
        -7.1665200,
        113.4861800,
        120,
        115.20,
        96,
        'Anorganik & Plastik',
        'KRITIS',
        4,
        96,
        true,
        CURRENT_TIMESTAMP - INTERVAL '14 hour'
    ),
    (
        'TS-005',
        'Fakultas Teknik & Sains',
        'Gedung FST',
        'Hall Depan Laboratorium Komputer',
        -7.1669500,
        113.4866500,
        120,
        54.00,
        45,
        'Anorganik & Plastik',
        'AMAN',
        55,
        98,
        true,
        CURRENT_TIMESTAMP - INTERVAL '1 day'
    ),
    (
        'TS-006',
        'Fakultas Pertanian (FP)',
        'Gedung FP',
        'Samping Green House Kampus',
        -7.1672000,
        113.4863000,
        120,
        36.00,
        30,
        'Organik',
        'AMAN',
        70,
        90,
        true,
        CURRENT_TIMESTAMP - INTERVAL '1 day'
    ),
    (
        'TS-007',
        'Masjid Kampus UIM',
        'Masjid Jami UIM',
        'Serambi Tempat Wudhu & Taman Depan',
        -7.1662000,
        113.4856000,
        120,
        72.00,
        60,
        'Kertas & Plastik',
        'AMAN',
        40,
        94,
        true,
        CURRENT_TIMESTAMP - INTERVAL '18 hour'
    ),
    (
        'TS-008',
        'Gedung Pascasarjana',
        'Gedung Pasca',
        'Lobby Tengah Lt. 1',
        -7.1659000,
        113.4862000,
        120,
        30.00,
        25,
        'Anorganik & Plastik',
        'AMAN',
        75,
        97,
        true,
        CURRENT_TIMESTAMP - INTERVAL '2 day'
    ),
    (
        'TS-009',
        'Asrama Mahasiswa Putra',
        'Asrama Putra',
        'Pintu Gerbang Barat Asrama',
        -7.1674000,
        113.4858000,
        120,
        60.00,
        50,
        'Organik',
        'AMAN',
        50,
        91,
        true,
        CURRENT_TIMESTAMP - INTERVAL '1 day'
    ),
    (
        'TS-010',
        'Asrama Mahasiswa Putri',
        'Asrama Putri',
        'Pintu Gerbang Timur Asrama',
        -7.1673500,
        113.4869000,
        120,
        48.00,
        40,
        'Organik',
        'AMAN',
        60,
        93,
        true,
        CURRENT_TIMESTAMP - INTERVAL '1 day'
    ),
    (
        'TS-011',
        'Gedung Olahraga & Seni (GOR)',
        'GOR UIM',
        'Area Pintu Masuk Lapangan Futsal',
        -7.1667000,
        113.4872000,
        120,
        66.00,
        55,
        'Anorganik & Plastik',
        'AMAN',
        45,
        89,
        true,
        CURRENT_TIMESTAMP - INTERVAL '20 hour'
    ),
    (
        'TS-012',
        'Gerbang Utama & Pos Keamanan',
        'Pos Satpam Utama',
        'Pintu Masuk Utama Kampus UIM',
        -7.1657000,
        113.4855000,
        120,
        42.00,
        35,
        'Campuran',
        'AMAN',
        65,
        99,
        true,
        CURRENT_TIMESTAMP - INTERVAL '2 day'
    )
ON CONFLICT (id) DO UPDATE 
SET fill_percentage = EXCLUDED.fill_percentage,
    current_volume_liter = EXCLUDED.current_volume_liter,
    status = EXCLUDED.status,
    raw_distance_cm = EXCLUDED.raw_distance_cm;

-- 3. SEED DATA: INITIAL TASKS (Kondisi sesuai Mockup Visual)
INSERT INTO tasks (id, bin_id, driver_id, status, priority, note, locked_at, lock_expires_at)
VALUES 
    (
        'TSK-20261021-001',
        'TS-001',
        NULL,
        'WAITING',
        'URGENT',
        'Kantin Barat terisi 95%, sisa makanan jam makan siang perlu segera diangkut.',
        NULL,
        NULL
    ),
    (
        'TSK-20261021-002',
        'TS-002',
        'PTG-02', -- Dikunci oleh Ahmad Fauzi (Sesuai Mockup!)
        'LOCKED',
        'URGENT',
        'Sedang ditangani oleh Petugas Ahmad Fauzi (PTG-02). Terkunci sejak 10:15 WIB.',
        CURRENT_TIMESTAMP - INTERVAL '5 minute',
        CURRENT_TIMESTAMP + INTERVAL '25 minute'
    ),
    (
        'TSK-20261021-003',
        'TS-003',
        NULL,
        'WAITING',
        'WARNING',
        'Gedung Perpustakaan mencapai 82% hampir penuh, masukkan ke antrean pantau.',
        NULL,
        NULL
    ),
    (
        'TSK-20261021-004',
        'TS-004',
        NULL,
        'WAITING',
        'URGENT',
        'Tong TB-04 Gedung Rektorat 96% penuh (115/120L). Butuh penanganan segera.',
        NULL,
        NULL
    )
ON CONFLICT (id) DO NOTHING;

-- 4. SEED DATA: INITIAL FLEET LOCATIONS (Posisi Petugas Budi & Ahmad di Kampus)
INSERT INTO fleet_locations (driver_id, latitude, longitude, heading, speed_kmh, battery_level, is_charging)
VALUES 
    ('PTG-01', -7.1666000, 113.4862000, 45.0, 4.5, 87, false), -- Budi Santoso di dekat Rektorat
    ('PTG-02', -7.1663500, 113.4864000, 180.0, 3.2, 92, false); -- Ahmad Fauzi sedang menuju Gedung A
