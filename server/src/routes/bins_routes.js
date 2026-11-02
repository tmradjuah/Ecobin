const express = require('express');
const router = express.Router();
const memoryStore = require('../store/memory_store');
const webSocketService = require('../services/websocket_service');
const config = require('../config/config');

// 1. GET /api/bins - Daftar 12 Smart Bins + KPI Ringkasan
router.get('/', (req, res) => {
  const bins = memoryStore.getAllBins();
  const kpi = memoryStore.getBinsKPI();

  return res.json({
    success: true,
    kpi: {
      total: kpi.total, // 12
      need_action: kpi.needAction, // 3
      safe: kpi.safe, // 9
      updated_at: kpi.timestamp
    },
    data: bins
  });
});

// 2. GET /api/bins/kpi - Ringkasan KPI saja
router.get('/kpi', (req, res) => {
  const kpi = memoryStore.getBinsKPI();
  return res.json({ success: true, data: kpi });
});

// 3. GET /api/bins/:id - Detail spesifik tempat sampah (e.g. TS-004)
router.get('/:id', (req, res) => {
  const { id } = req.params;
  const bin = memoryStore.getBinById(id);

  if (!bin) {
    return res.status(404).json({
      success: false,
      message: `Tempat sampah dengan ID ${id} tidak ditemukan.`
    });
  }

  // Cari tugas terkait
  const activeTask = memoryStore.tasks.find(t => t.bin_id === id && t.status !== 'COMPLETED');

  return res.json({
    success: true,
    data: {
      ...bin,
      active_task: activeTask || null,
      cube_visualizer: {
        fill_percentage: bin.fill_percentage,
        is_critical: bin.fill_percentage >= 90,
        color_hex: bin.fill_percentage >= 90 ? '#D32F2F' : (bin.fill_percentage >= 80 ? '#F57C00' : '#2E7D32')
      }
    }
  });
});

// 4. POST /api/bins/:id/telemetry - Ingest Telemetri Sensor Ultrasonik HC-SR04 (BR-01)
router.post('/:id/telemetry', (req, res) => {
  const { id } = req.params;
  const { raw_distance_cm, battery_level } = req.body;

  const bin = memoryStore.getBinById(id);
  if (!bin) {
    return res.status(404).json({ success: false, message: `Tempat sampah ${id} tidak ditemukan.` });
  }

  const maxH = 100; // Tinggi maksimal wadah dalam cm
  const distance = Math.max(0, Math.min(maxH, Number(raw_distance_cm) || 20));
  
  // Rumus BR-01: V = ((H_maksimal - d) / H_maksimal) * 100%
  const fillPercentage = Math.round(((maxH - distance) / maxH) * 100);
  const currentVolumeLiter = Math.round((fillPercentage / 100) * bin.capacity_liter * 10) / 10;

  let newStatus = 'AMAN';
  if (fillPercentage >= 90) {
    newStatus = 'KRITIS';
  } else if (fillPercentage >= 80) {
    newStatus = 'PERLU_DIPANTAU';
  }

  const updatedBin = memoryStore.updateBin(id, {
    raw_distance_cm: distance,
    fill_percentage: fillPercentage,
    current_volume_liter: currentVolumeLiter,
    status: newStatus,
    battery_level: battery_level !== undefined ? battery_level : bin.battery_level
  });

  // Catat log
  memoryStore.addTelemetryLog({
    bin_id: id,
    raw_distance_cm: distance,
    fill_percentage: fillPercentage,
    battery_level: updatedBin.battery_level
  });

  // Siarkan pembaruan via WebSocket
  webSocketService.broadcast('bin_updated', updatedBin);

  // EVALUASI ATURAN BR-01: Ambang Batas Penugasan Otomatis (V >= 90%)
  let createdTask = null;
  if (fillPercentage >= config.businessRules.autoTaskThreshold) {
    const existingTask = memoryStore.tasks.find(t => t.bin_id === id && t.status !== 'COMPLETED');
    if (!existingTask) {
      createdTask = {
        id: `TSK-${Date.now().toString().slice(-6)}`,
        bin_id: id,
        driver_id: null,
        driver_name: null,
        status: 'WAITING',
        priority: 'URGENT',
        note: `[Otomatis BR-01] Kapasitas terbaca ${fillPercentage}% melebihi ambang batas 90%. Perlu segera dikosongkan.`,
        locked_at: null,
        lock_expires_at: null,
        created_at: new Date().toISOString()
      };
      memoryStore.tasks.push(createdTask);

      // Siarkan notifikasi prioritas tinggi
      webSocketService.broadcast('task_created', {
        task: createdTask,
        bin: updatedBin,
        urgent: true
      });
    }
  }

  return res.json({
    success: true,
    message: 'Telemetri berhasil diproses.',
    data: updatedBin,
    auto_task_created: createdTask
  });
});

// 5. POST /api/bins/:id/report - Lapor Kerusakan Tempat Sampah
router.post('/:id/report', (req, res) => {
  const { id } = req.params;
  const { reporter_id, issue_type, description } = req.body;

  const bin = memoryStore.getBinById(id);
  if (!bin) return res.status(404).json({ success: false, message: 'Tong tidak ditemukan.' });

  console.log(`⚠️ Laporan kerusakan diterima untuk ${id}: [${issue_type}] ${description}`);

  webSocketService.broadcast('alert_triggered', {
    type: 'DAMAGE_REPORT',
    bin_id: id,
    bin_name: bin.code_name,
    reporter_id,
    issue_type,
    description,
    timestamp: new Date().toISOString()
  });

  return res.json({
    success: true,
    message: 'Laporan kerusakan berhasil diteruskan ke Pengawas Fasilitas Kampus UIM.'
  });
});

module.exports = router;
