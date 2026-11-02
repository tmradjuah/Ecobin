require('dotenv').config();

module.exports = {
  port: parseInt(process.env.PORT, 10) || 5000,
  env: process.env.NODE_ENV || 'development',
  
  db: {
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT, 10) || 5432,
    database: process.env.DB_NAME || 'ecobin_db',
    user: process.env.DB_USER || 'ecobin_admin',
    password: process.env.DB_PASS || 'ecobin_secret_pass',
  },

  redis: {
    host: process.env.REDIS_HOST || 'localhost',
    port: parseInt(process.env.REDIS_PORT, 10) || 6379,
  },

  mqtt: {
    brokerUrl: process.env.MQTT_BROKER_URL || 'mqtt://localhost:1883',
    telemetryTopic: process.env.MQTT_TELEMETRY_TOPIC || 'ecobin/telemetry',
    commandTopic: process.env.MQTT_COMMAND_TOPIC || 'ecobin/commands',
  },

  businessRules: {
    autoTaskThreshold: parseInt(process.env.BR01_AUTO_TASK_THRESHOLD, 10) || 90, // %
    lockExpirationSeconds: parseInt(process.env.BR02_LOCK_EXPIRATION_SECONDS, 10) || 1800, // 30 minutes
    maxPhysicalSpeedKmh: parseInt(process.env.BR_TRACK02_MAX_SPEED_KMH, 10) || 80, // km/h
  }
};
