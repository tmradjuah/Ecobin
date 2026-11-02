# EcoBin - Setup Backend Supabase

Panduan ini memindahkan backend EcoBin dari Express + PostgreSQL + Redis ke **Supabase**.
Supabase menjadi: database, Auth, REST API otomatis (PostgREST), Realtime, dan tempat RPC.
Broker MQTT tetap diperlukan karena **Supabase bukan broker MQTT**.

## 0. Arsitektur target

```text
ESP32 / Simulator
      |  MQTT
      v
Mosquitto / EMQX
      |
      v
Node MQTT Bridge  --->  Supabase Postgres
                              ^
Flutter Driver App  ----------|  (Auth, PostgREST, RPC, Realtime)
Web Admin           ----------|
```

Yang berubah dari repo lama:

| Lama | Baru |
|---|---|
| `server/src/routes/*` | PostgREST + RPC Supabase |
| `server/src/services/atomic_lock_service.js` | RPC `claim_task()` dengan row lock PostgreSQL |
| `server/src/services/websocket_service.js` | Supabase Realtime |
| `server/src/services/glitch_filter.js` | RPC `ping_location()` + `haversine_km()` |
| `server/src/services/sync_service.js` | RPC `sync_burst()` |
| `server/src/store/memory_store.js` | Tabel PostgreSQL |
| `server/src/routes/auth_routes.js` | Supabase Auth |
| Express API | Tidak dipakai lagi (kecuali bridge MQTT) |

## 1. Buat project Supabase

1. Buka https://supabase.com/dashboard dan login.
2. Klik **New project**.
3. Isi:
   - **Name:** `ecobin-uim`
   - **Database password:** simpan di password manager.
   - **Region:** `Southeast Asia (Singapore)` agar latency ke Indonesia rendah.
4. Tunggu provisioning selesai.
5. Buka **Project Settings -> API**, catat:
   - `Project URL` (contoh `https://xxxx.supabase.co`)
   - `anon public` key
   - `service_role` key (**jangan pernah** dimasukkan ke Flutter)

## 2. Install Supabase CLI

```powershell
npm install -g supabase
supabase --version
supabase login
```

Di root repo EcoBin:

```powershell
cd C:\Users\Tamara\Documents\BIN
supabase init
supabase link --project-ref <PROJECT_REF>
```

`PROJECT_REF` adalah bagian `xxxx` dari `https://xxxx.supabase.co`.

Opsional untuk development lokal (butuh Docker Desktop):

```powershell
supabase start
supabase db reset
```

## 3. Jalankan migration yang sudah disiapkan

File migration ada di:

```text
supabase/migrations/20261028000000_schema.sql
supabase/migrations/20261028000001_core_functions.sql
supabase/migrations/20261028000002_tracking_sync.sql
supabase/migrations/20261028000003_rls_realtime.sql
```

Kirim ke project:

```powershell
supabase db push
```

Alternatif tanpa CLI: buka **SQL Editor** di dashboard, lalu jalankan isi keempat file tersebut secara berurutan.

Setelah migration, jalankan seed. Untuk project remote, copy-paste isi
`supabase/seed.sql` ke **SQL Editor**. Untuk development lokal:

```powershell
supabase db reset
```

`supabase db reset` menjalankan ulang migration + `supabase/seed.sql` di
database lokal. Untuk project cloud, seed tidak ikut `supabase db push`;
jalankan manual lewat SQL Editor.

## 4. Buat akun petugas dan admin

Buka **Authentication -> Users -> Add user**. Buat:

| Email | Password | User Metadata |
|---|---|---|
| `budi@ecobin.id` | `password123` | `{"name":"Budi Santoso","role":"DRIVER","employee_code":"PTG-01"}` |
| `ahmad.fauzi@ecobin.id` | `password123` | `{"name":"Ahmad Fauzi","role":"DRIVER","employee_code":"PTG-02"}` |
| `admin@ecobin.id` | `password123` | `{"name":"Koordinator Fasilitas UIM","role":"ADMIN","employee_code":"ADM-01"}` |

Trigger `on_auth_user_created` otomatis membuat baris di `public.profiles`.

Untuk development, matikan konfirmasi email di **Authentication -> Providers -> Email**.
Untuk produksi, aktifkan konfirmasi email dan konfigurasi SMTP.

Setelah akun Ahmad dibuat, jalankan ulang bagian akhir `supabase/seed.sql` agar
`TSK-20261021-002` berstatus `LOCKED` milik Ahmad.

## 5. Cek RLS

Semua tabel sudah memakai Row Level Security:

- `profiles`: user login boleh baca; hanya admin yang boleh update langsung.
- `smart_bins`: user login boleh baca; hanya admin yang boleh ubah.
- `tasks`: user login boleh baca; penulisan lewat RPC.
- `telemetry_logs`: user login boleh baca; insert hanya `service_role`.
- `fleet_locations`: user login boleh baca; insert lewat RPC.
- `sync_audit_logs`: hanya admin yang boleh baca.

Uji cepat di SQL Editor:

```sql
select * from public.smart_bins order by fill_percentage desc;
```

## 6. RPC inti yang tersedia

| RPC | Fungsi |
|---|---|
| `claim_task(p_task_id)` | Atomic lock BR-02, menggantikan Redis |
| `release_task(p_task_id)` | Lepas kunci tugas |
| `complete_task(p_task_id, p_note)` | Selesaikan tugas dan reset tong |
| `set_shift_status(p_status)` | Mulai/akhiri shift, BR-Track-01 |
| `update_my_profile(p_avatar_url, p_motto)` | Update profil sendiri |
| `ping_location(...)` | Kirim GPS + glitch filter BR-Track-02 |
| `sync_burst(p_device_id, p_items)` | Burst upload offline BR-03 |

Contoh dari SQL Editor (butuh JWT user, jadi lebih mudah diuji dari Flutter):

```sql
select public.claim_task('TSK-20261021-004');
select public.complete_task('TSK-20261021-004', 'Sudah dikosongkan');
```

## 7. Bridge MQTT ke Supabase

Supabase tidak bisa menjadi broker MQTT, jadi buat service kecil Node.js:

```powershell
mkdir ecobin-mqtt-bridge
cd ecobin-mqtt-bridge
npm init -y
npm install mqtt @supabase/supabase-js dotenv
```

`bridge.js`:

```js
require('dotenv').config();
const mqtt = require('mqtt');
const { createClient } = require('@supabase/supabase-js');

const supabase = createClient(
  process.env.SUPABASE_URL,
  process.env.SUPABASE_SERVICE_ROLE_KEY,
  { auth: { persistSession: false } }
);

const client = mqtt.connect(process.env.MQTT_URL || 'mqtt://localhost:1883');

client.on('connect', () => {
  console.log('MQTT connected');
  client.subscribe('ecobin/telemetry');
});

client.on('message', async (topic, message) => {
  try {
    const data = JSON.parse(message.toString());
    if (!data.bin_id || data.raw_distance_cm === undefined) return;

    const { error } = await supabase.from('telemetry_logs').insert({
      bin_id: data.bin_id,
      raw_distance_cm: Number(data.raw_distance_cm),
      fill_percentage: 0, // akan dihitung ulang oleh trigger process_telemetry
      battery_level: data.battery_level ?? null,
    });

    if (error) console.error('Supabase insert error:', error.message);
    else console.log(`Telemetry ${data.bin_id} tersimpan`);
  } catch (err) {
    console.error('Payload error:', err.message);
  }
});
```

`.env` bridge:

```env
SUPABASE_URL=https://xxxx.supabase.co
SUPABASE_SERVICE_ROLE_KEY=service-role-key
MQTT_URL=mqtt://localhost:1883
```

Jalankan:

```powershell
node bridge.js
```

Bridge ini bisa dideploy ke VPS, Railway, Fly.io, atau Render. Jangan taruh
`service_role` di aplikasi Flutter.

## 8. Simulator dan Mosquitto

`docker compose up -d mosquitto` masih bisa dipakai. Simulator lama mengirim
telemetri lewat REST Express. Untuk Supabase, ubah simulator agar publish ke MQTT:

```js
client.publish('ecobin/telemetry', JSON.stringify({
  bin_id: 'TS-004',
  raw_distance_cm: 4,
  battery_level: 96,
}));
```

Atau buat bridge HTTP sederhana yang memanggil Edge Function `telemetry`.
Intinya: perangkat tidak perlu tahu Supabase; cukup broker MQTT.

## 9. Uji end-to-end

1. Jalankan Mosquitto.
2. Jalankan `bridge.js`.
3. Publish satu pesan telemetri.
4. Cek di Supabase:

```sql
select id, fill_percentage, status, raw_distance_cm
from public.smart_bins
where id = 'TS-004';

select * from public.telemetry_logs
order by created_at desc
limit 5;
```

5. Kalau `fill_percentage >= 90` dan belum ada task aktif, trigger akan membuat task baru.
6. Lanjut ke `FLUTTER_SUPABASE_SETUP.md` untuk menghubungkan aplikasi Flutter.

## 10. Catatan produksi

- `service_role` hanya untuk bridge/Edge Function, bukan Flutter.
- Aktifkan email confirmation dan SMTP untuk produksi.
- Batasi akses MQTT dengan username/password dan TLS.
- Supabase free tier membatasi storage dan bandwidth; telemetri tiap menit
  dari 12 tong bisa cepat menumpuk. Pertimbangkan retensi 30-90 hari atau
  agregasi per jam.
- Free project Supabase bisa di-pause setelah 7 hari tanpa aktivitas.
- Untuk kebutuhan produksi kampus, pertimbangkan Supabase Pro.
