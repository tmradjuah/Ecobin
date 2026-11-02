const { INITIAL_USERS, INITIAL_BINS, INITIAL_TASKS, INITIAL_FLEET } = require('../data/initial_data');

class MemoryStore {
  constructor() {
    this.users = JSON.parse(JSON.stringify(INITIAL_USERS));
    this.bins = JSON.parse(JSON.stringify(INITIAL_BINS));
    this.tasks = JSON.parse(JSON.stringify(INITIAL_TASKS));
    this.fleet = JSON.parse(JSON.stringify(INITIAL_FLEET));
    this.locks = new Map(); // key -> { driverId, expiresAt }
    this.telemetryLogs = [];
    this.syncAuditLogs = [];
  }

  // --- SMART BINS ---
  getAllBins() {
    return this.bins;
  }

  getBinById(id) {
    return this.bins.find(b => b.id === id) || null;
  }

  updateBin(id, updates) {
    const bin = this.getBinById(id);
    if (!bin) return null;
    Object.assign(bin, updates, { updated_at: new Date().toISOString() });
    return bin;
  }

  getBinsKPI() {
    const total = this.bins.length;
    const needAction = this.bins.filter(b => b.status === 'KRITIS').length;
    const safe = this.bins.filter(b => b.status === 'AMAN' || b.status === 'PERLU_DIPANTAU').length;
    return {
      total,
      needAction,
      safe,
      timestamp: new Date().toISOString()
    };
  }

  // --- TASKS ---
  getAllTasks(filter = 'semua', currentDriverId = 'PTG-01') {
    let result = [...this.tasks];

    if (filter === 'bisa_diambil') {
      result = result.filter(t => t.status === 'WAITING');
    } else if (filter === 'tugas_saya') {
      result = result.filter(t => t.driver_id === currentDriverId);
    } else if (filter === 'terkunci') {
      result = result.filter(t => t.status === 'LOCKED' && t.driver_id !== currentDriverId);
    }

    // Enrich task with bin info
    return result.map(t => {
      const bin = this.getBinById(t.bin_id);
      return {
        ...t,
        bin: bin || null
      };
    });
  }

  getTaskById(id) {
    return this.tasks.find(t => t.id === id) || null;
  }

  // --- USERS & SHIFTS ---
  getUserById(id) {
    return this.users.find(u => u.id === id) || null;
  }

  getUserByEmail(email) {
    return this.users.find(u => u.email.toLowerCase() === email.toLowerCase()) || null;
  }

  updateUserShift(id, newStatus) {
    const user = this.getUserById(id);
    if (!user) return null;
    user.shift_status = newStatus;
    
    // Update fleet status as well
    const fleetDriver = this.fleet.find(f => f.driver_id === id);
    if (fleetDriver) {
      fleetDriver.shift_status = newStatus;
    }
    return user;
  }

  // --- FLEET LOCATIONS ---
  getFleetLocations() {
    return this.fleet;
  }

  updateFleetLocation(driverId, locationData) {
    const existingIndex = this.fleet.findIndex(f => f.driver_id === driverId);
    const user = this.getUserById(driverId);
    const payload = {
      driver_id: driverId,
      driver_name: user ? user.name : 'Petugas Lapangan',
      latitude: locationData.latitude,
      longitude: locationData.longitude,
      heading: locationData.heading || 0,
      speed_kmh: locationData.speed_kmh || 0,
      battery_level: locationData.battery_level || 100,
      shift_status: user ? user.shift_status : 'AKTIF',
      current_task_id: locationData.current_task_id || null,
      updated_at: new Date().toISOString()
    };

    if (existingIndex >= 0) {
      this.fleet[existingIndex] = payload;
    } else {
      this.fleet.push(payload);
    }

    return payload;
  }

  // --- LOGS ---
  addTelemetryLog(log) {
    this.telemetryLogs.push({
      ...log,
      created_at: new Date().toISOString()
    });
    // Keep max 500 logs in memory
    if (this.telemetryLogs.length > 500) {
      this.telemetryLogs.shift();
    }
  }

  addSyncAuditLog(audit) {
    this.syncAuditLogs.push({
      ...audit,
      server_timestamp: new Date().toISOString()
    });
  }
}

const memoryStore = new MemoryStore();
module.exports = memoryStore;
