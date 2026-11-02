const config = require('../config/config');

class GlitchFilterService {
  constructor() {
    this.lastLocations = new Map(); // driverId -> { latitude, longitude, timestamp }
  }

  /**
   * Menghitung jarak Haversine dalam kilometer antara 2 titik koordinat
   */
  calculateHaversineDistanceKm(lat1, lon1, lat2, lon2) {
    const R = 6371; // Radius Bumi dalam km
    const dLat = (lat2 - lat1) * (Math.PI / 180);
    const dLon = (lon2 - lon1) * (Math.PI / 180);
    const a =
      Math.sin(dLat / 2) * Math.sin(dLat / 2) +
      Math.cos(lat1 * (Math.PI / 180)) *
      Math.cos(lat2 * (Math.PI / 180)) *
      Math.sin(dLon / 2) * Math.sin(dLon / 2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return R * c;
  }

  /**
   * Memvalidasi koordinat GPS dari anomali lompatan fisik (BR-Track-02)
   * @param {string} driverId
   * @param {number} latitude
   * @param {number} longitude
   * @param {number} timestampEpochMs
   * @returns {{ isValid: boolean, reason?: string, speedKmh?: number, distanceKm?: number }}
   */
  validateCoordinate(driverId, latitude, longitude, timestampEpochMs = Date.now()) {
    const prev = this.lastLocations.get(driverId);

    if (!prev) {
      // Titik pertama selalu valid
      this.lastLocations.set(driverId, { latitude, longitude, timestamp: timestampEpochMs });
      return { isValid: true, speedKmh: 0, distanceKm: 0 };
    }

    const timeDiffSeconds = (timestampEpochMs - prev.timestamp) / 1000;

    // Jika selisih waktu 0 atau negatif (data usang)
    if (timeDiffSeconds <= 0) {
      return { isValid: false, reason: 'Timestamp usang atau duplikat (timeDiff <= 0).' };
    }

    const distanceKm = this.calculateHaversineDistanceKm(prev.latitude, prev.longitude, latitude, longitude);
    const speedKmh = (distanceKm / (timeDiffSeconds / 3600));

    const maxSpeed = config.businessRules.maxPhysicalSpeedKmh; // 80 km/h

    if (speedKmh > maxSpeed) {
      console.warn(`⚠️ [BR-Track-02] Anomali Glitch GPS terdeteksi untuk Petugas ${driverId}: Kecepatan terhitung ${speedKmh.toFixed(1)} km/jam (> ${maxSpeed} km/jam). Koordinat dianulir.`);
      return {
        isValid: false,
        reason: `Kecepatan ${speedKmh.toFixed(1)} km/jam melebihi batas fisik operasional kampus (${maxSpeed} km/jam).`,
        speedKmh,
        distanceKm
      };
    }

    // Koordinat sah, simpan sebagai titik sebelumnya
    this.lastLocations.set(driverId, { latitude, longitude, timestamp: timestampEpochMs });
    return {
      isValid: true,
      speedKmh: Math.round(speedKmh * 10) / 10,
      distanceKm: Math.round(distanceKm * 1000) / 1000
    };
  }

  clearDriverHistory(driverId) {
    this.lastLocations.delete(driverId);
  }
}

const glitchFilterService = new GlitchFilterService();
module.exports = glitchFilterService;
