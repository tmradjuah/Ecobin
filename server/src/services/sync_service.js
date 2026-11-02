const memoryStore = require('../store/memory_store');
const atomicLockService = require('./atomic_lock_service');
const glitchFilterService = require('./glitch_filter');
const webSocketService = require('./websocket_service');

class SyncService {
  /**
   * Memproses burst upload dari Driver App saat pulih dari kondisi offline (BR-03)
   * @param {string} deviceId
   * @param {string} driverId
   * @param {Array<{ id: string, action_type: string, payload: any, device_timestamp: string }>} queueItems
   */
  async processBurstUpload(deviceId, driverId, queueItems = []) {
    const results = [];
    const user = memoryStore.getUserById(driverId);
    const driverName = user ? user.name : 'Petugas Lapangan';

    for (const item of queueItems) {
      const { id, action_type, payload, device_timestamp } = item;
      const deviceTime = new Date(device_timestamp).getTime();

      try {
        if (action_type === 'COMPLETE_TASK') {
          const { task_id, bin_id, note } = payload;
          const task = memoryStore.getTaskById(task_id);

          if (task) {
            // LWW (Last-Writer-Wins): Validasi status terkini
            task.status = 'COMPLETED';
            task.completed_at = device_timestamp;
            task.driver_id = driverId;
            task.driver_name = driverName;
            task.note = note || 'Dikosongkan secara luring (Offline-First Store-and-Forward)';

            // Reset kapasitas tempat sampah menjadi aman (0%)
            const bin = memoryStore.getBinById(bin_id);
            if (bin) {
              memoryStore.updateBin(bin_id, {
                fill_percentage: 0,
                current_volume_liter: 0,
                status: 'AMAN',
                last_emptied_at: device_timestamp
              });
              webSocketService.broadcast('bin_updated', bin);
            }

            // Lepas lock
            await atomicLockService.releaseLock(task_id, driverId);

            webSocketService.broadcast('task_completed', {
              task_id,
              bin_id,
              driver_id: driverId,
              driver_name: driverName,
              completed_at: device_timestamp,
              is_burst_sync: true
            });

            results.push({ item_id: id, status: 'PROCESSED', message: 'Tugas pengosongan berhasil disinkronisasi (LWW).' });
          } else {
            results.push({ item_id: id, status: 'SKIPPED', message: 'ID tugas tidak ditemukan di master data.' });
          }
        } else if (action_type === 'CLAIM_TASK') {
          const { task_id } = payload;
          const lockResult = await atomicLockService.acquireLock(task_id, driverId, driverName);

          if (lockResult.success) {
            const task = memoryStore.getTaskById(task_id);
            if (task) {
              task.status = 'LOCKED';
              task.driver_id = driverId;
              task.driver_name = driverName;
              task.locked_at = device_timestamp;
            }
            results.push({ item_id: id, status: 'PROCESSED', message: 'Klaim tugas offline berhasil divalidasi server.' });
          } else {
            results.push({
              item_id: id,
              status: 'CONFLICT',
              message: `Konflik: ${lockResult.message}. Klaim offline dibatalkan (Aturan LWW Server).`
            });
          }
        } else if (action_type === 'BREADCRUMB_GPS') {
          const { latitude, longitude, heading, speed_kmh, battery_level } = payload;
          const validation = glitchFilterService.validateCoordinate(driverId, latitude, longitude, deviceTime);

          if (validation.isValid) {
            memoryStore.updateFleetLocation(driverId, {
              latitude,
              longitude,
              heading,
              speed_kmh: validation.speedKmh,
              battery_level
            });
            results.push({ item_id: id, status: 'PROCESSED', message: 'Jejak koordinat GPS tersinkronisasi.' });
          } else {
            results.push({ item_id: id, status: 'IGNORED_GLITCH', message: validation.reason });
          }
        } else {
          results.push({ item_id: id, status: 'UNKNOWN_ACTION', message: `Aksi ${action_type} tidak didukung.` });
        }

        // Catat ke audit log
        memoryStore.addSyncAuditLog({
          device_id: deviceId,
          driver_id: driverId,
          action_type,
          payload,
          device_timestamp
        });
      } catch (err) {
        results.push({ item_id: id, status: 'ERROR', message: err.message });
      }
    }

    return {
      success: true,
      total_items: queueItems.length,
      processed_count: results.filter(r => r.status === 'PROCESSED').length,
      results,
      synced_at: new Date().toISOString()
    };
  }
}

const syncService = new SyncService();
module.exports = syncService;
