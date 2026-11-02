# CETAK BIRU SISTEM ECOBIN (VERSI FINAL TERPADU)

*Ekosistem Cerdas Pemantauan, Pelacakan Logistik, dan Manajemen Sampah Berbasis IoT & Edge AI*

## 1. Deskripsi Sistem

EcoBin adalah platform manajemen fasilitas dan persampahan terpadu yang menghubungkan tiga entitas utama: Administrator (Pusat Kendali), Petugas Kebersihan/Armada (Eksekutor Logistik), dan Warga (Partisipan). Sistem ini berfokus pada efisiensi operasional dengan memanfaatkan telemetri sensor ultrasonik pada tempat sampah, optimasi rute AI, dan pelacakan pergerakan petugas secara *real-time* berbasis ponsel.

## 2. Analisis Kebutuhan Sistem (System Requirements)

**Kebutuhan Fungsional:**

* **Telemetri Tong Sampah (IoT):** Sistem menggunakan sensor ultrasonik (misal: HC-SR04) untuk menghitung metrik persentase kapasitas (*ultrasonic fill-level*) secara *real-time* dan mengirimkannya via MQTT.

* **Pelacakan Armada (Live Tracking):** Sistem melacak titik koordinat GPS petugas/armada langsung dari modul GPS bawaan ponsel pintar (*smartphone*) saat mereka sedang dalam *shift* kerja, tanpa memerlukan alat pelacak eksternal.

* **Arsitektur Offline-First:** Aplikasi Pengemudi harus memiliki fungsionalitas *Store-and-Forward* untuk menyimpan konfirmasi tugas dan jejak pelacakan (koordinat rute) secara lokal saat berada di area *blank spot*, untuk kemudian diunggah otomatis (*burst upload*) saat sinyal pulih.

* **Visi Komputer Tepi (Edge AI):** Aplikasi warga memiliki pemindai kamera lokal untuk mengidentifikasi jenis sampah organik/anorganik guna keperluan gamifikasi.

* **Dynamic Routing (DRL):** Sistem pusat meracik rute petugas secara dinamis berdasarkan lalu lintas dan tingkat kepenuhan sampah.

**Kebutuhan Non-Fungsional:**

* **Optimasi Baterai:** Layanan pelacakan latar belakang (*background tracking*) harus menurunkan interval ping GPS secara dinamis jika ponsel mendeteksi petugas sedang diam (*idle*) lebih dari 5 menit.

* **Beban Kognitif Rendah:** UI aplikasi petugas harus berkontras tinggi dan menampilkan metrik secara tebal.

## 3. Perancangan Basis Data

Sistem menggunakan pendekatan hibrida: basis data NoSQL terpusat di awan (Cloud) untuk sinkronisasi seketika, dan SQLite di memori lokal ponsel petugas.

* **Users:** `ID_Pengguna`, `Nama`, `Peran` (Warga, Petugas, Admin), `Email`, `Kata_Sandi`, `Status_Kerja`, `Saldo_Poin`.

* **Smart_Bins:** `ID_Tong`, `Koordinat` (Lat/Long), `Lokasi_Gedung`, `Kapasitas_Maksimal`, `Kategori_Pemilahan`.

* **Telemetry_Logs:** `ID_Log`, `ID_Tong`, `Persentase_Kepenuhan`, `Timestamp`. *(Hanya data ultrasonik)*.

* **Tasks (Penugasan & Rute):** `ID_Tugas`, `ID_Tong`, `ID_Petugas`, `Status` (Menunggu, Dikunci, Selesai), `Prioritas`.

* **Fleet_Locations (Pelacakan):** `ID_Pelacakan`, `ID_Petugas`, `Latitude`, `Longitude`, `Heading` (Arah rotasi), `Speed_kmh`, `Battery_Level`, `Timestamp`.

* **Sync_Queue (Tabel Lokal Edge):** Buku besar sementara di dalam ponsel petugas untuk menyimpan riwayat tugas dan *breadcrumbs* GPS saat sinyal internet hilang.

## 4. Perancangan Entity Relationship Diagram (ERD) Konseptual

1. **Users (Admin)** (1) memantau (N) **Fleet_Locations** dan mengelola (N) **Smart_Bins**.

2. **Smart_Bins** (1) menghasilkan (N) aliran **Telemetry_Logs** dari mikrokontroler.

3. **Users (Petugas)** (1) secara terus-menerus menghasilkan (N) **Fleet_Locations** selama jam kerja.

4. **Users (Petugas)** (1) mengeksekusi (N) **Tasks** dengan sistem *Atomic Lock* (1 tugas hanya bisa diklaim oleh 1 petugas pada satu waktu).

## 5. Perancangan Data Flow Diagram (DFD)

* **Level 0 (Context Diagram):** Modul IoT (Ultrasonik) dan Aplikasi Petugas bertukar data telemetri, pelacakan, dan status tugas dengan Sistem Sentral EcoBin.

* **Level 1 (Proses Utama):**

  * *Proses 1.0 (Agregasi Ultrasonik):* Data jarak dari tong dikonversi menjadi % kepenuhan dan diunggah ke *cloud*.

  * *Proses 2.0 (Orkestrasi Tugas):* Sistem mengurutkan tong yang mendekati kritis ke dalam antrean prioritas *Driver App*.

  * *Proses 3.0 (Telemetri Kendaraan/Petugas):* Ponsel petugas membaca koordinat geospasial, mengemasnya dalam *payload* JSON ringan, dan memancarkannya ke dasbor admin via MQTT.

  * *Proses 4.0 (Sinkronisasi Luring):* Saat putus koneksi, konfirmasi tugas dan jejak GPS ditahan di SQLite lokal. Saat *online*, data disuntikkan seketika (*burst upload*) dan diurutkan berdasarkan cap waktu.

## 6. Perancangan UI/UX & Fitur Menu

**A. Aplikasi Petugas (Driver App)**

* **Beranda & Status IoT:** Menampilkan ringkasan (Total Bin, Kritis, Aman). Daftar prioritas tong yang perlu dikosongkan segera. Indikator level baterai dan status koneksi (*offline/online*).

* **Notifikasi & Bentrokan (Atomic Lock):** Saat mengklik "Ambil Tugas", tombol akan mengunci tugas tersebut untuk mencegah petugas lain mengambil tong yang sama.

* **Layanan Latar Belakang (GPS):** Berjalan tak terlihat. Aktif saat petugas menekan tombol "Mulai Shift" di halaman Profil.

**B. Dasbor Administrator (Web/Cloud)**

* **Peta Pengawasan WebGL (Helicopter View):** Merender dua komponen utama tanpa perlu me-*refresh* halaman:

  1. Titik statis **Smart_Bins** (merah jika penuh, hijau jika kosong).

  2. Ikon dinamis **Petugas/Truk** yang bergerak mulus (*smooth interpolation*) di sepanjang jalan, menampilkan warna status (Hijau = Bergerak, Kuning = Berhenti Lama/Menjalankan Tugas, Abu-abu = *Offline*).

* **Detail Tooltip:** Admin dapat mengklik ikon petugas di peta untuk melihat persentase baterai ponsel dan tugas yang sedang mereka tuju.

## 7. Dokumen Aturan Bisnis (Business Rules)

1. **BR-01 (Ambang Penugasan Otomatis):** Tempat sampah otomatis masuk ke antrean tugas prioritas tinggi petugas apabila sensor ultrasonik membaca kapasitas $V \ge 90\%$.

2. **BR-02 (Atomic Lock Database):** Setiap penugasan mengunci entitas tempat sampah secara eksklusif. Begitu petugas mengeklik "Ambil Tugas", server menolak aksi petugas lain yang mencoba mengambil tugas paralel yang sama.

3. **BR-03 (Resolusi Konflik Luring/CRDT):** Jika terjadi bentrokan pembaruan data antara aplikasi luring yang baru terhubung dan admin pusat, sistem menggunakan logika *Last-Writer-Wins* (LWW) berdasarkan cap waktu asli dari perangkat.

4. **BR-Track-01 (Privasi Pelacakan Karyawan):** Transmisi data GPS mutlak hanya diizinkan beroperasi saat status petugas "Dalam Shift". Jika *shift* berakhir atau petugas *logout*, modul GPS latar belakang harus dimatikan seketika.

5. **BR-Track-02 (Penapisan GPS Palsu / Glitch):** Jika sistem mendeteksi lonjakan kecepatan yang secara fisik mustahil (misal: melompat sejauh 5 km dalam 2 detik), titik koordinat tersebut dianulir agar ikon di peta admin tidak meloncat-loncat.