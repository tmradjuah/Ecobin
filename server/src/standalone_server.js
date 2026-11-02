/**
 * EcoBin Standalone Zero-Dependency Server
 * Dijalankan langsung dengan: node server/src/standalone_server.js
 * Tidak memerlukan instalasi paket eksternal (menggunakan modul bawaan Node.js).
 */

const http = require('http');
const url = require('url');
const memoryStore = require('./store/memory_store');
const atomicLockService = require('./services/atomic_lock_service');
const glitchFilterService = require('./services/glitch_filter');
const syncService = require('./services/sync_service');
const config = require('./config/config');

const PORT = config.port || 5000;

function sendJson(res, statusCode, data) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization'
  });
  res.end(JSON.stringify(data, null, 2));
}

function parseBody(req) {
  return new Promise((resolve) => {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        resolve(body ? JSON.parse(body) : {});
      } catch (e) {
        resolve({});
      }
    });
  });
}

const server = http.createServer(async (req, res) => {
  const parsedUrl = url.parse(req.url, true);
  const pathname = parsedUrl.pathname;
  const method = req.method;
  const query = parsedUrl.query;

  // Handle CORS Preflight
  if (method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    });
    return res.end();
  }

  try {
    // 1. GET /
    if (method === 'GET' && pathname === '/') {
      return sendJson(res, 200, {
        project: 'EcoBin - Smart Waste Monitoring System (Standalone Mode)',
        institution: 'Universitas Islam Madura (UIM)',
        version: '1.0.0',
        mode: 'ZERO_DEPENDENCY_STANDALONE',
        status: 'ONLINE',
        endpoints: {
          health: '/health',
          smart_bins: '/api/bins',
          sample_tb04: '/api/bins/TS-004',
          tasks: '/api/tasks',
          fleet: '/api/tracking/fleet',
          burst_sync: '/api/sync/burst-upload'
        }
      });
    }

    // 2. GET /health
    if (method === 'GET' && pathname === '/health') {
      const kpi = memoryStore.getBinsKPI();
      return sendJson(res, 200, {
        status: 'OK',
        uptime_seconds: Math.floor(process.uptime()),
        timestamp: new Date().toISOString(),
        engine: 'Native Node.js In-Memory Mutex & Reactive Store',
        campus_stats: {
          total_bins: kpi.total,
          need_action: kpi.needAction,
          safe_bins: kpi.safe
        }
      });
    }

    // 3. GET /api/bins
    if (method === 'GET' && pathname === '/api/bins') {
      const bins = memoryStore.getAllBins();
      const kpi = memoryStore.getBinsKPI();
      return sendJson(res, 200, {
        success: true,
        kpi: {
          total: kpi.total,
          need_action: kpi.needAction,
          safe: kpi.safe,
          updated_at: kpi.timestamp
        },
        data: bins
      });
    }

    // 4. GET /api/bins/kpi
    if (method === 'GET' && pathname === '/api/bins/kpi') {
      return sendJson(res, 200, { success: true, data: memoryStore.getBinsKPI() });
    }

    // 5. GET /api/bins/:id
    const binDetailMatch = pathname.match(/^\/api\/bins\/([A-Za-z0-9\-]+)$/);
    if (method === 'GET' && binDetailMatch) {
      const id = binDetailMatch[1];
      const bin = memoryStore.getBinById(id);
      if (!bin) return sendJson(res, 404, { success: false, message: 'Tong sampah tidak ditemukan' });
      const activeTask = memoryStore.tasks.find(t => t.bin_id === id && t.status !== 'COMPLETED');
      return sendJson(res, 200, {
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
    }

    // 6. POST /api/bins/:id/telemetry (BR-01)
    const binTelemetryMatch = pathname.match(/^\/api\/bins\/([A-Za-z0-9\-]+)\/telemetry$/);
    if (method === 'POST' && binTelemetryMatch) {
      const id = binTelemetryMatch[1];
      const body = await parseBody(req);
      const bin = memoryStore.getBinById(id);
      if (!bin) return sendJson(res, 404, { success: false, message: 'Tong tidak ditemukan' });

      const maxH = 100;
      const distance = Math.max(0, Math.min(maxH, Number(body.raw_distance_cm) || 20));
      const fillPercentage = Math.round(((maxH - distance) / maxH) * 100);
      const currentVolumeLiter = Math.round((fillPercentage / 100) * bin.capacity_liter * 10) / 10;

      let newStatus = 'AMAN';
      if (fillPercentage >= 90) newStatus = 'KRITIS';
      else if (fillPercentage >= 80) newStatus = 'PERLU_DIPANTAU';

      const updatedBin = memoryStore.updateBin(id, {
        raw_distance_cm: distance,
        fill_percentage: fillPercentage,
        current_volume_liter: currentVolumeLiter,
        status: newStatus
      });

      // Auto-task BR-01
      let createdTask = null;
      if (fillPercentage >= 90) {
        const existingTask = memoryStore.tasks.find(t => t.bin_id === id && t.status !== 'COMPLETED');
        if (!existingTask) {
          createdTask = {
            id: `TSK-${Date.now().toString().slice(-6)}`,
            bin_id: id,
            driver_id: null,
            driver_name: null,
            status: 'WAITING',
            priority: 'URGENT',
            note: `[Otomatis BR-01] Sensor mendeteksi kapasitas ${fillPercentage}%.`,
            created_at: new Date().toISOString()
          };
          memoryStore.tasks.push(createdTask);
        }
      }

      return sendJson(res, 200, { success: true, data: updatedBin, auto_task_created: createdTask });
    }

    // 7. GET /api/tasks
    if (method === 'GET' && pathname === '/api/tasks') {
      const filter = query.filter || 'semua';
      const driver_id = query.driver_id || 'PTG-01';
      const tasks = memoryStore.getAllTasks(filter, driver_id);
      return sendJson(res, 200, { success: true, filter, total: tasks.length, data: tasks });
    }

    // 8. POST /api/tasks/:id/claim (BR-02 ATOMIC LOCK)
    const taskClaimMatch = pathname.match(/^\/api\/tasks\/([A-Za-z0-9\-]+)\/claim$/);
    if (method === 'POST' && taskClaimMatch) {
      const id = taskClaimMatch[1];
      const body = await parseBody(req);
      const { driver_id, driver_name } = body;

      if (!driver_id) return sendJson(res, 400, { success: false, message: 'driver_id wajib disertakan.' });

      const task = memoryStore.getTaskById(id);
      if (!task) return sendJson(res, 404, { success: false, message: 'Tugas tidak ditemukan.' });

      const lockResult = await atomicLockService.acquireLock(id, driver_id, driver_name || 'Petugas Lapangan');
      if (!lockResult.success) {
        return sendJson(res, 409, {
          success: false,
          code: 'TASK_ALREADY_LOCKED',
          locked_by: lockResult.lockedBy,
          locked_at: lockResult.lockedAt,
          message: lockResult.message
        });
      }

      task.status = 'LOCKED';
      task.driver_id = driver_id;
      task.driver_name = driver_name || 'Petugas Lapangan';
      task.locked_at = new Date().toISOString();
      return sendJson(res, 200, { success: true, message: 'Tugas berhasil diklaim (Atomic Lock Berhasil).', data: task });
    }

    // 9. POST /api/tasks/:id/complete
    const taskCompleteMatch = pathname.match(/^\/api\/tasks\/([A-Za-z0-9\-]+)\/complete$/);
    if (method === 'POST' && taskCompleteMatch) {
      const id = taskCompleteMatch[1];
      const body = await parseBody(req);
      const task = memoryStore.getTaskById(id);
      if (!task) return sendJson(res, 404, { success: false, message: 'Tugas tidak ditemukan' });

      task.status = 'COMPLETED';
      task.completed_at = new Date().toISOString();
      await atomicLockService.releaseLock(id, body.driver_id);

      memoryStore.updateBin(task.bin_id, {
        fill_percentage: 0,
        current_volume_liter: 0,
        status: 'AMAN',
        last_emptied_at: task.completed_at
      });

      return sendJson(res, 200, { success: true, message: 'Tempat sampah selesai dikosongkan.', data: task });
    }

    // 10. GET /api/tracking/fleet
    if (method === 'GET' && pathname === '/api/tracking/fleet') {
      const fleet = memoryStore.getFleetLocations();
      return sendJson(res, 200, { success: true, data: fleet });
    }

    // 11. POST /api/tracking/ping (BR-Track-01 & BR-Track-02)
    if (method === 'POST' && pathname === '/api/tracking/ping') {
      const body = await parseBody(req);
      const { driver_id, latitude, longitude, heading = 0, speed_kmh = 0, battery_level = 100, timestamp = Date.now() } = body;

      if (!driver_id || latitude === undefined || longitude === undefined) {
        return sendJson(res, 400, { success: false, message: 'driver_id, latitude, longitude wajib diisi' });
      }

      const user = memoryStore.getUserById(driver_id);
      if (!user || user.shift_status !== 'AKTIF') {
        return sendJson(res, 403, {
          success: false,
          code: 'PRIVACY_PROTECTION_ACTIVE',
          message: '[BR-Track-01] GPS ditolak: Petugas tidak sedang dalam shift aktif.'
        });
      }

      const validation = glitchFilterService.validateCoordinate(driver_id, Number(latitude), Number(longitude), Number(timestamp));
      if (!validation.isValid) {
        return sendJson(res, 422, {
          success: false,
          code: 'GLITCH_FILTER_REJECTED',
          reason: validation.reason
        });
      }

      const fleetRecord = memoryStore.updateFleetLocation(driver_id, {
        latitude: Number(latitude),
        longitude: Number(longitude),
        heading: Number(heading),
        speed_kmh: validation.speedKmh,
        battery_level: Number(battery_level)
      });

      return sendJson(res, 200, { success: true, data: fleetRecord });
    }

    // 12. POST /api/sync/burst-upload (BR-03)
    if (method === 'POST' && pathname === '/api/sync/burst-upload') {
      const body = await parseBody(req);
      const { device_id, driver_id, queue_items = [] } = body;
      const report = await syncService.processBurstUpload(device_id, driver_id, queue_items);
      return sendJson(res, 200, report);
    }

    // 13. POST /api/auth/login
    if (method === 'POST' && pathname === '/api/auth/login') {
      const body = await parseBody(req);
      let email = (body.email || '').toLowerCase().trim();
      if (email === 'petugas@ecobin.id') email = 'budi@ecobin.id';
      const user = memoryStore.getUserByEmail(email);
      if (!user) return sendJson(res, 401, { success: false, message: 'Kredensial tidak valid' });

      return sendJson(res, 200, {
        success: true,
        token: `ecobin_standalone_token_${user.id}`,
        user
      });
    }

    // 14. POST /api/auth/shift
    if (method === 'POST' && pathname === '/api/auth/shift') {
      const body = await parseBody(req);
      const { driver_id = 'PTG-01', status } = body;
      const user = memoryStore.updateUserShift(driver_id, status);
      if (!user) return sendJson(res, 404, { success: false, message: 'Petugas tidak ditemukan' });
      return sendJson(res, 200, { success: true, data: { driver_id, shift_status: status } });
    }

    // Not found
    return sendJson(res, 404, { success: false, message: `Endpoint ${method} ${pathname} tidak ditemukan.` });
  } catch (err) {
    return sendJson(res, 500, { success: false, error: err.message });
  }
});

server.listen(PORT, () => {
  console.log(`
====================================================================
🚀 ECOBIN STANDALONE SERVER BERJALAN (ZERO DEPENDENCY)!
🏛️  Kampus: Universitas Islam Madura (UIM)
🌐 REST API URL   : http://localhost:${PORT}
📊 Health Check   : http://localhost:${PORT}/health
📋 12 Smart Bins  : http://localhost:${PORT}/api/bins
⚡ Atomic Lock    : Siap & Terproteksi (BR-02)
📡 Offline Sync   : Siap (Store-and-Forward LWW BR-03)
====================================================================
`);
});

module.exports = server;
