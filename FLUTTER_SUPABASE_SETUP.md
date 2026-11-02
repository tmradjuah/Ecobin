# EcoBin - Koneksi Flutter ke Supabase

Panduan ini melengkapi `SUPABASE_BACKEND_SETUP.md`.
Pastikan migration dan seed sudah dijalankan.

> **Status:** project `ecobin_driver` sudah dibuat di
> `C:\Users\Tamara\Documents\BIN\ecobin_driver` dengan Flutter 3.47.8,
> dependency sudah terpasang, dan analyzer bersih. Langkah 1-2 di bawah
> adalah referensi jika project perlu dibuat ulang.

## 1. Buat project Flutter

```powershell
cd C:\Users\Tamara\Documents\BIN
flutter create ecobin_driver
cd ecobin_driver
```

## 2. Tambahkan dependency

```powershell
flutter pub add supabase_flutter provider geolocator connectivity_plus shared_preferences battery_plus uuid intl
```

`sqflite` dan `path_provider` bisa ditambahkan nanti saat offline queue
BR-03 mulai diimplementasikan.

## 3. Inisialisasi Supabase

Konfigurasi ada di `lib/config.dart` dan mendukung kunci baru
(`SUPABASE_PUBLISHABLE_KEY`) maupun anon key lama (`SUPABASE_ANON_KEY`).

```dart
await Supabase.initialize(
  url: AppConfig.supabaseUrl,
  publishableKey: AppConfig.supabaseKey,
);
```

Jangan hardcode `service_role` di Flutter. Yang boleh hanya anon/publishable key.

## 4. Login dan logout

Buat `lib/services/auth_service.dart`:

```dart
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final _client = Supabase.instance.client;

  User? get user => _client.auth.currentUser;

  Future<AuthResponse> login(String email, String password) {
    return _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> logout() => _client.auth.signOut();

  Future<Map<String, dynamic>> profile() async {
    final uid = _client.auth.currentUser!.id;
    return await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .single();
  }

  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;
}
```

Contoh halaman login:

```dart
final auth = AuthService();

Future<void> submit() async {
  try {
    await auth.login(emailController.text.trim(), passwordController.text);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  } on AuthException catch (e) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(e.message)));
  }
}
```

## 5. Ambil daftar tong dan realtime

Buat `lib/services/bin_service.dart`:

```dart
import 'package:supabase_flutter/supabase_flutter.dart';

class BinService {
  final _client = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> fetchBins() async {
    final data = await _client
        .from('smart_bins')
        .select()
        .order('fill_percentage', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<Map<String, dynamic>> detail(String id) async {
    return await _client
        .from('smart_bins')
        .select()
        .eq('id', id)
        .single();
  }

  Stream<List<Map<String, dynamic>>> streamBins() {
    return _client
        .from('smart_bins')
        .stream(primaryKey: ['id'])
        .order('fill_percentage')
        .map((rows) => List<Map<String, dynamic>>.from(rows));
  }
}
```

Contoh widget:

```dart
StreamBuilder<List<Map<String, dynamic>>>(
  stream: BinService().streamBins(),
  builder: (context, snapshot) {
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final bins = snapshot.data!;
    return ListView.builder(
      itemCount: bins.length,
      itemBuilder: (context, index) {
        final bin = bins[index];
        return ListTile(
          title: Text(bin['code_name']),
          subtitle: Text('${bin['building']} - ${bin['fill_percentage']}%'),
          trailing: Text(bin['status']),
        );
      },
    );
  },
)
```

Realtime hanya mengirim baris yang lolos RLS `select`.

## 6. Ambil tugas dan klaim atomic lock

```dart
final tasks = await supabase
    .from('tasks')
    .select('*, bin:smart_bins(*), driver:profiles!tasks_driver_id_fkey(id,name,employee_code)')
    .order('created_at', ascending: false);
```

Klaim tugas:

```dart
Future<Map<String, dynamic>> claimTask(String taskId) async {
  final result = await supabase.rpc(
    'claim_task',
    params: {'p_task_id': taskId},
  );
  return Map<String, dynamic>.from(result as Map);
}
```

Pemakaian:

```dart
final result = await claimTask(taskId);

if (result['success'] == true) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Tugas berhasil diklaim')),
  );
} else if (result['code'] == 'TASK_ALREADY_LOCKED') {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Tugas sudah diambil'),
      content: Text(result['message'] ?? 'Petugas lain sedang menangani tugas ini.'),
    ),
  );
} else {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(result['message'] ?? 'Gagal klaim tugas')),
  );
}
```

Selesaikan tugas:

```dart
final result = await supabase.rpc('complete_task', params: {
  'p_task_id': taskId,
  'p_note': 'Sudah dikosongkan',
});
```

## 7. Shift dan GPS

Mulai/akhiri shift:

```dart
Future<void> setShift(bool active) async {
  await supabase.rpc('set_shift_status', params: {
    'p_status': active ? 'AKTIF' : 'NONAKTIF',
  });
}
```

Kirim GPS:

```dart
import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';

Future<void> sendPing() async {
  final permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    await Geolocator.requestPermission();
  }

  final pos = await Geolocator.getCurrentPosition();
  final battery = await Battery().batteryLevel;

  final result = await supabase.rpc('ping_location', params: {
    'p_latitude': pos.latitude,
    'p_longitude': pos.longitude,
    'p_heading': pos.heading,
    'p_speed_kmh': pos.speed * 3.6,
    'p_battery_level': battery,
  });

  if (result['success'] != true) {
    debugPrint('GPS ditolak: ${result['code']} - ${result['message']}');
  }
}
```

`ping_location` otomatis menolak jika shift `NONAKTIF` atau kecepatan > 80 km/jam.

## 8. Offline queue dengan SQLite

Buat tabel lokal:

```dart
final db = await openDatabase(
  'ecobin_local.db',
  version: 1,
  onCreate: (db, version) async {
    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        action_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        device_timestamp TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
  },
);
```

Simpan aksi saat offline:

```dart
await db.insert('sync_queue', {
  'id': const Uuid().v4(),
  'action_type': 'COMPLETE_TASK',
  'payload': jsonEncode({
    'task_id': taskId,
    'bin_id': binId,
    'note': 'Dikosongkan saat offline',
  }),
  'device_timestamp': DateTime.now().toUtc().toIso8601String(),
  'synced': 0,
});
```

Burst upload saat online:

```dart
Future<void> flushQueue(String deviceId) async {
  final rows = await db.query(
    'sync_queue',
    where: 'synced = 0',
    orderBy: 'device_timestamp ASC',
    limit: 100,
  );
  if (rows.isEmpty) return;

  final items = rows.map((row) => {
    'id': row['id'],
    'action_type': row['action_type'],
    'payload': jsonDecode(row['payload'] as String),
    'device_timestamp': row['device_timestamp'],
  }).toList();

  final result = await supabase.rpc('sync_burst', params: {
    'p_device_id': deviceId,
    'p_items': items,
  });

  if (result['success'] == true) {
    for (final row in rows) {
      await db.update(
        'sync_queue',
        {'synced': 1},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }
}
```

Panggil `flushQueue` saat koneksi kembali:

```dart
Connectivity().onConnectivityChanged.listen((results) {
  if (!results.contains(ConnectivityResult.none)) {
    flushQueue(deviceId);
  }
});
```

Simpan `deviceId` di `shared_preferences` agar tetap sama antar sesi.

## 9. Realtime tugas dan armada

```dart
final channel = supabase.channel('ecobin-realtime');

channel
    .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'tasks',
      callback: (payload) {
        debugPrint('Task berubah: ${payload.newRecord}');
      },
    )
    .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'fleet_locations',
      callback: (payload) {
        debugPrint('Fleet berubah: ${payload.newRecord}');
      },
    )
    .subscribe();
```

Jangan lupa `supabase.removeChannel(channel)` saat halaman di-dispose.

## 10. Checklist pengujian

1. Login Budi berhasil, profil muncul.
2. Daftar 12 tong tampil dan realtime berubah saat telemetri masuk.
3. Klaim `TSK-20261021-004` berhasil.
4. Login Ahmad di perangkat/sesi lain, klaim tugas yang sama -> ditolak.
5. Selesaikan tugas dari Budi -> tong berubah menjadi 0% / AMAN.
6. Matikan shift Budi -> `ping_location` ditolak `PRIVACY_PROTECTION_ACTIVE`.
7. Kirim GPS lompat jauh -> ditolak `GLITCH_FILTER_REJECTED`.
8. Matikan internet, selesaikan tugas, nyalakan internet -> `sync_burst` memproses antrean.
9. Kirim item yang sama dua kali -> status `DUPLICATE`.
10. Cek RLS: user biasa tidak bisa update `role` atau `points` langsung.

## 11. Troubleshooting

| Masalah | Penyebab / solusi |
|---|---|
| `Invalid API key` | `SUPABASE_ANON_KEY` salah atau terpotong |
| `new row violates row-level security` | RLS aktif dan operasi tidak lewat RPC/admin |
| Realtime tidak jalan | Tabel belum masuk publication `supabase_realtime` |
| `function ... does not exist` | Migration belum dijalankan atau parameter RPC salah |
| `JWT expired` | Session perlu refresh; `supabase_flutter` menangani otomatis |
| GPS selalu ditolak | Shift belum `AKTIF` atau timestamp/lokasi tidak valid |
| Data hilang setelah restart | Masih memakai `memory_store`; pastikan Flutter sudah memakai Supabase |
