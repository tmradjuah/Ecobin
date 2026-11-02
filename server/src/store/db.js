let Pool = null;
try {
  const pg = require('pg');
  Pool = pg.Pool;
} catch (e) {
  // pg belum diinstall
}
const config = require('../config/config');
const memoryStore = require('./memory_store');

let pool = null;
let isPostgresConnected = false;

if (Pool) {
  try {
    pool = new Pool({
      host: config.db.host,
      port: config.db.port,
      database: config.db.database,
      user: config.db.user,
      password: config.db.password,
      connectionTimeoutMillis: 3000,
    });

    pool.connect((err, client, release) => {
      if (err) {
        console.log('ℹ️  PostgreSQL belum aktif / tidak terdeteksi. Server beralih menggunakan High-Fidelity Reactive Memory Store.');
        isPostgresConnected = false;
      } else {
        console.log('✅ Berhasil terhubung ke PostgreSQL database (ecobin_db)!');
        isPostgresConnected = true;
        release();
      }
    });
  } catch (e) {
    console.log('ℹ️  PostgreSQL pool error, menggunakan Memory Store.');
    isPostgresConnected = false;
  }
} else {
  console.log('ℹ️  Modul pg belum terpasang. Server berjalan dengan Reactive Memory Store.');
}

module.exports = {
  pool,
  isPostgresConnected: () => isPostgresConnected,
  query: async (text, params) => {
    if (isPostgresConnected && pool) {
      return pool.query(text, params);
    }
    // Return empty / simulated query result
    return { rows: [], rowCount: 0 };
  }
};
