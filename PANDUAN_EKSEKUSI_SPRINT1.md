# PANDUAN EKSEKUSI SPRINT 1: BACKEND, BASIS DATA & CORE ENGINE
## SISTEM ECOBIN - UNIVERSITAS ISLAM MADURA (UIM)

Dokumen ini mendokumentasikan hasil implementasi dan panduan pengoperasian untuk **Sprint 1 (Minggu 1-2): Inisialisasi Proyek, Skema Basis Data, Seeding 12 Tong Kampus UIM, Lingkungan Docker, dan Backend Core Services**.

---

## 1. Ringkasan Modul yang Telah Selesai Dibangun

| Komponen | Lokasi Berkas | Deskripsi & Aturan Bisnis |
| :--- | :--- | :--- |
| **Skema Basis Data (DDL)** | [`database/schema.sql`](file:///c:/Users/Tamara/Documents/BIN/database/schema.sql) | DDL PostgreSQL lengkap untuk tabel `users`, `smart_bins`, `tasks`, `telemetry_logs`, `fleet_locations`, dan `sync_audit_logs`. |
| **Seeding Master Data** | [`database/seed.sql`](file:///c:/Users/Tamara/Documents/BIN/database/seed.sql) | 12 Tempat Sampah Kampus UIM (Kantin Barat, Gedung A, Rektorat TB-04 96%, dll.), akun Petugas Budi Santoso (`PTG-01`) & Ahmad Fauzi (`PTG-02`). |
| **Lingkungan Dev Docker** | [`docker-compose.yml`](file:///c:/Users/Tamara/Documents/BIN/docker-compose.yml) | Konfigurasi multi-container: PostgreSQL 16, Redis 7 (Atomic Lock Mutex), dan Eclipse Mosquitto MQTT 2.0. |
| **Konfigurasi MQTT** | [`mosquitto/config/mosquitto.conf`](file:///c:/Users/Tamara/Documents/BIN/mosquitto/config/mosquitto.conf) | Konfigurasi broker MQTT (Port 1883 & WebSocket 9001). |
| **Backend Core Server** | [`server/src/index.js`](file:///c:/Users/Tamara/Documents/BIN/server/src/index.js) | Server Express + HTTP + WebSocket + PostgreSQL + Redis + MQTT. |
| **Zero-Dependency Runner** | [`server/src/standalone_server.js`](file:///c:/Users/Tamara/Documents/BIN/server/src/standalone_server.js) | Server mandiri berbasis pustaka native Node.js, **dapat langsung dijalankan seketika tanpa perlu `npm install`**. |
| **Mesin Atomic Lock (BR-02)** | [`server/src/services/atomic_lock_service.js`](file:///c:/Users/Tamara/Documents/BIN/server/src/services/atomic_lock_service.js) | Mencegah perebutan tugas antar petugas secara atomik (Redis Mutex / In-Memory Lock). Mengembalikan `HTTP 409 Conflict`. |
| **Offline Sync LWW (BR-03)** | [`server/src/services/sync_service.js`](file:///c:/Users/Tamara/Documents/BIN/server/src/services/sync_service.js) | Mesin *Store-and-Forward* resolusi *Last-Writer-Wins* untuk memproses *burst upload* saat pulih dari *blank spot*. |
| **Glitch Filter GPS (BR-Track-02)** | [`server/src/services/glitch_filter.js`](file:///c:/Users/Tamara/Documents/BIN/server/src/services/glitch_filter.js) | Penapisan Haversine & kecepatan fisik $\frac{\Delta s}{\Delta t} > 80 \text{ km/jam}$ untuk menganulir lonjakan koordinat palsu. |
| **Privasi GPS (BR-Track-01)** | [`server/src/routes/tracking_routes.js`](file:///c:/Users/Tamara/Documents/BIN/server/src/routes/tracking_routes.js) | Menolak transmisi GPS (`HTTP 403`) jika status shift petugas tidak bernilai `AKTIF`. |
| **IoT & Race Simulator** | [`simulator/iot_simulator.js`](file:///c:/Users/Tamara/Documents/BIN/simulator/iot_simulator.js) | Generator telemetri ultrasonik 12 tong kampus dan uji beban 10 klaim paralel untuk validasi Atomic Lock. |

---

## 2. Cara Menjalankan Sistem

### Opsi A: Menjalankan Server Seketika (Zero-Dependency Mode)
Server ini menggunakan modul bawaan Node.js sehingga dapat langsung dijalankan tanpa perlu menunggu instalasi paket:

```powershell
node server/src/standalone_server.js
```
*Output yang muncul:*
```text
====================================================================
🚀 ECOBIN STANDALONE SERVER BERJALAN (ZERO DEPENDENCY)!
🏛️  Kampus: Universitas Islam Madura (UIM)
🌐 REST API URL   : http://localhost:5000
📊 Health Check   : http://localhost:5000/health
📋 12 Smart Bins  : http://localhost:5000/api/bins
⚡ Atomic Lock    : Siap & Terproteksi (BR-02)
📡 Offline Sync   : Siap (Store-and-Forward LWW BR-03)
====================================================================
```

### Opsi B: Menjalankan Simulator IoT & Uji Konkurensi
Setelah server berjalan di latar belakang atau di jendela terminal terpisah, jalankan simulator:

```powershell
node simulator/iot_simulator.js
```

Simulator akan:
1. Mengirimkan telemetri jarak HC-SR04 untuk seluruh 12 tempat sampah kampus UIM.
2. Menembakkan 10 permintaan klaim tugas paralel secara bersamaan ke tempat sampah Rektorat TB-04 untuk menguji mesin **Atomic Lock (BR-02)**.
3. Memvalidasi bahwa tepat 1 petugas berhasil mengunci tugas dan 9 lainnya ditolak dengan status `HTTP 409 Conflict`.

### Opsi C: Menjalankan Lingkungan Docker (Database PostgreSQL & Redis)
Jika ingin mengaktifkan persistent database di PostgreSQL dan broker Redis/Mosquitto:

```powershell
docker compose up -d
```
*Port yang dialokasikan:*
- PostgreSQL: `5432` (`ecobin_db`, user: `ecobin_admin`, pass: `ecobin_secret_pass`)
- Redis: `6379`
- Mosquitto MQTT: `1883` (TCP) & `9001` (WebSocket)

---

## 3. Katalog Endpoint API Utama

### 3.1 Status Sistem & Ringkasan KPI
* **`GET /health`**
  Mengembalikan status kesehatan server, status koneksi database, dan ringkasan metrik tempat sampah kampus:
  ```json
  {
    "status": "OK",
    "campus_stats": {
      "total_bins": 12,
      "need_action": 3,
      "safe_bins": 9
    }
  }
  ```

### 3.2 Pemantauan 12 Tempat Sampah Cerdas
* **`GET /api/bins`**
  Mengembalikan daftar lengkap 12 tempat sampah cerdas di Kampus UIM beserta status KPI:
  - Total: `12`
  - Perlu Aksi: `3` (TS-001 Kantin Barat 95%, TS-002 Gedung A 92%, TS-004 Rektorat TB-04 96%)
  - Aman / Pantau: `9`

* **`GET /api/bins/TS-004`**
  Detail visual kubus tempat sampah Tong TB-04 (Gedung Rektorat Lt. 1, UIM).
  ```json
  {
    "success": true,
    "data": {
      "id": "TS-004",
      "code_name": "Tong TB-04 (Rektorat)",
      "fill_percentage": 96,
      "current_volume_liter": 115.2,
      "capacity_liter": 120,
      "status": "KRITIS",
      "cube_visualizer": {
        "fill_percentage": 96,
        "is_critical": true,
        "color_hex": "#D32F2F"
      }
    }
  }
  ```

### 3.3 Penugasan & Mesin Atomic Lock (BR-02)
* **`GET /api/tasks?filter=semua&driver_id=PTG-01`**
  Filter yang didukung: `semua`, `bisa_diambil`, `tugas_saya`, `terkunci`.
* **`POST /api/tasks/:id/claim`**
  - **Body:** `{ "driver_id": "PTG-01", "driver_name": "Budi Santoso" }`
  - **Respon Sukses (Klaim Pertama):** `HTTP 200 OK`
  - **Respon Bentrokan (Petugas Lain Mencoba Klaim):**
    ```json
    {
      "success": false,
      "code": "TASK_ALREADY_LOCKED",
      "locked_by": "Budi Santoso",
      "message": "Tugas sedang ditangani oleh Petugas Budi Santoso (PTG-01). Tidak dapat diambil oleh petugas lain."
    }
    ```
    *(Status: `HTTP 409 Conflict`)*

* **`POST /api/tasks/:id/complete`**
  - **Body:** `{ "driver_id": "PTG-01", "note": "Selesai dibersihkan" }`
  - Mengubah status tugas menjadi `COMPLETED`, mereset kapasitas tong menjadi `0%` (`AMAN`), dan melepas kunci mutex.

### 3.4 Sinkronisasi Luring / Store-and-Forward (BR-03)
* **`POST /api/sync/burst-upload`**
  - Menerima kumpulan aksi yang tertahan di SQLite ponsel petugas saat berada di area *blank spot*.
  - Menjalankan resolusi *Last-Writer-Wins* (LWW).

### 3.5 Pelacakan Armada & Privasi GPS (BR-Track-01 & BR-Track-02)
* **`GET /api/tracking/fleet`**
  Menampilkan lokasi geospasial seluruh armada petugas aktif untuk peta *Helicopter View* Admin.
* **`POST /api/tracking/ping`**
  - **Aturan BR-Track-01:** Menolak koordinat dengan `HTTP 403 Forbidden` jika petugas tidak dalam shift aktif.
  - **Aturan BR-Track-02:** Menolak koordinat dengan `HTTP 422 Unprocessable Entity` jika terdeteksi kecepatan fisik $\frac{\Delta s}{\Delta t} > 80 \text{ km/jam}$.
