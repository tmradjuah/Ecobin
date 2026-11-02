# RENCANA KERJA OPERASIONAL & MANAJEMEN TUGAS
## SISTEM ECOBIN - UNIVERSITAS ISLAM MADURA (UIM)

*Dokumen Perencanaan Proyek, Jadwal Kerja (Timeline), Matriks RACI, Work Breakdown Structure (WBS), dan Mitigasi Risiko*

---

## 1. Pendahuluan & Sasaran Proyek

Dokumen ini merupakan panduan kerja manajerial dan operasional untuk mengarahkan seluruh tahapan pengembangan sistem **EcoBin** (*Smart Waste Monitoring System*). Proyek ini berfokus pada kolaborasi antara perangkat IoT cerdas, pengemudi armada logistik kebersihan kampus berbasis ponsel pintar (*smartphone*), dan administrator fasilitas kampus.

### 1.1 Sasaran Utama
1. Menghasilkan sistem pemantauan tempat sampah terpadu yang siap diuji coba (*pilot project*) di area kampus Universitas Islam Madura (UIM).
2. Memastikan aplikasi petugas kebersihan (*Driver App*) berbasis **Flutter** dapat beroperasi secara *offline-first* dan bebas dari bentrokan klaim tugas (*zero-collision*).
3. Menyelesaikan seluruh siklus pengembangan dalam jangka waktu **12 minggu** (6 Sprint) dengan kendali mutu terukur.

---

## 2. Struktur Tim & Matriks Tanggung Jawab (RACI Matrix)

Untuk memastikan akuntabilitas setiap tugas, peran tim didefinisikan sebagai berikut:
* **PM (Project Manager / Scrum Master):** Mengontrol jadwal, sumber daya, dan kepatuhan terhadap cetak biru.
* **BE (Backend & IoT Engineer):** Mengembangkan API, broker MQTT, Redis Atomic Lock, dan database cloud.
* **FE-M (Flutter Mobile Engineer):** Mengembangkan Driver App berbasis Flutter, integrasi SQLite lokal, dan background GPS.
* **FE-W (Web Admin Engineer):** Mengembangkan dasbor web pengawasan peta WebGL (*Helicopter View*).
* **QA (Quality Assurance & Tester):** Melakukan pengujian fungsional, uji beban konkurensi, dan uji coba lapangan.

### Matriks RACI (Responsible, Accountable, Consulted, Informed)
| Komponen Pekerjaan | PM | BE | FE-M | FE-W | QA |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Perancangan Skema DB & Arsitektur | **A** | **R** | C | C | I |
| Implementasi Broker MQTT & Telemetri | I | **A/R** | I | I | C |
| Pengembangan Mesin Atomic Lock (BR-02) | I | **A/R** | C | I | C |
| Slicing & Pengembangan Driver App Flutter | I | C | **A/R** | I | C |
| Modul Offline Store-and-Forward (BR-03) | I | C | **A/R** | I | C |
| Pengembangan Dasbor WebGL Administrator | I | C | I | **A/R** | C |
| Pengujian Konkurensi & Skenario Blank Spot | I | C | C | C | **A/R** |
| Deployment & UAT Kampus UIM | **A** | R | R | R | R |

*(Keterangan: R = Responsible, A = Accountable, C = Consulted, I = Informed)*

---

## 3. Jadwal Kerja (Timeline 12 Minggu / 6 Sprint)

Pengembangan menggunakan kerangka kerja **Agile Scrum** dengan siklus sprint 2 mingguan:

```mermaid
gantt
    title Jadwal Pelaksanaan Kerja Sistem EcoBin (12 Minggu)
    dateFormat  YYYY-MM-DD
    section Sprint 1: Setup & Data
    Inisialisasi Proyek & DB Schema     :2026-11-02, 7d
    Seeding Master Data 12 Tong Kampus  :2026-11-09, 7d
    section Sprint 2: Core Services
    Broker MQTT & Telemetri Ingestion   :2026-11-16, 7d
    Atomic Lock Engine & Glitch Filter  :2026-11-23, 7d
    section Sprint 3: Flutter Mobile
    Slicing UI Mockup & Auth State      :2026-11-30, 7d
    Integrasi SQLite & Store-and-Forward:2026-12-07, 7d
    section Sprint 4: Web Admin
    Peta WebGL & Live Fleet Tracking    :2026-12-14, 7d
    Manajemen Master Data & Shift       :2026-12-21, 7d
    section Sprint 5: Testing & QA
    Simulator IoT & Uji Beban Mutex     :2026-12-28, 7d
    Uji Coba Lapangan Blank Spot UIM    :2027-01-04, 7d
    section Sprint 6: Rilis & UAT
    Deployment Cloud Server             :2027-01-11, 7d
    UAT Kampus & Serah Terima Panduan   :2027-01-18, 7d
```

---

## 4. Struktur Rincian Kerja (Work Breakdown Structure - WBS)

### Sprint 1: Inisialisasi Proyek & Basis Data (Minggu 1 - 2)
* **WBS 1.1:** Setup struktur workspace `ecobin_driver/`, `server/`, `web_admin/`, dan `simulator/`.
* **WBS 1.2:** Pembuatan skema PostgreSQL untuk tabel `Users`, `Smart_Bins`, `Tasks`, `Telemetry_Logs`, dan `Fleet_Locations`.
* **WBS 1.3:** Seeding data 12 tempat sampah kampus UIM (Kantin Barat, Gedung A Lt. 1, Gedung B Perpustakaan, Rektorat TB-04, dll.).
* **WBS 1.4:** Konfigurasi lingkungan dev lokal (Docker Compose: PostgreSQL, Redis, Mosquitto).

### Sprint 2: Backend Core, MQTT Ingestion & Aturan Bisnis (Minggu 3 - 4)
* **WBS 2.1:** Implementasi ingestion telemetri MQTT (topic `ecobin/telemetry`), konversi raw distance HC-SR04 ke % kepenuhan.
* **WBS 2.2:** Implementasi Aturan **BR-01**: Pemicu otomatis pembuatan task prioritas tinggi jika kepenuhan $\ge 90\%$.
* **WBS 2.3:** Implementasi Aturan **BR-02**: Mesin *Atomic Lock* berbasis Redis Mutex untuk mencegah perebutan tugas antar petugas.
* **WBS 2.4:** Implementasi Aturan **BR-Track-01 & 02**: Validasi status shift aktif untuk izin transmisi GPS dan penapisan lonjakan koordinat palsu (*glitch filter*).
* **WBS 2.5:** Endpoint sinkronisasi burst upload data luring dengan aturan **BR-03** (*Last-Writer-Wins* / LWW).

### Sprint 3: Aplikasi Petugas Kebersihan / Driver App (Minggu 5 - 6)
* **WBS 3.1:** Slicing UI Splash Screen & Login Petugas (sesuai aset desain).
* **WBS 3.2:** Slicing Beranda Pemantauan: KPI Card (12 Total, 3 Perlu Aksi, 9 Aman), kartu daftar prioritas tong kritis.
* **WBS 3.3:** Slicing Detail Tong TB-04: Visual kubus level 96%, detail volume 115/120L, tombol konfirmasi pengosongan.
* **WBS 3.4:** Slicing Layar Penjemputan & Pencegahan Bentrokan (tampilan interaktif kartu tugas terkunci vs bisa diambil).
* **WBS 3.5:** Layar Profil & Shift Petugas: Tombol Mulai/Selesai Shift pemicu pelacakan GPS latar belakang.
* **WBS 3.6:** Mesin SQLite Lokal (*Store-and-Forward*): Menyimpan log aksi dan koordinat saat koneksi hilang, serta auto-sync saat online.

### Sprint 4: Dasbor Web Administrator (Minggu 7 - 8)
* **WBS 4.1:** Setup antarmuka Dasbor Web Admin dengan tema modern dark/light.
* **WBS 4.2:** Integrasi peta kampus interaktif (WebGL Map): Marker statis tong sampah berkode warna (Merah = Kritis, Hijau = Aman).
* **WBS 4.3:** Marker dinamis armada petugas bergerak dengan interpolasi pergerakan halus (*smooth tracking*).
* **WBS 4.4:** Tooltip detail petugas (persentase baterai ponsel, kecepatan, dan tugas tujuan).
* **WBS 4.5:** Modul CRUD manajemen data tempat sampah, pendaftaran akun petugas, dan penjadwalan shift kerja.

### Sprint 5: Simulator IoT, Uji Konkurensi & Uji Ketahanan (Minggu 9 - 10)
* **WBS 5.1:** Pembuatan simulator telemetri IoT (menghasilkan variasi data jarak HC-SR04 secara dinamis untuk 12 tong virtual).
* **WBS 5.2:** Stress-test konkurensi: Menembakkan 50 permintaan klaim tugas paralel untuk memvalidasi keandalan *Atomic Lock* (100% nirkonflik).
* **WBS 5.3:** Uji skenario area *blank spot*: Menguji pemutusan koneksi internet secara tiba-tiba pada ponsel petugas dan memeriksa konsistensi sinkronisasi *burst upload*.

### Sprint 6: Rilis Percontohan, UAT & Serah Terima (Minggu 11 - 12)
* **WBS 6.1:** Deployment backend, database, dan broker MQTT ke server cloud/kampus.
* **WBS 6.2:** Build paket rilis APK Flutter untuk perangkat Android petugas kebersihan kampus.
* **WBS 6.3:** Uji coba lapangan (*Pilot Project UAT*) di area Gedung Rektorat, Kantin Barat, dan Gedung A UIM.
* **WBS 6.4:** Penyusunan buku panduan operasional pengguna (*User Manual Book*) dan penandatanganan Berita Acara UAT.

---

## 5. Rencana Manajemen Risiko & Mitigasi

| ID Risiko | Deskripsi Potensi Risiko | Tingkat Dampak | Probabilitas | Rencana Mitigasi Konkret |
| :--- | :--- | :---: | :---: | :--- |
| **RSK-01** | Gangguan sinyal internet di basement/koridor kampus (*blank spot*). | **Tinggi** | Tinggi | Menerapkan arsitektur *Store-and-Forward* dengan SQLite lokal; semua aksi dicatat lokal dan diunggah saat sinyal pulih (**BR-03**). |
| **RSK-02** | Perebutan tugas pengosongan oleh dua petugas pada detik yang sama (*race condition*). | **Tinggi** | Sedang | Menerapkan *Atomic Lock* berbasis Redis Mutex di backend dengan status penguncian instan (**BR-02**). |
| **RSK-03** | Baterai smartphone petugas cepat habis akibat transmisi GPS terus-menerus. | **Sedang** | Tinggi | Menurunkan interval ping GPS secara adaptif saat petugas terdeteksi tidak bergerak (*idle*) lebih dari 5 menit. |
| **RSK-04** | Data sensor ultrasonik melonjak akibat pantulan atau tumpukan sampah tidak rata. | **Sedang** | Sedang | Menerapkan filter *Moving Average* (rata-rata 5 pembacaan terakhir) sebelum data dikirim ke cloud. |
| **RSK-05** | Pelacakan GPS melanggar privasi petugas di luar jam kerja. | **Tinggi** | Rendah | Mengunci aktivasi modul GPS hanya saat petugas menekan tombol "Mulai Shift" dan otomatis nonaktif saat "Selesai Shift" (**BR-Track-01**). |

---

## 6. Protokol Evaluasi & Kontrol Kualitas
1. **Daily Standup Meeting (15 Menit):** Membahas pekerjaan kemarin, target hari ini, dan kendala teknis (*blockers*).
2. **Sprint Review & Demo (Akhir Sprint):** Mendemonstrasikan fitur berjalan kepada pemangku kepentingan.
3. **Sprint Retrospective:** Evaluasi proses kerja tim guna perbaikan pada sprint berikutnya.
