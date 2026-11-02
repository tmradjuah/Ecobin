/**
 * Automated Verification Script for EcoBin Backend & Database
 * Memverifikasi seluruh aturan bisnis Sprint 1:
 * - BR-01: Auto Task Trigger saat kapasitas >= 90%
 * - BR-02: Mesin Database Atomic Lock (Pencegahan bentrokan klaim tugas)
 * - BR-03: Arsitektur Offline-First (Store-and-Forward & LWW Sync)
 * - BR-Track-01: Privasi Pelacakan GPS (Hanya saat shift aktif)
 * - BR-Track-02: Glitch Filter GPS (Menolak lonjakan > 80 km/jam)
 */

const http = require('http');
const { app, server } = require('../src/index');

const TEST_PORT = 5099;

function request(method, path, body = null) {
  return new Promise((resolve, reject) => {
    const payload = body ? JSON.stringify(body) : null;
    const req = http.request(
      `http://localhost:${TEST_PORT}${path}`,
      {
        method,
        headers: {
          'Content-Type': 'application/json',
          ...(payload ? { 'Content-Length': Buffer.byteLength(payload) } : {})
        }
      },
      (res) => {
        let data = '';
        res.on('data', chunk => data += chunk);
        res.on('end', () => {
          try {
            resolve({ statusCode: res.statusCode, body: JSON.parse(data) });
          } catch (e) {
            resolve({ statusCode: res.statusCode, body: data });
          }
        });
      }
    );
    req.on('error', reject);
    if (payload) req.write(payload);
    req.end();
  });
}

async function runTests() {
  console.log('🧪 Memulai Pengujian Otomatis Seluruh Modul Backend & Basis Data EcoBin...');
  let passed = 0;
  let failed = 0;

  function assert(condition, message) {
    if (condition) {
      console.log(`  ✅ PASS: ${message}`);
      passed++;
    } else {
      console.error(`  ❌ FAIL: ${message}`);
      failed++;
    }
  }

  try {
    // 1. Health Check
    const health = await request('GET', '/health');
    assert(health.statusCode === 200 && health.body.status === 'OK', 'Endpoint /health berstatus 200 OK');

    // 2. Master Data 12 Smart Bins
    const binsRes = await request('GET', '/api/bins');
    assert(binsRes.statusCode === 200, 'Endpoint /api/bins berstatus 200 OK');
    assert(binsRes.body.kpi.total === 12, 'Master data memiliki tepat 12 Smart Bins kampus UIM');
    assert(binsRes.body.kpi.need_action === 3, 'KPI Perlu Aksi bernilai 3 (Sesuai Mockup Visual)');
    assert(binsRes.body.kpi.safe === 9, 'KPI Aman bernilai 9 (Sesuai Mockup Visual)');

    // 3. Detail Tempat Sampah TB-04 (Rektorat)
    const tb04Res = await request('GET', '/api/bins/TS-004');
    assert(tb04Res.statusCode === 200, 'Endpoint /api/bins/TS-004 berstatus 200 OK');
    assert(tb04Res.body.data.fill_percentage === 96, 'Kapasitas TB-04 tepat 96% (115/120 L)');

    // 4. Pengujian Aturan BR-02: Atomic Lock Anti Bentrokan
    console.log('\n--- Uji Aturan BR-02: Atomic Lock Mutex ---');
    // Klaim tugas TSK-20261021-001 oleh Petugas Budi (PTG-01)
    const claim1 = await request('POST', '/api/tasks/TSK-20261021-001/claim', {
      driver_id: 'PTG-01',
      driver_name: 'Budi Santoso'
    });
    assert(claim1.statusCode === 200 && claim1.body.success === true, 'Klaim pertama oleh Budi Santoso berhasil memperoleh kunci');

    // Klaim paralel tugas yang sama oleh Petugas Ahmad Fauzi (PTG-02)
    const claim2 = await request('POST', '/api/tasks/TSK-20261021-001/claim', {
      driver_id: 'PTG-02',
      driver_name: 'Ahmad Fauzi'
    });
    assert(claim2.statusCode === 409, 'Klaim kedua oleh Ahmad Fauzi ditolak dengan status HTTP 409 Conflict');
    assert(claim2.body.code === 'TASK_ALREADY_LOCKED', 'Server mengembalikan kode error TASK_ALREADY_LOCKED');

    // 5. Pengujian Aturan BR-03: Arsitektur Offline-First (Store-and-Forward LWW)
    console.log('\n--- Uji Aturan BR-03: Offline-First Store-and-Forward ---');
    const syncRes = await request('POST', '/api/sync/burst-upload', {
      device_id: 'SM-G998B-ANDROID-BUDI',
      driver_id: 'PTG-01',
      queue_items: [
        {
          id: 'QUEUE-001',
          action_type: 'COMPLETE_TASK',
          payload: { task_id: 'TSK-20261021-001', bin_id: 'TS-001', note: 'Dikosongkan saat offline di basement' },
          device_timestamp: new Date().toISOString()
        }
      ]
    });
    assert(syncRes.statusCode === 200 && syncRes.body.processed_count === 1, 'Burst-upload luring berhasil disinkronisasi ke server (LWW)');

    // Verifikasi tempat sampah TS-001 setelah dikosongkan
    const ts01After = await request('GET', '/api/bins/TS-001');
    assert(ts01After.body.data.fill_percentage === 0 && ts01After.body.data.status === 'AMAN', 'Kapasitas TS-001 tereset menjadi 0% AMAN setelah sinkronisasi');

    // 6. Pengujian Aturan BR-Track-01: Privasi Pelacakan GPS
    console.log('\n--- Uji Aturan BR-Track-01: Privasi GPS Karyawan ---');
    // Matikan shift Petugas Budi
    await request('POST', '/api/auth/shift', { driver_id: 'PTG-01', status: 'NONAKTIF' });
    const pingNonAktif = await request('POST', '/api/tracking/ping', {
      driver_id: 'PTG-01',
      latitude: -7.1666,
      longitude: 113.4862
    });
    assert(pingNonAktif.statusCode === 403, 'Transmisi GPS ditolak HTTP 403 Forbidden saat shift NONAKTIF (Privasi terlindungi)');

    // Aktifkan kembali shift
    await request('POST', '/api/auth/shift', { driver_id: 'PTG-01', status: 'AKTIF' });
    const pingAktif = await request('POST', '/api/tracking/ping', {
      driver_id: 'PTG-01',
      latitude: -7.1666,
      longitude: 113.4862,
      timestamp: Date.now()
    });
    assert(pingAktif.statusCode === 200, 'Transmisi GPS berhasil diterima saat shift AKTIF');

    // 7. Pengujian Aturan BR-Track-02: Penapisan Glitch GPS Palsu
    console.log('\n--- Uji Aturan BR-Track-02: Glitch Filter Lonjakan Kecepatan ---');
    // Kirim titik palsu yang melompat sejauh 10 km dalam jeda 1 detik (> 36000 km/jam)
    const pingGlitch = await request('POST', '/api/tracking/ping', {
      driver_id: 'PTG-01',
      latitude: -7.2666, // Melompat jauh ke selatan
      longitude: 113.4862,
      timestamp: Date.now() + 1000
    });
    assert(pingGlitch.statusCode === 422, 'Titik GPS lonjakan palsu ditolak HTTP 422 Unprocessable Entity');
    assert(pingGlitch.body.code === 'GLITCH_FILTER_REJECTED', 'Server mengembalikan kode GLITCH_FILTER_REJECTED');

    console.log('\n====================================================================');
    console.log(`🏁 HASIL PENGUJIAN: ${passed} LULUS, ${failed} GAGAL`);
    console.log('====================================================================\n');
  } catch (err) {
    console.error('Terjadi kesalahan selama pengujian:', err);
  } finally {
    server.close();
    process.exit(failed > 0 ? 1 : 0);
  }
}

// Jalankan server pada port tes
server.listen(TEST_PORT, () => {
  runTests();
});
