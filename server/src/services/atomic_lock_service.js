let Redis = null;
try {
  Redis = require('ioredis');
} catch (e) {
  // ioredis belum diinstall via npm
}
const config = require('../config/config');

class AtomicLockService {
  constructor() {
    this.isRedisConnected = false;
    this.redisClient = null;
    this.localLocks = new Map(); // taskId -> { driverId, driverName, lockedAt, expiresAt }

    if (Redis) {
      this.initRedis();
    } else {
      console.log('ℹ️  ioredis modul belum terpasang. Atomic Lock Engine aktif menggunakan Native Node.js Mutex.');
    }
  }

  initRedis() {
    try {
      this.redisClient = new Redis({
        host: config.redis.host,
        port: config.redis.port,
        connectTimeout: 2000,
        maxRetriesPerRequest: 1,
        lazyConnect: true
      });

      this.redisClient.connect()
        .then(() => {
          this.isRedisConnected = true;
          console.log('✅ Berhasil terhubung ke Redis Atomic Lock Engine (Port 6379)!');
        })
        .catch(() => {
          this.isRedisConnected = false;
          console.log('ℹ️  Redis server tidak terdeteksi. Atomic Lock Engine aktif menggunakan Native Node.js Mutex.');
        });

      this.redisClient.on('error', () => {
        this.isRedisConnected = false;
      });
    } catch (err) {
      this.isRedisConnected = false;
    }
  }

  /**
   * Mengklaim kunci tugas (Atomic Lock BR-02)
   * @param {string} taskId
   * @param {string} driverId
   * @param {string} driverName
   * @returns {Promise<{ success: boolean, lockedBy?: string, lockedAt?: string, message?: string }>}
   */
  async acquireLock(taskId, driverId, driverName = 'Petugas Lapangan') {
    const lockKey = `lock:task:${taskId}`;
    const ttlSeconds = config.businessRules.lockExpirationSeconds; // 1800 detik (30 menit)

    // JIKA REDIS AKTIF
    if (this.isRedisConnected && this.redisClient) {
      try {
        const payload = JSON.stringify({ driverId, driverName, lockedAt: new Date().toISOString() });
        // NX: Set only if not exists, EX: Expire time in seconds
        const result = await this.redisClient.set(lockKey, payload, 'NX', 'EX', ttlSeconds);
        
        if (result === 'OK') {
          return { success: true, message: 'Kunci tugas berhasil diperoleh secara atomik.' };
        } else {
          // Gagal, ambil info siapa yang mengunci
          const currentLockRaw = await this.redisClient.get(lockKey);
          let currentLock = null;
          try { currentLock = JSON.parse(currentLockRaw); } catch(e){}
          
          return {
            success: false,
            lockedBy: currentLock ? currentLock.driverName : 'Petugas Lain',
            driverId: currentLock ? currentLock.driverId : null,
            lockedAt: currentLock ? currentLock.lockedAt : null,
            message: `Tugas sedang ditangani oleh Petugas ${currentLock?.driverName || 'Lain'}. Terkunci sejak beberapa saat lalu.`
          };
        }
      } catch (err) {
        console.error('Redis error during acquireLock, falling back to local lock', err.message);
      }
    }

    // FALLBACK: IN-MEMORY ATOMIC MUTEX
    const now = Date.now();
    const existingLock = this.localLocks.get(taskId);

    if (existingLock && existingLock.expiresAt > now) {
      return {
        success: false,
        lockedBy: existingLock.driverName,
        driverId: existingLock.driverId,
        lockedAt: existingLock.lockedAt,
        message: `Tugas sedang ditangani oleh Petugas ${existingLock.driverName} (${existingLock.driverId}). Tidak dapat diambil oleh petugas lain.`
      };
    }

    // Berhasil mengunci
    const lockData = {
      driverId,
      driverName,
      lockedAt: new Date().toISOString(),
      expiresAt: now + (ttlSeconds * 1000)
    };
    this.localLocks.set(taskId, lockData);

    return {
      success: true,
      message: 'Kunci tugas berhasil diperoleh (In-Memory Atomic Mutex).'
    };
  }

  /**
   * Melepas kunci tugas
   */
  async releaseLock(taskId, driverId) {
    const lockKey = `lock:task:${taskId}`;

    if (this.isRedisConnected && this.redisClient) {
      try {
        const currentLockRaw = await this.redisClient.get(lockKey);
        if (currentLockRaw) {
          const currentLock = JSON.parse(currentLockRaw);
          if (currentLock.driverId === driverId) {
            await this.redisClient.del(lockKey);
          }
        }
      } catch (err) {
        console.error('Redis error during releaseLock:', err.message);
      }
    }

    // Release local lock
    const local = this.localLocks.get(taskId);
    if (local && (local.driverId === driverId || !driverId)) {
      this.localLocks.delete(taskId);
    }

    return true;
  }

  /**
   * Mengecek status kunci tugas
   */
  async getLock(taskId) {
    if (this.isRedisConnected && this.redisClient) {
      try {
        const currentLockRaw = await this.redisClient.get(`lock:task:${taskId}`);
        if (currentLockRaw) {
          return JSON.parse(currentLockRaw);
        }
      } catch (e) {}
    }

    const local = this.localLocks.get(taskId);
    if (local && local.expiresAt > Date.now()) {
      return local;
    }
    return null;
  }
}

const atomicLockService = new AtomicLockService();
module.exports = atomicLockService;
