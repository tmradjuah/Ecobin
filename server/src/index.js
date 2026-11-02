const http = require('http');
const express = require('express');
const cors = require('cors');
const config = require('./config/config');
const webSocketService = require('./services/websocket_service');
const mqttService = require('./services/mqtt_service');
const db = require('./store/db');
const atomicLockService = require('./services/atomic_lock_service');
const memoryStore = require('./store/memory_store');

// Route modules
const binsRoutes = require('./routes/bins_routes');
const tasksRoutes = require('./routes/tasks_routes');
const trackingRoutes = require('./routes/tracking_routes');
const syncRoutes = require('./routes/sync_routes');
const authRoutes = require('./routes/auth_routes');

const app = express();
const server = http.createServer(app);

// Middlewares
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Request Logger sederhana
app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const duration = Date.now() - start;
    if (req.path !== '/health') {
      console.log(`[${req.method}] ${req.path} -> ${res.statusCode} (${duration}ms)`);
    }
  });
  next();
});

// Initialize WebSocket & MQTT
webSocketService.init(server);
mqttService.init();

// Root Landing & Diagnostics
app.get('/', (req, res) => {
  res.json({
    project: 'EcoBin - Smart Waste Monitoring System',
    institution: 'Universitas Islam Madura (UIM)',
    version: '1.0.0',
    status: 'ONLINE',
    description: 'REST API, WebSocket Gateway, dan Atomic Lock Engine untuk Driver Mobile App & Web Admin Dashboard',
    endpoints: {
      health: '/health',
      smart_bins: '/api/bins',
      smart_bin_detail_sample: '/api/bins/TS-004',
      tasks: '/api/tasks',
      fleet_locations: '/api/tracking/fleet',
      offline_sync: '/api/sync/burst-upload',
      websocket_stream: `ws://localhost:${config.port}/ws`
    }
  });
});

app.get('/health', (req, res) => {
  const kpi = memoryStore.getBinsKPI();
  res.json({
    status: 'OK',
    uptime_seconds: Math.floor(process.uptime()),
    timestamp: new Date().toISOString(),
    services: {
      server_port: config.port,
      database: db.isPostgresConnected() ? 'CONNECTED_POSTGRES' : 'FALLBACK_MEMORY_STORE',
      atomic_lock_engine: atomicLockService.isRedisConnected ? 'CONNECTED_REDIS' : 'FALLBACK_NATIVE_MUTEX',
      mqtt_broker: mqttService.isConnected ? 'CONNECTED_MOSQUITTO' : 'OFFLINE_RETRYING',
      websocket_clients: webSocketService.clients.size
    },
    campus_stats: {
      total_bins: kpi.total,
      need_action: kpi.needAction,
      safe_bins: kpi.safe
    }
  });
});

// Mount Routes
app.use('/api/bins', binsRoutes);
app.use('/api/tasks', tasksRoutes);
app.use('/api/tracking', trackingRoutes);
app.use('/api/sync', syncRoutes);
app.use('/api/auth', authRoutes);

// Error Handler
app.use((err, req, res, next) => {
  console.error('Unhandled Server Error:', err);
  res.status(500).json({
    success: false,
    message: 'Terjadi kesalahan internal pada server.',
    error: err.message
  });
});

// Start Server
server.listen(config.port, () => {
  console.log(`
====================================================================
🚀 ECOBIN BACKEND SERVER BERJALAN DENGAN SUKSES!
🏛️  Kampus: Universitas Islam Madura (UIM)
🌐 REST API URL     : http://localhost:${config.port}
🔌 WebSocket Stream : ws://localhost:${config.port}/ws
📊 Health Check     : http://localhost:${config.port}/health
📋 12 Smart Bins    : http://localhost:${config.port}/api/bins
====================================================================
`);
});

module.exports = { app, server };
