/**
 * Master Data Ekosistem EcoBin - Universitas Islam Madura (UIM)
 * 12 Smart Bins, Petugas Kebersihan, dan Status Awal Sesuai Mockup Visual
 */

const INITIAL_USERS = [
  {
    id: 'PTG-01',
    name: 'Budi Santoso',
    email: 'budi@ecobin.id',
    role: 'DRIVER',
    shift_status: 'AKTIF',
    shift_start: '06:00',
    shift_end: '14:00',
    points: 1250,
    motto: 'Menjaga kampus asri, langkah kecil bernilai ibadah.',
    avatar_url: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=150&q=80',
    assigned_tasks_count: 0
  },
  {
    id: 'PTG-02',
    name: 'Ahmad Fauzi',
    email: 'ahmad.fauzi@ecobin.id',
    role: 'DRIVER',
    shift_status: 'AKTIF',
    shift_start: '06:00',
    shift_end: '14:00',
    points: 980,
    motto: 'Kebersihan adalah sebagian dari iman.',
    avatar_url: 'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?auto=format&fit=crop&w=150&q=80',
    assigned_tasks_count: 1
  },
  {
    id: 'ADM-01',
    name: 'Koordinator Fasilitas UIM',
    email: 'admin@ecobin.id',
    role: 'ADMIN',
    shift_status: 'NONAKTIF',
    shift_start: '08:00',
    shift_end: '16:00',
    points: 0,
    motto: 'Sistem Terpadu Fasilitas Kampus Cerdas.',
    avatar_url: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=150&q=80',
    assigned_tasks_count: 0
  }
];

const INITIAL_BINS = [
  {
    id: 'TS-001',
    code_name: 'Kantin Utama – Area Barat',
    building: 'Kantin Barat',
    location_detail: 'Dekat Meja Utama',
    latitude: -7.1668200,
    longitude: 113.4859100,
    capacity_liter: 120,
    current_volume_liter: 114.00,
    fill_percentage: 95,
    category: 'Organik',
    status: 'KRITIS', // 95% Penuh -> Segera dikosongkan
    raw_distance_cm: 5,
    battery_level: 92,
    is_online: true,
    last_emptied_at: '2026-10-21T01:00:00.000Z',
    updated_at: new Date(Date.now() - 2 * 60 * 1000).toISOString() // 2 menit lalu
  },
  {
    id: 'TS-002',
    code_name: 'Gedung A – Lantai 1',
    building: 'Gedung A',
    location_detail: 'Lobby Depan',
    latitude: -7.1663400,
    longitude: 113.4864200,
    capacity_liter: 120,
    current_volume_liter: 110.40,
    fill_percentage: 92,
    category: 'Anorganik & Plastik',
    status: 'KRITIS', // 92% Penuh -> Segera dikosongkan
    raw_distance_cm: 8,
    battery_level: 88,
    is_online: true,
    last_emptied_at: '2026-10-20T23:00:00.000Z',
    updated_at: new Date(Date.now() - 5 * 60 * 1000).toISOString() // 5 menit lalu
  },
  {
    id: 'TS-003',
    code_name: 'Gedung B – Perpustakaan',
    building: 'Gedung B',
    location_detail: 'Lantai 2 Koridor Perpustakaan',
    latitude: -7.1661100,
    longitude: 113.4867500,
    capacity_liter: 120,
    current_volume_liter: 98.40,
    fill_percentage: 82,
    category: 'Kertas & Plastik',
    status: 'PERLU_DIPANTAU', // 82% Hampir Penuh -> Perlu dipantau
    raw_distance_cm: 18,
    battery_level: 95,
    is_online: true,
    last_emptied_at: '2026-10-20T19:00:00.000Z',
    updated_at: new Date(Date.now() - 8 * 60 * 1000).toISOString() // 8 menit lalu
  },
  {
    id: 'TS-004',
    code_name: 'Tong TB-04 (Rektorat)',
    building: 'Gedung Rektorat Lt. 1, UIM',
    location_detail: 'Lobby Utama Rektorat',
    latitude: -7.1665200,
    longitude: 113.4861800,
    capacity_liter: 120,
    current_volume_liter: 115.20,
    fill_percentage: 96,
    category: 'Anorganik & Plastik',
    status: 'KRITIS', // 96% Penuh -> 115 / 120 Liter
    raw_distance_cm: 4,
    battery_level: 96,
    is_online: true,
    last_emptied_at: '2026-10-21T00:30:00.000Z', // Pengosongan lalu 07:30 WIB
    updated_at: '2026-10-21T03:14:00.000Z' // Terdeteksi penuh 10:14 WIB
  },
  {
    id: 'TS-005',
    code_name: 'Fakultas Teknik & Sains',
    building: 'Gedung FST',
    location_detail: 'Hall Depan Laboratorium Komputer',
    latitude: -7.1669500,
    longitude: 113.4866500,
    capacity_liter: 120,
    current_volume_liter: 54.00,
    fill_percentage: 45,
    category: 'Anorganik & Plastik',
    status: 'AMAN',
    raw_distance_cm: 55,
    battery_level: 98,
    is_online: true,
    last_emptied_at: '2026-10-20T06:00:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-006',
    code_name: 'Fakultas Pertanian (FP)',
    building: 'Gedung FP',
    location_detail: 'Samping Green House Kampus',
    latitude: -7.1672000,
    longitude: 113.4863000,
    capacity_liter: 120,
    current_volume_liter: 36.00,
    fill_percentage: 30,
    category: 'Organik',
    status: 'AMAN',
    raw_distance_cm: 70,
    battery_level: 90,
    is_online: true,
    last_emptied_at: '2026-10-20T07:00:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-007',
    code_name: 'Masjid Kampus UIM',
    building: 'Masjid Jami UIM',
    location_detail: 'Serambi Tempat Wudhu & Taman Depan',
    latitude: -7.1662000,
    longitude: 113.4856000,
    capacity_liter: 120,
    current_volume_liter: 72.00,
    fill_percentage: 60,
    category: 'Kertas & Plastik',
    status: 'AMAN',
    raw_distance_cm: 40,
    battery_level: 94,
    is_online: true,
    last_emptied_at: '2026-10-20T13:00:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-008',
    code_name: 'Gedung Pascasarjana',
    building: 'Gedung Pasca',
    location_detail: 'Lobby Tengah Lt. 1',
    latitude: -7.1659000,
    longitude: 113.4862000,
    capacity_liter: 120,
    current_volume_liter: 30.00,
    fill_percentage: 25,
    category: 'Anorganik & Plastik',
    status: 'AMAN',
    raw_distance_cm: 75,
    battery_level: 97,
    is_online: true,
    last_emptied_at: '2026-10-19T06:00:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-009',
    code_name: 'Asrama Mahasiswa Putra',
    building: 'Asrama Putra',
    location_detail: 'Pintu Gerbang Barat Asrama',
    latitude: -7.1674000,
    longitude: 113.4858000,
    capacity_liter: 120,
    current_volume_liter: 60.00,
    fill_percentage: 50,
    category: 'Organik',
    status: 'AMAN',
    raw_distance_cm: 50,
    battery_level: 91,
    is_online: true,
    last_emptied_at: '2026-10-20T06:30:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-010',
    code_name: 'Asrama Mahasiswa Putri',
    building: 'Asrama Putri',
    location_detail: 'Pintu Gerbang Timur Asrama',
    latitude: -7.1673500,
    longitude: 113.4869000,
    capacity_liter: 120,
    current_volume_liter: 48.00,
    fill_percentage: 40,
    category: 'Organik',
    status: 'AMAN',
    raw_distance_cm: 60,
    battery_level: 93,
    is_online: true,
    last_emptied_at: '2026-10-20T06:45:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-011',
    code_name: 'Gedung Olahraga & Seni (GOR)',
    building: 'GOR UIM',
    location_detail: 'Area Pintu Masuk Lapangan Futsal',
    latitude: -7.1667000,
    longitude: 113.4872000,
    capacity_liter: 120,
    current_volume_liter: 66.00,
    fill_percentage: 55,
    category: 'Anorganik & Plastik',
    status: 'AMAN',
    raw_distance_cm: 45,
    battery_level: 89,
    is_online: true,
    last_emptied_at: '2026-10-20T11:00:00.000Z',
    updated_at: new Date().toISOString()
  },
  {
    id: 'TS-012',
    code_name: 'Gerbang Utama & Pos Keamanan',
    building: 'Pos Satpam Utama',
    location_detail: 'Pintu Masuk Utama Kampus UIM',
    latitude: -7.1657000,
    longitude: 113.4855000,
    capacity_liter: 120,
    current_volume_liter: 42.00,
    fill_percentage: 35,
    category: 'Campuran',
    status: 'AMAN',
    raw_distance_cm: 65,
    battery_level: 99,
    is_online: true,
    last_emptied_at: '2026-10-19T10:00:00.000Z',
    updated_at: new Date().toISOString()
  }
];

const INITIAL_TASKS = [
  {
    id: 'TSK-20261021-001',
    bin_id: 'TS-001',
    driver_id: null,
    driver_name: null,
    status: 'WAITING',
    priority: 'URGENT',
    note: 'Kantin Barat terisi 95%, sisa makanan jam makan siang perlu segera diangkut.',
    locked_at: null,
    lock_expires_at: null,
    created_at: new Date(Date.now() - 12 * 60 * 1000).toISOString()
  },
  {
    id: 'TSK-20261021-002',
    bin_id: 'TS-002',
    driver_id: 'PTG-02',
    driver_name: 'Ahmad Fauzi',
    status: 'LOCKED',
    priority: 'URGENT',
    note: 'Tugas sedang ditangani oleh Petugas Ahmad Fauzi (PTG-02). Terkunci sejak 10:15 WIB (5 menit lalu). Tidak dapat diambil oleh petugas lain.',
    locked_at: new Date(Date.now() - 5 * 60 * 1000).toISOString(),
    lock_expires_at: new Date(Date.now() + 25 * 60 * 1000).toISOString(),
    created_at: new Date(Date.now() - 18 * 60 * 1000).toISOString()
  },
  {
    id: 'TSK-20261021-003',
    bin_id: 'TS-003',
    driver_id: null,
    driver_name: null,
    status: 'WAITING',
    priority: 'WARNING',
    note: 'Gedung Perpustakaan mencapai 82% hampir penuh, masukkan ke antrean pantau.',
    locked_at: null,
    lock_expires_at: null,
    created_at: new Date(Date.now() - 35 * 60 * 1000).toISOString()
  },
  {
    id: 'TSK-20261021-004',
    bin_id: 'TS-004',
    driver_id: null,
    driver_name: null,
    status: 'WAITING',
    priority: 'URGENT',
    note: 'Tong TB-04 Gedung Rektorat 96% penuh (115/120L). Butuh penanganan segera.',
    locked_at: null,
    lock_expires_at: null,
    created_at: new Date(Date.now() - 15 * 60 * 1000).toISOString()
  }
];

const INITIAL_FLEET = [
  {
    driver_id: 'PTG-01',
    driver_name: 'Budi Santoso',
    latitude: -7.1666000,
    longitude: 113.4862000,
    heading: 45.0,
    speed_kmh: 4.5,
    battery_level: 87,
    shift_status: 'AKTIF',
    current_task_id: null,
    updated_at: new Date().toISOString()
  },
  {
    driver_id: 'PTG-02',
    driver_name: 'Ahmad Fauzi',
    latitude: -7.1663500,
    longitude: 113.4864000,
    heading: 180.0,
    speed_kmh: 3.2,
    battery_level: 92,
    shift_status: 'AKTIF',
    current_task_id: 'TSK-20261021-002',
    updated_at: new Date().toISOString()
  }
];

module.exports = {
  INITIAL_USERS,
  INITIAL_BINS,
  INITIAL_TASKS,
  INITIAL_FLEET
};
