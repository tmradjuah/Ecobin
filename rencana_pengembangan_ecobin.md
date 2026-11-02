# RENCANA PENGEMBANGAN SISTEM (SOFTWARE DEVELOPMENT PLAN)
## EKOSISTEM ECOBIN: SMART WASTE MONITORING
*Platform Manajemen Fasilitas dan Persampahan Terpadu Berbasis IoT, Edge AI, & Mobile Logistik*
*Universitas Islam Madura (UIM)*

---

## 1. Visi Teknis & Arsitektur Ekosistem

Sistem **EcoBin** dirancang untuk menghubungkan tiga pilar utama secara harmonis:
1. **Perangkat Keras IoT**: Node mikrokontroler tempat sampah cerdas yang mengirimkan telemetri jarak ultrasonik via MQTT.
2. **Aplikasi Lapangan (Driver App)**: Dibangun menggunakan framework **Flutter** untuk petugas kebersihan kampus dengan kemampuan *offline-first* dan *live tracking* GPS.
3. **Pusat Kendali (Admin Web Dashboard)**: Platform web berbasis peta interaktif WebGL (*Helicopter View*) untuk pengawasan armada dan analisis kapasitas tempat sampah secara seketika.

```mermaid
flowchart TD
    subgraph IOT_LAYER [Lapisan IoT Fisik]
        ESP["ESP32 + HC-SR04<br/>(12 Titik Kampus UIM)"]
    end

    subgraph INGESTION_LAYER [Lapisan Komunikasi & Gateway]
        BROKER["MQTT Broker<br/>(Mosquitto / EMQX)"]
        GATEWAY["API Gateway & WebSocket Server<br/>(Node.js TypeScript)"]
        MUTEX[("Redis Mutex<br/>Atomic Lock Engine")]
    end

    subgraph STORAGE_LAYER [Lapisan Basis Data]
        POSTGRES[("PostgreSQL Cloud Database<br/>Master Data, Logs, Tasks")]
    end

    subgraph CLIENT_LAYER [Lapisan Aplikasi Klien]
        FLUTTER["📱 Driver Mobile App (Flutter)<br/>• UI Kontras Tinggi<br/>• SQLite Offline Store<br/>• Background GPS Tracker"]
        ADMIN["💻 Admin WebGL Dashboard<br/>• Live Fleet Tracking Map<br/>• Status 12 Tong Kampus<br/>• Laporan & Analitik"]
    end

    ESP -->|Topic: ecobin/telemetry| BROKER
    BROKER --> GATEWAY
    GATEWAY <--> MUTEX
    GATEWAY <--> POSTGRES
    GATEWAY <-->|REST & WebSocket| FLUTTER
    GATEWAY <-->|WebSocket Stream| ADMIN
```

---

## 2. Rencana Arsitektur Driver Mobile App (Flutter)

Aplikasi petugas kebersihan dikembangkan menggunakan **Flutter** (Dart) dengan pertimbangan performa rendering tinggi, kemudahan manipulasi state antarmuka, serta dukungan paket pustaka native yang stabil.

### 2.1 Struktur Direktori Proyek (`ecobin_driver/`)
```text
ecobin_driver/
├── android/
├── ios/
├── lib/
│   ├── main.dart                      # Entry point, routing, & providers
│   ├── config/
│   │   ├── app_constants.dart         # URL endpoint, MQTT topics, batas kapasitas 90%
│   │   └── app_theme.dart             # Palet hijau zamrud, dark theme, kontras tinggi
│   ├── models/
│   │   ├── bin_model.dart             # Model 12 Smart Bins kampus
│   │   ├── task_model.dart            # Model Task & status Atomic Lock
│   │   ├── user_model.dart            # Model Petugas (Budi Santoso) & shift
│   │   └── sync_queue_item.dart       # Model antrean luring
│   ├── screens/
│   │   ├── splash_screen.dart         # [Asset/EcoBin - Splash Screen.png]
│   │   ├── login_screen.dart          # [Asset/EcoBin - Masuk Petugas.png]
│   │   ├── home_screen.dart           # [Asset/EcoBin - Beranda Pemantauan.png]
│   │   ├── bin_detail_screen.dart     # [Asset/Detail Tong Sampah TB-04.png]
│   │   ├── task_lock_screen.dart      # [Asset/EcoBin - Penjemputan & Pencegahan Bentrokan.png]
│   │   └── profile_screen.dart        # [Asset/EcoBin - Profil Petugas.png]
│   ├── services/
│   │   ├── api_service.dart           # HTTP Client untuk REST API
│   │   ├── websocket_service.dart     # Live broadcast listener
│   │   ├── local_db_service.dart      # SQLite helper (Store-and-Forward)
│   │   ├── location_service.dart      # Background GPS & glitch filter
│   │   └── sync_manager.dart          # Burst upload saat sinyal online pulih
│   ├── providers/
│   │   ├── auth_provider.dart         # Sesi login & status shift kerja
│   │   ├── bin_provider.dart          # State daftar 12 tong & status kapasitas
│   │   ├── task_provider.dart         # State klaim tugas & Atomic Lock
│   │   └── connectivity_provider.dart # Indikator Online/Offline
│   └── widgets/
│       ├── kpi_card_widget.dart       # Kartu metrik (Total 12, Aksi 3, Aman 9)
│       ├── bin_card_widget.dart       # Kartu tong sampah prioritas
│       ├── capacity_cube_widget.dart  # Visualizer kubus merah volume 96%
│       └── lock_badge_widget.dart     # Badge "Sudah Diambil • Ahmad Fauzi"
└── pubspec.yaml                       # Dependensi pustaka
```

### 2.2 Dependensi Utama Flutter (`pubspec.yaml`)
* **State Management:** `provider` atau `flutter_bloc` (manajemen status reaktif).
* **Penyimpanan Lokal:** `sqflite` + `path_provider` (basis data lokal SQLite untuk *Store-and-Forward* luring).
* **Geolokasi & GPS:** `geolocator` (pembacaan koordinat GPS, heading, dan speed).
* **Layanan Latar Belakang:** `flutter_background_service` (memancarkan GPS saat layar terkunci selama *shift* aktif).
* **Jaringan & Komunikasi:** `http`, `web_socket_channel`, `connectivity_plus` (deteksi koneksi internet).
* **Desain UI:** `google_fonts` (Plus Jakarta Sans / Outfit), `flutter_svg`, `intl`.

---

## 3. Strategi Implementasi Aturan Bisnis Kritis

### 3.1 Aturan BR-01: Ambang Batas Penugasan Otomatis ($V \ge 90\%$)
* Sensor ultrasonik mengukur jarak pantulan $d$ (cm) ke tumpukan sampah.
* Persentase kepenuhan dihitung dengan rumus:
  $$V = \left( \frac{H_{\text{maksimal}} - d}{H_{\text{maksimal}}} \right) \times 100\%$$
* Jika $V \ge 90\%$, backend secara otomatis membuat rekaman tugas baru pada tabel `Tasks` dengan status `Menunggu` dan memancarkan notifikasi prioritas tinggi ke seluruh ponsel petugas melalui WebSocket.

### 3.2 Aturan BR-02: Mesin Database Atomic Lock (Pencegahan Bentrokan)
* Menghindari insiden di mana dua petugas (misal: Budi Santoso dan Ahmad Fauzi) sama-sama menuju ke tempat sampah yang sama.
* Mekanisme alur kerja:
  1. Petugas mengklik tombol **"Ambil Tugas"** di aplikasi Flutter.
  2. Aplikasi mengirimkan permintaan `POST /api/tasks/:id/claim` membawa `ID_Petugas` dan cap waktu.
  3. Server mengeksekusi operasi atomik Redis:
     ```redis
     SET lock:task:TS-002 "PTG-02" NX EX 1800
     ```
  4. Jika kunci berhasil diperoleh (`OK`), database mengubah status tugas menjadi `Dikunci`, dan server menyiarkan event `task_locked` ke semua aplikasi petugas lain.
  5. Pada ponsel petugas lain, tombol tugas berubah menjadi warna abu-abu dinonaktifkan dengan tulisan: *"Sudah Diambil • Ahmad Fauzi (Terkunci sejak 10:15 WIB)"*.
  6. Jika petugas lain mencoba mengklaim secara bersamaan pada fraksi milidetik yang sama, server mengembalikan status `HTTP 409 Conflict`, mencegah duplikasi kerja.

### 3.3 Aturan BR-03: Arsitektur Offline-First (Store-and-Forward & LWW)
* Saat petugas berada di area *blank spot* (misal: ruang bawah tanah atau lorong tebal), aplikasi mendeteksi putusnya jaringan via `connectivity_plus`.
* Konfirmasi penyelesaian tugas dan titik jejak GPS disimpan ke dalam tabel SQLite lokal `Sync_Queue`.
* Begitu koneksi internet tersambung kembali, layanan `SyncManager` secara otomatis melakukan *burst upload* ke endpoint `/api/sync/burst-upload`.
* Resolusi konflik menerapkan logika **Last-Writer-Wins (LWW)** berdasarkan cap waktu perangkat asli (*device hardware timestamp*).

### 3.4 Aturan BR-Track-01 & BR-Track-02: Privasi & Penapisan GPS
* **Privasi (BR-Track-01):** Transmisi data GPS hanya diizinkan aktif saat atribut `Status_Shift` bernilai `Aktif`. Saat petugas menekan "Akhiri Shift" atau keluar dari akun, layanan pelacakan latar belakang dimatikan secara absolut.
* **Filter Glitch (BR-Track-02):** Backend memverifikasi selisih jarak $\Delta s$ dan selisih waktu $\Delta t$. Jika kecepatan fisik terhitung $\frac{\Delta s}{\Delta t} > 80 \text{ km/jam}$ (secara fisik tidak mungkin untuk operasional kebersihan di kampus), data koordinat tersebut dibuang agar marker peta admin tidak melompat.

---

## 4. Pemetaan Desain Antarmuka ke Widget Flutter

| Berkas Desain Mockup di Folder `Asset/` | Nama Layar Flutter | Komponen & Fitur Kunci |
| :--- | :--- | :--- |
| **[EcoBin - Splash Screen.png](file:///c:/Users/Tamara/Documents/BIN/Asset/EcoBin%20-%20Splash%20Screen.png)** | `SplashScreen` | Logo wadah & daun hijau, branding Universitas Islam Madura, animasi progress bar memuat. |
| **[EcoBin - Masuk Petugas.png](file:///c:/Users/Tamara/Documents/BIN/Asset/EcoBin%20-%20Masuk%20Petugas.png)** | `LoginScreen` | Form input email petugas, password toggle visibility, notifikasi biometrik, tombol masuk hijau zamrud. |
| **[EcoBin - Beranda Pemantauan.png](file:///c:/Users/Tamara/Documents/BIN/Asset/EcoBin%20-%20Beranda%20Pemantauan.png)** | `HomeScreen` | Kartu metrik KPI (12 Total, 3 Perlu Aksi, 9 Aman), kartu motivasi Budi Santoso, daftar antrean prioritas pengosongan. |
| **[Detail Tong Sampah TB-04.png](file:///c:/Users/Tamara/Documents/BIN/Asset/Detail%20Tong%20Sampah%20TB-04.png)** | `BinDetailScreen` | Kartu alert kritis merah, visualisasi kubus terisi 96% (115/120 L), jam deteksi, tombol "Lapor Rusak" & "Konfirmasi Pengosongan". |
| **[EcoBin - Penjemputan & Pencegahan Bentrokan.png](file:///c:/Users/Tamara/Documents/BIN/Asset/EcoBin%20-%20Penjemputan%20%26%20Pencegahan%20Bentrokan.png)** | `TaskLockScreen` | Tab filter tugas, status kartu terbuka vs terkunci oleh Ahmad Fauzi (Atomic Lock), info box mekanisme lock. |
| **[EcoBin - Profil Petugas.png](file:///c:/Users/Tamara/Documents/BIN/Asset/EcoBin%20-%20Profil%20Petugas.png)** | `ProfileScreen` | Kartu profil Budi Santoso, badge "Aktif Bekerja", jadwal shift pagi (06:00 - 14:00), toggle GPS background, tombol keluar. |

---

## 5. Rencana Basis Data & Skema Hibrida

### 5.1 Cloud Database (PostgreSQL)
* `users`: `id`, `name`, `role` (admin/driver/citizen), `email`, `password_hash`, `shift_status`, `points`.
* `smart_bins`: `id` (e.g. TS-001 s/d TS-012), `name`, `building`, `latitude`, `longitude`, `capacity_liter`, `fill_percentage`, `category`, `updated_at`.
* `tasks`: `id`, `bin_id`, `driver_id`, `status` (`WAITING`, `LOCKED`, `COMPLETED`), `locked_at`, `completed_at`, `priority`.
* `telemetry_logs`: `id`, `bin_id`, `raw_distance_cm`, `fill_percentage`, `created_at`.
* `fleet_locations`: `id`, `driver_id`, `latitude`, `longitude`, `heading`, `speed_kmh`, `battery_level`, `created_at`.

### 5.2 Local Database Driver App (SQLite)
* `local_tasks`: Salinan lokal tugas untuk akses instan tanpa jeda jaringan.
* `sync_queue`: `id`, `action_type` (`CLAIM_TASK`, `COMPLETE_TASK`, `BREADCRUMB_GPS`), `payload_json`, `created_at`, `sync_status`.

---

## 6. Rencana Pengujian Sistem (QA Strategy)

1. **Uji Fungsional Unit & Widget:** Memverifikasi seluruh widget Flutter dapat merender data status tong dan tugas secara akurat.
2. **Uji Konkurensi Mutex (Simulasi Race Condition):** Menjalankan skrip otomatis yang mengirim 20 permintaan klaim paralel terhadap tempat sampah `TS-002` untuk memastikan server hanya menerima tepat 1 petugas dan menolak 19 lainnya dengan status `Locked`.
3. **Uji Lapangan Mode Offline:** Mematikan paket data/Wi-Fi ponsel saat petugas melakukan aksi pengosongan tong `TS-004`, lalu menyalakan kembali sinyal untuk memvalidasi *burst upload* ke server cloud.

---

## 7. Langkah Awal Eksekusi Pengembangan

Tahapan yang akan dijalankan berikutnya:
1. Pembuatan kode proyek Flutter di folder `ecobin_driver/` mencakup seluruh struktur layar (`screens/`), model (`models/`), dan tema warna (`app_theme.dart`).
2. Pembuatan layanan mock backend lokal untuk menyediakan REST API & WebSocket bagi 12 tempat sampah kampus UIM.
