const express = require('express');
const router = express.Router();
const memoryStore = require('../store/memory_store');
const glitchFilterService = require('../services/glitch_filter');
const webSocketService = require('../services/websocket_service');

// 1. GET /api/tracking/fleet - Peta Posisi Armada Seluruh Petugas (Untuk Admin Helicopter View)
router.get('/fleet', (req, res) => {
  const fleet = memoryStore.getFleetLocations();
  return res.json({
    success: true,
    total_active_fleet: fleet.filter(f => f.shift_status === 'AKTIF').length,
    data: fleet
  });
});

// 2. POST /api/tracking/ping - Telemetri GPS dari Smartphone Petugas (BR-Track-01 & BR-Track-02)
router.post('/ping', (req, res) => {
  const {
    driver_id,
    latitude,
    longitude,
    heading = 0,
    speed_kmh = 0,
    battery_level = 100,
    current_task_id = null,
    timestamp = Date.now()
  } = req.body;

  if (!driver_id || latitude === undefined || longitude === undefined) {
    return res.status(400).json({
      success: false,
      message: 'driver_id, latitude, dan longitude wajib disertakan.'
    });
  }

  // ATURAN BR-TRACK-01: Privasi Pelacakan Karyawan
  // Transmisi GPS mutlak hanya diizinkan beroperasi saat status petugas "Dalam Shift (AKTIF)".
  const user = memoryStore.getUserById(driver_id);
  if (!user || user.shift_status !== 'AKTIF') {
    return res.status(403).json({
      success: false,
      code: 'PRIVACY_PROTECTION_ACTIVE',
      message: '[BR-Track-01] Pelacakan GPS ditolak: Petugas tidak sedang dalam shift aktif. Privasi di luar jam kerja terlindungi.'
    });
  }

  // ATURAN BR-TRACK-02: Penapisan GPS Palsu / Glitch
  // Jika terdeteksi kecepatan fisik > 80 km/jam, koordinat dianulir
  const validation = glitchFilterService.validateCoordinate(
    driver_id,
    Number(latitude),
    Number(longitude),
    Number(timestamp)
  );

  if (!validation.isValid) {
    return res.status(422).json({
      success: false,
      code: 'GLITCH_FILTER_REJECTED',
      reason: validation.reason,
      details: {
        speed_kmh: validation.speedKmh,
        distance_km: validation.distanceKm
      }
    });
  }

  // Koordinat valid, simpan ke memori / DB
  const fleetRecord = memoryStore.updateFleetLocation(driver_id, {
    latitude: Number(latitude),
    longitude: Number(longitude),
    heading: Number(heading),
    speed_kmh: validation.speedKmh || Number(speed_kmh),
    battery_level: Number(battery_level),
    current_task_id
  });

  // Siarkan posisi armada baru secara seketika ke Dasbor Admin WebGL
  webSocketService.broadcast('fleet_updated', fleetRecord);

  return res.json({
    success: true,
    message: 'Titik koordinat berhasil diterima dan diverifikasi.',
    data: fleetRecord
  });
});

module.exports = router;
