const express = require('express');
const router = express.Router();
const syncService = require('../services/sync_service');

// POST /api/sync/burst-upload - Sinkronisasi Luring (Store-and-Forward / LWW BR-03)
router.post('/burst-upload', async (req, res) => {
  const { device_id, driver_id, queue_items = [] } = req.body;

  if (!device_id || !driver_id) {
    return res.status(400).json({
      success: false,
      message: 'device_id dan driver_id wajib disertakan dalam permintaan sinkronisasi.'
    });
  }

  if (!Array.isArray(queue_items) || queue_items.length === 0) {
    return res.json({
      success: true,
      message: 'Tidak ada item antrean yang perlu disinkronisasi.',
      processed_count: 0
    });
  }

  console.log(`📡 [BR-03 Sync] Menerima burst-upload dari Device: ${device_id} (Petugas: ${driver_id}) sejumlah ${queue_items.length} item.`);

  const syncReport = await syncService.processBurstUpload(device_id, driver_id, queue_items);
  return res.json(syncReport);
});

module.exports = router;
