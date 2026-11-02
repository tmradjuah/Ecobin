const express = require('express');
const router = express.Router();
const memoryStore = require('../store/memory_store');
const glitchFilterService = require('../services/glitch_filter');
const webSocketService = require('../services/websocket_service');

// 1. POST /api/auth/login - Masuk Petugas Kebersihan / Admin
router.post('/login', (req, res) => {
  const { email, password } = req.body;

  if (!email) {
    return res.status(400).json({ success: false, message: 'Email wajib diisi.' });
  }

  // Cari berdasarkan email (mendukung 'petugas@ecobin.id' atau 'budi@ecobin.id')
  let normalizedEmail = email.toLowerCase().trim();
  if (normalizedEmail === 'petugas@ecobin.id') {
    normalizedEmail = 'budi@ecobin.id';
  }

  const user = memoryStore.getUserByEmail(normalizedEmail);

  if (!user) {
    return res.status(401).json({
      success: false,
      message: 'Email atau kata sandi tidak terdaftar di sistem EcoBin UIM.'
    });
  }

  // Mock validasi password untuk tahap pengembangan
  const token = `ecobin_jwt_token_${user.id}_${Date.now()}`;

  return res.json({
    success: true,
    message: `Selamat datang, ${user.name}!`,
    token,
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      shift_status: user.shift_status,
      shift_start: user.shift_start,
      shift_end: user.shift_end,
      points: user.points,
      motto: user.motto,
      avatar_url: user.avatar_url
    }
  });
});

// 2. GET /api/auth/profile - Profil Petugas Aktif
router.get('/profile', (req, res) => {
  const { driver_id = 'PTG-01' } = req.query;
  const user = memoryStore.getUserById(driver_id);

  if (!user) {
    return res.status(404).json({ success: false, message: 'Petugas tidak ditemukan.' });
  }

  // Hitung jumlah tugas yang sedang aktif dipegang
  const activeTasks = memoryStore.tasks.filter(t => t.driver_id === driver_id && t.status === 'LOCKED');

  return res.json({
    success: true,
    data: {
      ...user,
      assigned_tasks_count: activeTasks.length,
      active_tasks: activeTasks
    }
  });
});

// 3. POST /api/auth/shift - Mulai / Akhiri Shift Kerja (Memicu Izin Pelacakan GPS BR-Track-01)
router.post('/shift', (req, res) => {
  const { driver_id = 'PTG-01', status } = req.body;

  if (!['AKTIF', 'NONAKTIF'].includes(status)) {
    return res.status(400).json({ success: false, message: 'Status shift harus "AKTIF" atau "NONAKTIF".' });
  }

  const user = memoryStore.updateUserShift(driver_id, status);
  if (!user) {
    return res.status(404).json({ success: false, message: 'Petugas tidak ditemukan.' });
  }

  // Jika shift diakhiri, bersihkan histori pelacakan untuk mematikan GPS mutlak
  if (status === 'NONAKTIF') {
    glitchFilterService.clearDriverHistory(driver_id);
    console.log(`🛑 [BR-Track-01] Shift Petugas ${driver_id} (${user.name}) berakhir. Layanan pelacakan dinonaktifkan secara absolut.`);
  } else {
    console.log(`🟢 [BR-Track-01] Shift Petugas ${driver_id} (${user.name}) aktif. Layanan pelacakan GPS diizinkan.`);
  }

  webSocketService.broadcast('shift_status_changed', {
    driver_id,
    driver_name: user.name,
    shift_status: status,
    timestamp: new Date().toISOString()
  });

  return res.json({
    success: true,
    message: `Status shift berhasil diubah menjadi ${status}.`,
    data: {
      driver_id,
      shift_status: status
    }
  });
});

module.exports = router;
