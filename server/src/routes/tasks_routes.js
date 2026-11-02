const express = require('express');
const router = express.Router();
const memoryStore = require('../store/memory_store');
const atomicLockService = require('../services/atomic_lock_service');
const webSocketService = require('../services/websocket_service');

// 1. GET /api/tasks - Daftar penugasan dengan filter tab
router.get('/', (req, res) => {
  const { filter = 'semua', driver_id = 'PTG-01' } = req.query;
  const tasks = memoryStore.getAllTasks(filter, driver_id);

  return res.json({
    success: true,
    filter,
    total: tasks.length,
    data: tasks
  });
});

// 2. GET /api/tasks/:id - Detail tugas
router.get('/:id', (req, res) => {
  const { id } = req.params;
  const task = memoryStore.getTaskById(id);

  if (!task) {
    return res.status(404).json({ success: false, message: 'Tugas tidak ditemukan.' });
  }

  const bin = memoryStore.getBinById(task.bin_id);
  return res.json({
    success: true,
    data: {
      ...task,
      bin
    }
  });
});

// 3. POST /api/tasks/:id/claim - Klaim Tugas Berbasis ATOMIC LOCK (BR-02)
router.post('/:id/claim', async (req, res) => {
  const { id } = req.params;
  const { driver_id, driver_name } = req.body;

  if (!driver_id) {
    return res.status(400).json({ success: false, message: 'driver_id wajib disertakan.' });
  }

  const task = memoryStore.getTaskById(id);
  if (!task) {
    return res.status(404).json({ success: false, message: `Tugas ${id} tidak ditemukan.` });
  }

  // Jika tugas sudah selesai
  if (task.status === 'COMPLETED') {
    return res.status(400).json({ success: false, message: 'Tugas ini sudah selesai dikerjakan.' });
  }

  // EKSEKUSI MESIN ATOMIC LOCK (REDIS / MUTEX)
  const lockResult = await atomicLockService.acquireLock(id, driver_id, driver_name || 'Petugas Lapangan');

  if (!lockResult.success) {
    // ATURAN BR-02: Tolak aksi paralel dengan status HTTP 409 Conflict
    console.warn(`🔒 [BR-02 Conflict] Perebutan tugas ${id}: Ditolak untuk ${driver_id}. Sudah dikunci oleh ${lockResult.lockedBy}`);
    return res.status(409).json({
      success: false,
      code: 'TASK_ALREADY_LOCKED',
      locked_by: lockResult.lockedBy,
      locked_at: lockResult.lockedAt,
      message: lockResult.message
    });
  }

  // Berhasil memperoleh kunci
  task.status = 'LOCKED';
  task.driver_id = driver_id;
  task.driver_name = driver_name || 'Petugas Lapangan';
  task.locked_at = new Date().toISOString();
  task.lock_expires_at = new Date(Date.now() + 30 * 60 * 1000).toISOString();

  // Siarkan ke seluruh aplikasi driver lain agar tombol tugas langsung terkunci abu-abu
  webSocketService.broadcast('task_locked', {
    task_id: id,
    bin_id: task.bin_id,
    driver_id,
    driver_name: task.driver_name,
    locked_at: task.locked_at,
    expires_at: task.lock_expires_at,
    broadcast_message: `Sudah Diambil • ${task.driver_name} (Terkunci)`
  });

  console.log(`✅ [BR-02 Lock Acquired] Tugas ${id} berhasil dikunci oleh ${driver_id} (${task.driver_name})`);

  return res.json({
    success: true,
    message: 'Tugas berhasil diklaim secara eksklusif (Atomic Lock Berhasil).',
    data: task
  });
});

// 4. POST /api/tasks/:id/complete - Konfirmasi Selesai Dikosongkan
router.post('/:id/complete', async (req, res) => {
  const { id } = req.params;
  const { driver_id, note } = req.body;

  const task = memoryStore.getTaskById(id);
  if (!task) {
    return res.status(404).json({ success: false, message: 'Tugas tidak ditemukan.' });
  }

  // Verifikasi apakah tugas sedang dikunci oleh pengemudi ini (atau bypass jika force)
  if (task.driver_id && task.driver_id !== driver_id) {
    return res.status(403).json({
      success: false,
      message: 'Anda tidak memiliki hak menyelesaikan tugas yang dikunci oleh petugas lain.'
    });
  }

  // Tandai tugas selesai
  task.status = 'COMPLETED';
  task.completed_at = new Date().toISOString();
  task.note = note || 'Tempat sampah telah dikosongkan dan dibersihkan.';

  // Lepas kunci Redis
  await atomicLockService.releaseLock(id, driver_id);

  // Reset kapasitas tempat sampah menjadi aman (0%)
  const bin = memoryStore.getBinById(task.bin_id);
  if (bin) {
    memoryStore.updateBin(task.bin_id, {
      fill_percentage: 0,
      current_volume_liter: 0,
      status: 'AMAN',
      raw_distance_cm: 95,
      last_emptied_at: task.completed_at
    });
    webSocketService.broadcast('bin_updated', bin);
  }

  // Siarkan event task_completed
  webSocketService.broadcast('task_completed', {
    task_id: id,
    bin_id: task.bin_id,
    driver_id,
    completed_at: task.completed_at
  });

  return res.json({
    success: true,
    message: 'Tempat sampah berhasil dikonfirmasi kosong. Terima kasih atas kerja keras Anda!',
    data: {
      task,
      bin
    }
  });
});

// 5. POST /api/tasks/:id/release - Melepas Kunci Tugas (Batal Ambil Tugas)
router.post('/:id/release', async (req, res) => {
  const { id } = req.params;
  const { driver_id } = req.body;

  const task = memoryStore.getTaskById(id);
  if (!task) return res.status(404).json({ success: false, message: 'Tugas tidak ditemukan.' });

  await atomicLockService.releaseLock(id, driver_id);

  task.status = 'WAITING';
  task.driver_id = null;
  task.driver_name = null;
  task.locked_at = null;
  task.lock_expires_at = null;

  webSocketService.broadcast('task_released', {
    task_id: id,
    bin_id: task.bin_id,
    status: 'WAITING'
  });

  return res.json({
    success: true,
    message: 'Kunci tugas berhasil dilepas, tugas kembali tersedia untuk petugas lain.'
  });
});

module.exports = router;
