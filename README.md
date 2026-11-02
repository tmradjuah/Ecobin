# EKOSISTEM ECOBIN: SMART WASTE MONITORING SYSTEM
## Universitas Islam Madura (UIM)

*Platform Terpadu Pengawasan Fasilitas dan Persampahan Berbasis IoT, Atomic Lock Mutex, & Mobile Logistik Kampus*

---

## 📁 Struktur Repositori & Workspace

```text
BIN/
├── Asset/                             # Desain UI/UX Mockup Resolusi Tinggi
│   ├── EcoBin - Splash Screen.png
│   ├── EcoBin - Masuk Petugas.png
│   ├── EcoBin - Beranda Pemantauan.png
│   ├── Detail Tong Sampah TB-04.png
│   ├── EcoBin - Penjemputan & Pencegahan Bentrokan.png
│   └── EcoBin - Profil Petugas.png
├── database/                          # Skema & Seeding Basis Data
│   ├── schema.sql                     # Skema PostgreSQL DDL (users, smart_bins, tasks, dll.)
│   └── seed.sql                       # Seeding 12 Tong Kampus UIM, akun Budi & Ahmad
├── mosquitto/                         # Konfigurasi MQTT Broker
│   └── config/mosquitto.conf
├── server/                            # Backend Core API & WebSocket Server
│   ├── src/
│   │   ├── index.js                   # Server utama (Express + WS + MQTT)
│   │   ├── standalone_server.js       # Zero-dependency server (langsung jalan tanpa npm install)
│   │   ├── config/config.js           # Konfigurasi port, DB, aturan bisnis
│   │   ├── data/initial_data.js       # Master data 12 tong kampus & petugas
│   │   ├── store/memory_store.js      # Reactive in-memory store
│   │   ├── store/db.js                # PostgreSQL connection pool
│   │   ├── services/
│   │   │   ├── atomic_lock_service.js # Mesin Atomic Lock Anti-Bentrokan (BR-02)
│   │   │   ├── glitch_filter.js       # Penapis GPS palsu > 80 km/h (BR-Track-02)
│   │   │   ├── sync_service.js        # Store-and-Forward LWW Offline Sync (BR-03)
│   │   │   ├── websocket_service.js   # Real-time WebSocket broadcaster
│   │   │   └── mqtt_service.js        # MQTT telemetri subscriber
│   │   └── routes/                    # bins, tasks, tracking, sync, auth
│   └── tests/api_test.js              # Script pengujian otomatis
├── simulator/                         # IoT Sensor & Concurrency Simulator
│   ├── iot_simulator.js               # Simulasi telemetri 12 tong & tes bentrokan race condition
│   └── package.json
├── docker-compose.yml                 # Multi-container: PostgreSQL 16, Redis 7, Mosquitto 2.0
├── PANDUAN_EKSEKUSI_SPRINT1.md        # Panduan teknis lengkap eksekusi Sprint 1
├── rencana_kerja_ecobin.md            # Rencana WBS, RACI, dan Timeline 12 Minggu
├── rencana_pengembangan_ecobin.md     # Arsitektur sistem, skema data, aturan bisnis
└── spesifikasi_sistem_terpadu_ecobin.md # Spesifikasi fungsional & non-fungsional
```

---

## 🚀 Memulai Cepat (Quick Start)

### 1. Jalankan Server Backend
```powershell
node server/src/standalone_server.js
```
Akses API di peramban / Postman:
- **Health Check & Metrik Kampus:** `http://localhost:5000/health`
- **Daftar 12 Smart Bins Kampus UIM:** `http://localhost:5000/api/bins`
- **Detail Tong TB-04 (Rektorat 96%):** `http://localhost:5000/api/bins/TS-004`
- **Daftar Tugas Petugas:** `http://localhost:5000/api/tasks`

### 2. Jalankan Simulator IoT & Uji Bentrokan Tugas (Atomic Lock)
Buka terminal baru:
```powershell
node simulator/iot_simulator.js
```
Simulator akan mengirimkan telemetri jarak ke 12 tong dan menembakkan 10 klaim paralel untuk memvalidasi proteksi **Atomic Lock (BR-02)**.

### 3. Jalankan Lingkungan Docker (Opsional)
```powershell
docker compose up -d
```
Untuk mengaktifkan instance PostgreSQL 16, Redis 7, dan Mosquitto MQTT broker.
