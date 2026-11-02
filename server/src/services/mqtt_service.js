let mqtt = null;
try {
  mqtt = require('mqtt');
} catch (e) {
  // mqtt belum diinstall
}
const config = require('../config/config');
const memoryStore = require('../store/memory_store');
const webSocketService = require('./websocket_service');

class MqttService {
  constructor() {
    this.client = null;
    this.isConnected = false;
  }

  init() {
    if (!mqtt) {
      console.log('ℹ️  Modul mqtt belum terpasang. Ingestion sensor dapat dilakukan via REST API /api/bins/:id/telemetry.');
      return;
    }
    try {
      this.client = mqtt.connect(config.mqtt.brokerUrl, {
        reconnectPeriod: 5000,
        connectTimeout: 3000,
        clientId: `ecobin_backend_${Math.random().toString(16).substring(2, 8)}`
      });

      this.client.on('connect', () => {
        this.isConnected = true;
        console.log(`📡 Berhasil terhubung ke Mosquitto MQTT Broker (${config.mqtt.brokerUrl})!`);

        // Subscribe ke topik telemetri tempat sampah
        this.client.subscribe(config.mqtt.telemetryTopic, (err) => {
          if (!err) {
            console.log(`📡 Subscribed ke topik MQTT: ${config.mqtt.telemetryTopic}`);
          }
        });
      });

      this.client.on('message', (topic, message) => {
        try {
          const payload = JSON.parse(message.toString());
          this.handleTelemetryMessage(payload);
        } catch (e) {
          console.error('MQTT payload parsing error:', e.message);
        }
      });

      this.client.on('error', () => {
        this.isConnected = false;
      });

      this.client.on('close', () => {
        this.isConnected = false;
      });
    } catch (e) {
      console.log('ℹ️  MQTT Broker tidak dapat diakses saat inisialisasi awal. Ingestion akan tetap berjalan via REST API.');
    }
  }

  handleTelemetryMessage(data) {
    const { bin_id, raw_distance_cm, battery_level } = data;
    if (!bin_id) return;

    const bin = memoryStore.getBinById(bin_id);
    if (!bin) return;

    const maxH = 100;
    const distance = Math.max(0, Math.min(maxH, Number(raw_distance_cm) || 20));
    const fillPercentage = Math.round(((maxH - distance) / maxH) * 100);
    const currentVolumeLiter = Math.round((fillPercentage / 100) * bin.capacity_liter * 10) / 10;

    let newStatus = 'AMAN';
    if (fillPercentage >= 90) newStatus = 'KRITIS';
    else if (fillPercentage >= 80) newStatus = 'PERLU_DIPANTAU';

    const updatedBin = memoryStore.updateBin(bin_id, {
      raw_distance_cm: distance,
      fill_percentage: fillPercentage,
      current_volume_liter: currentVolumeLiter,
      status: newStatus,
      battery_level: battery_level !== undefined ? battery_level : bin.battery_level
    });

    memoryStore.addTelemetryLog({
      bin_id,
      raw_distance_cm: distance,
      fill_percentage: fillPercentage,
      battery_level: updatedBin.battery_level
    });

    webSocketService.broadcast('bin_updated', updatedBin);

    // Auto-task BR-01
    if (fillPercentage >= config.businessRules.autoTaskThreshold) {
      const existingTask = memoryStore.tasks.find(t => t.bin_id === bin_id && t.status !== 'COMPLETED');
      if (!existingTask) {
        const newTask = {
          id: `TSK-${Date.now().toString().slice(-6)}`,
          bin_id,
          driver_id: null,
          driver_name: null,
          status: 'WAITING',
          priority: 'URGENT',
          note: `[Otomatis MQTT BR-01] Kapasitas ${fillPercentage}% melebihi ambang batas 90%.`,
          created_at: new Date().toISOString()
        };
        memoryStore.tasks.push(newTask);
        webSocketService.broadcast('task_created', { task: newTask, bin: updatedBin, urgent: true });
      }
    }
  }

  publishCommand(topic, payload) {
    if (this.isConnected && this.client) {
      this.client.publish(topic, JSON.stringify(payload));
    }
  }
}

const mqttService = new MqttService();
module.exports = mqttService;
