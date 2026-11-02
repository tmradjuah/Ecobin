/**
 * IoT & Armadas Simulator untuk Sistem EcoBin - Universitas Islam Madura (UIM)
 * Mensimulasikan:
 * 1. Telemetri Sensor Ultrasonik HC-SR04 untuk 12 Tempat Sampah Kampus
 * 2. Pergerakan GPS Smartphone Petugas Lapangan (Budi Santoso & Ahmad Fauzi)
 * 3. Uji Konkurensi Race Condition (Simulasi Perebutan Tugas Seketika - BR-02)
 */

const http = require('http');

const API_BASE = process.env.API_BASE || 'http://localhost:5000';

function sendPostRequest(path, data) {
  return new Promise((resolve, reject) => {
    const url = new URL(path, API_BASE);
    const payload = JSON.stringify(data);

    const req = http.request(
      url,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Content-Length': Buffer.byteLength(payload)
        }
      },
      (res) => {
        let body = '';
        res.on('data', chunk => body += chunk);
        res.on('end', () => {
          try {
            resolve({ statusCode: res.statusCode, body: JSON.parse(body) });
          } catch (e) {
            resolve({ statusCode: res.statusCode, body });
          }
        });
      }
    );

    req.on('error', err => reject(err));
    req.write(payload);
    req.end();
  });
}

function sendGetRequest(path) {
  return new Promise((resolve, reject) => {
    const url = new URL(path, API_BASE);
    http.get(url, (res) => {
      let body = '';
      res.on('data', chunk => body += chunk);
      res.on('end', () => {
        try {
          resolve({ statusCode: res.statusCode, body: JSON.parse(body) });
        } catch (e) {
          resolve({ statusCode: res.statusCode, body });
        }
      });
    }).on('error', err => reject(err));
  });
}

async function runTelemetrySimulation() {
  console.log('\n====================================================================');
  console.log('📡 MEMULAI SIMULATOR TELEMETRI IOT 12 TEMPAT SAMPAH KAMPUS UIM');
  console.log('====================================================================');

  const bins = [
    { id: 'TS-001', name: 'Kantin Utama', distance: 5 },  // 95% Penuh (Kritis)
    { id: 'TS-002', name: 'Gedung A', distance: 8 },      // 92% Penuh (Kritis)
    { id: 'TS-003', name: 'Perpustakaan', distance: 18 }, // 82% Penuh (Perlu Pantau)
    { id: 'TS-004', name: 'Rektorat TB-04', distance: 4 },// 96% Penuh (Kritis)
    { id: 'TS-005', name: 'Fakultas Teknik', distance: 55 },
    { id: 'TS-006', name: 'Fakultas Pertanian', distance: 70 },
    { id: 'TS-007', name: 'Masjid Jami UIM', distance: 40 },
    { id: 'TS-008', name: 'Gedung Pasca', distance: 75 },
    { id: 'TS-009', name: 'Asrama Putra', distance: 50 },
    { id: 'TS-010', name: 'Asrama Putri', distance: 60 },
    { id: 'TS-011', name: 'GOR & Lapangan', distance: 45 },
    { id: 'TS-012', name: 'Pos Satpam Utama', distance: 65 }
  ];

  for (const bin of bins) {
    try {
      // Fluktuasi sedikit ±1 cm
      const simulatedDistance = Math.max(2, bin.distance + Math.floor(Math.random() * 3) - 1);
      const res = await sendPostRequest(`/api/bins/${bin.i d}/telemetry`, {
    raw_distance_cm: simulatedDistance,
      battery_level: Math.floor(88 + Math.random() * 10)
  });
  console.log(`[IoT Sensor] ${bin.id} (${bin.name}): Jarak ${simulatedDistance} cm -> ${res.body.data?.fill_percentage}% [${res.body.data?.status}]`);
} catch (err) {
  console.error(`Gagal mengirim telemetri ${bin.id}:`, err.message);
}
  }
}

async function testRaceConditionAtomicLock() {
  console.log('\n====================================================================');
  console.log('⚡ UJI BEBAN KONKURENSI ATOMIC LOCK (SIMULASI PEREBUTAN TUGAS - BR-02)');
  console.log('Target Tugas: TSK-20261021-004 (Tong TB-04 Rektorat)');
  console.log('Menembakkan 10 permintaan klaim secara bersamaan pada milidetik yang sama...');
  console.log('====================================================================');

  const taskId = 'TSK-20261021-004';
  const drivers = [
    { id: 'PTG-01', name: 'Budi Santoso' },
    { id: 'PTG-02', name: 'Ahmad Fauzi' },
    { id: 'PTG-03', name: 'Siti Aminah' },
    { id: 'PTG-04', name: 'Hasan Basri' },
    { id: 'PTG-05', name: 'M. Ridwan' },
    { id: 'PTG-06', name: 'Nurul Huda' },
    { id: 'PTG-07', name: 'Khoirul Anam' },
    { id: 'PTG-08', name: 'Zainal Abidin' },
    { id: 'PTG-09', name: 'Fajar Shodiq' },
    { id: 'PTG-10', name: 'Lukman Hakim' }
  ];

  const promises = drivers.map(d => {
    return sendPostRequest(`/api/tasks/${taskId}/claim`, {
      driver_id: d.id,
      driver_name: d.name
    }).then(res => ({ driver: d.name, ...res }));
  });

  const results = await Promise.all(promises);

  let successCount = 0;
  let conflictCount = 0;

  for (const r of results) {
    if (r.statusCode === 200) {
      successCount++;
      console.log(`✅ [BERHASIL MENGUNCI] ${r.driver}: Mendapatkan Atomic Lock tugas!`);
    } else if (r.statusCode === 409) {
      conflictCount++;
      console.log(`🔒 [409 CONFLICT] ${r.driver}: Ditolak server - ${r.body.message}`);
    } else {
      console.log(`❓ Status ${r.statusCode} untuk ${r.driver}`);
    }
  }

  console.log('--------------------------------------------------------------------');
  console.log(`Hasil Uji Konkurensi: Sukses = ${successCount}, Konflik/Ditolak = ${conflictCount}`);
  if (successCount === 1 && conflictCount === 9) {
    console.log('🎉 HASIL VERIFIKASI: 100% SEMPURNA! Aturan BR-02 Atomic Lock berhasil mencegah duplikasi tugas.');
  } else {
    console.log('⚠️ Evaluasi: Harap periksa kembali mekanisme penguncian mutex.');
  }
}

async function main() {
  console.log('Menghubungkan ke server di', API_BASE);
  try {
    const health = await sendGetRequest('/health');
    console.log('Koneksi server aktif! Status:', health.body.status);

    await runTelemetrySimulation();
    await testRaceConditionAtomicLock();
  } catch (err) {
    console.error('Server belum siap atau koneksi gagal:', err.message);
    console.log('Pastikan backend server sudah berjalan dengan: cd server && npm start');
  }
}

if (require.main === module) {
  main();
}

module.exports = { runTelemetrySimulation, testRaceConditionAtomicLock };
