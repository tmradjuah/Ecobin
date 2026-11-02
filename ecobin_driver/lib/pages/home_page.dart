import 'package:flutter/material.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../services/bin_service.dart';
import '../services/supabase_client.dart';
import '../services/task_service.dart';
import 'login_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _auth = AuthService();
  final _binService = BinService();
  final _taskService = TaskService();

  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _taskList = [];
  List<Map<String, dynamic>> _demoBins = [];
  bool _savingShift = false;
  bool _showAllBins = false;
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _initDemoData();
    _load();
  }

  void _initDemoData() {
    _demoBins = [
      {
        'id': 'TS-001',
        'code_name': 'Kantin Utama – Area Barat',
        'building': 'Kantin Barat',
        'location_detail': 'Dekat Meja Utama',
        'category': 'Organik',
        'fill_percentage': 95,
        'status': 'KRITIS',
        'updated_text': '2 mnt lalu',
      },
      {
        'id': 'TS-002',
        'code_name': 'Gedung A – Lantai 1',
        'building': 'Gedung A',
        'location_detail': 'Lobby Depan',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 92,
        'status': 'KRITIS',
        'updated_text': '5 mnt lalu',
      },
      {
        'id': 'TS-004',
        'code_name': 'Tong TB-04 (Rektorat)',
        'building': 'Gedung Rektorat Lt. 1, UIM',
        'location_detail': 'Lobby Utama Rektorat',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 96,
        'status': 'KRITIS',
        'updated_text': '10 mnt lalu',
      },
      {
        'id': 'TS-003',
        'code_name': 'Gedung B – Perpustakaan',
        'building': 'Gedung B',
        'location_detail': 'Lantai 2 Koridor Perpustakaan',
        'category': 'Kertas & Plastik',
        'fill_percentage': 82,
        'status': 'PERLU_DIPANTAU',
        'updated_text': '8 mnt lalu',
      },
      {
        'id': 'TS-005',
        'code_name': 'Fakultas Teknik & Sains',
        'building': 'Gedung FST',
        'location_detail': 'Hall Depan Lab Komputer',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 45,
        'status': 'AMAN',
        'updated_text': '15 mnt lalu',
      },
      {
        'id': 'TS-006',
        'code_name': 'Fakultas Pertanian (FP)',
        'building': 'Gedung FP',
        'location_detail': 'Samping Green House',
        'category': 'Organik',
        'fill_percentage': 30,
        'status': 'AMAN',
        'updated_text': '25 mnt lalu',
      },
      {
        'id': 'TS-007',
        'code_name': 'Masjid Kampus UIM',
        'building': 'Masjid Jami UIM',
        'location_detail': 'Serambi Tempat Wudhu',
        'category': 'Kertas & Plastik',
        'fill_percentage': 60,
        'status': 'AMAN',
        'updated_text': '30 mnt lalu',
      },
      {
        'id': 'TS-008',
        'code_name': 'Gedung Pascasarjana',
        'building': 'Gedung Pasca',
        'location_detail': 'Lobby Tengah Lt. 1',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 25,
        'status': 'AMAN',
        'updated_text': '1 jam lalu',
      },
      {
        'id': 'TS-009',
        'code_name': 'Asrama Mahasiswa Putra',
        'building': 'Asrama Putra',
        'location_detail': 'Pintu Gerbang Barat',
        'category': 'Organik',
        'fill_percentage': 50,
        'status': 'AMAN',
        'updated_text': '1 jam lalu',
      },
      {
        'id': 'TS-010',
        'code_name': 'Asrama Mahasiswa Putri',
        'building': 'Asrama Putri',
        'location_detail': 'Pintu Gerbang Timur',
        'category': 'Organik',
        'fill_percentage': 40,
        'status': 'AMAN',
        'updated_text': '2 jam lalu',
      },
      {
        'id': 'TS-011',
        'code_name': 'Gedung Olahraga & Seni (GOR)',
        'building': 'GOR UIM',
        'location_detail': 'Pintu Lapangan Futsal',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 55,
        'status': 'AMAN',
        'updated_text': '3 jam lalu',
      },
      {
        'id': 'TS-012',
        'code_name': 'Gerbang Utama & Pos Keamanan',
        'building': 'Pos Satpam Utama',
        'location_detail': 'Pintu Masuk Kampus',
        'category': 'Campuran',
        'fill_percentage': 35,
        'status': 'AMAN',
        'updated_text': '4 jam lalu',
      },
    ];

    _profile = {
      'name': 'Budi Santoso',
      'employee_code': 'PTG-01',
      'role': 'DRIVER',
      'shift_status': 'AKTIF',
      'points': 1250,
    };
  }

  Future<void> _load() async {
    if (!AppConfig.isConfigured) return;
    try {
      final profile = await _auth.profile();
      final tasks = await _taskService.fetch();
      if (!mounted) return;
      setState(() {
        if (profile != null) _profile = profile;
        _taskList = tasks;
      });
    } catch (e) {
      // Biarkan fallback demo data aktif
    }
  }

  Future<void> _toggleShift(bool value) async {
    setState(() => _savingShift = true);
    if (!AppConfig.isConfigured) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      final updated = Map<String, dynamic>.from(_profile ?? {});
      updated['shift_status'] = value ? 'AKTIF' : 'NONAKTIF';
      setState(() {
        _profile = updated;
        _savingShift = false;
      });
      _snack(value ? 'Shift Aktif: GPS Pelacakan Aktif' : 'Shift Nonaktif: Privasi Dijaga');
      return;
    }

    try {
      final result = await supabase.rpc(
        'set_shift_status',
        params: {'p_status': value ? 'AKTIF' : 'NONAKTIF'},
      );
      if (!mounted) return;
      if (result['success'] == true) {
        final updated = Map<String, dynamic>.from(_profile ?? {});
        updated['shift_status'] = value ? 'AKTIF' : 'NONAKTIF';
        setState(() => _profile = updated);
        _snack(result['message']?.toString() ?? 'Status shift diperbarui');
      } else {
        _snack(result['message']?.toString() ?? 'Gagal memperbarui shift');
      }
    } catch (e) {
      _snack('Gagal memperbarui shift: $e');
    } finally {
      if (mounted) setState(() => _savingShift = false);
    }
  }

  Future<void> _claim(Map<String, dynamic> task) async {
    if (!AppConfig.isConfigured) {
      _showSuccessDialog('Tugas Berhasil Diklaim', 'Anda telah mengunci tugas ini (Atomic Lock aktif).');
      return;
    }

    try {
      final result = await _taskService.claim(task['id'] as String);
      if (!mounted) return;
      if (result['success'] == true) {
        _snack(result['message']?.toString() ?? 'Tugas berhasil diklaim');
        await _load();
      } else if (result['code'] == 'TASK_ALREADY_LOCKED') {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Tugas sudah diambil'),
            content: Text(
              result['message']?.toString() ??
                  'Petugas lain sedang menangani tugas ini.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      } else {
        _snack(result['message']?.toString() ?? 'Gagal klaim tugas');
      }
    } catch (e) {
      _snack('Gagal klaim tugas: $e');
    }
  }

  Future<void> _complete(Map<String, dynamic> task) async {
    if (!AppConfig.isConfigured) {
      _showSuccessDialog('Status Diperbarui!', 'Data IoT telah diperbarui ke status aman.');
      return;
    }

    try {
      final result = await _taskService.complete(
        task['id'] as String,
        note: 'Dikosongkan lewat aplikasi driver',
      );
      if (!mounted) return;
      _snack(result['message']?.toString() ?? 'Tugas diselesaikan');
      await _load();
    } catch (e) {
      _snack('Gagal menyelesaikan tugas: $e');
    }
  }

  Future<void> _emptyDemoBin(String binId, String name) async {
    setState(() {
      final idx = _demoBins.indexWhere((b) => b['id'] == binId);
      if (idx != -1) {
        _demoBins[idx]['fill_percentage'] = 5;
        _demoBins[idx]['status'] = 'AMAN';
        _demoBins[idx]['updated_text'] = 'Baru saja';
      }
    });
    _showSuccessDialog('Berhasil Dikosongkan', '$name kini tercatat kosong (5%).');
  }

  void _showSuccessDialog(String title, String desc) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Color(0xFF85F8C4)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    desc,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF131B2E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _logout() async {
    if (AppConfig.isConfigured) {
      await _auth.logout();
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Stitch Color Palette
    const surfaceColor = Color(0xFFFAF8FF);
    const onSurface = Color(0xFF131B2E);
    const onSurfaceVariant = Color(0xFF3F493F);
    const primary = Color(0xFF00652C);
    const primaryContainer = Color(0xFF15803D);
    const secondaryContainer = Color(0xFF82F5C1);
    const onSecondaryContainer = Color(0xFF00714E);
    const surfaceContainer = Color(0xFFEAEDFF);
    const surfaceContainerHigh = Color(0xFFE2E7FF);
    const surfaceContainerLow = Color(0xFFF2F3FF);
    const errorContainer = Color(0xFFFFDAD6);
    const errorColor = Color(0xFFBA1A1A);
    const tertiaryContainer = Color(0xFFC34500);
    const tertiaryFixed = Color(0xFFFFDBCE);
    const tertiary = Color(0xFF9A3500);

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: _currentTabIndex == 2
          ? null
          : PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          color: surfaceColor,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 56,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Logo + EcoBin UIM Tag
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: surfaceContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.recycling_rounded,
                            size: 22,
                            color: primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'EcoBin',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'UIM',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Profile Avatar + Shift Status
                  Row(
                    children: [
                      InkWell(
                        onTap: () => _toggleShift(_profile?['shift_status'] != 'AKTIF'),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _profile?['shift_status'] == 'AKTIF'
                                ? const Color(0xFFD3FFD5)
                                : surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _profile?['shift_status'] == 'AKTIF'
                                      ? primaryContainer
                                      : Colors.grey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _profile?['shift_status'] == 'AKTIF'
                                    ? 'Shift Aktif'
                                    : 'Off Shift',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _profile?['shift_status'] == 'AKTIF'
                                      ? primary
                                      : onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'logout') _logout();
                          if (val == 'profile') setState(() => _currentTabIndex = 2);
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            enabled: false,
                            child: Text(
                              '${_profile?['name'] ?? 'Petugas'}\n${_profile?['points'] ?? 0} Poin Keaktifan',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: onSurface,
                              ),
                            ),
                          ),
                          const PopupMenuDivider(),
                          const PopupMenuItem(
                            value: 'profile',
                            child: Row(
                              children: [
                                Icon(Icons.person_outline, size: 18, color: primary),
                                SizedBox(width: 8),
                                Text('Lihat Profil Lengkap'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'logout',
                            child: Row(
                              children: [
                                Icon(Icons.logout, size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Keluar Akun', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: surfaceContainer,
                          child: Text(
                            _initials(_profile?['name']?.toString()),
                            style: const TextStyle(
                              color: primary,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _currentTabIndex == 2
          ? ProfilePage(
              initialProfile: _profile,
              onShiftChanged: _load,
            )
          : StreamBuilder<List<Map<String, dynamic>>>(
        stream: AppConfig.isConfigured ? _binService.stream() : null,
        builder: (context, snapshot) {
          final liveBins = snapshot.data;
          final bins = (liveBins != null && liveBins.isNotEmpty)
              ? liveBins
              : _demoBins;

          final criticalBins = bins.where((b) {
            final f = (b['fill_percentage'] as num?)?.toInt() ?? 0;
            return f >= 80;
          }).toList();

          final safeBins = bins.where((b) {
            final f = (b['fill_percentage'] as num?)?.toInt() ?? 0;
            return f < 80;
          }).toList();

          final totalCount = bins.length;
          final criticalCount = criticalBins.length;
          final safeCount = safeBins.length;

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                // 1. Sapaan Petugas & Header Ringkas
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Selamat datang,',
                            style: TextStyle(
                              fontSize: 14,
                              color: onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _profile?['name']?.toString() ?? 'Budi Santoso',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: onSurface,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.badge_outlined,
                                  size: 13,
                                  color: primary,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Petugas Kebersihan Kampus UIM',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.recycling_rounded,
                          size: 26,
                          color: onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 2. KARTU RINGKASAN UTAMA: 3-Second Glance Metric Grid
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 16,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.analytics_outlined,
                                size: 19,
                                color: primary,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Kondisi Tempat Sampah',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: onSurface,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                'Realtime',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Tiga Metrik Berdampingan
                      Row(
                        children: [
                          // Total Bin
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: surfaceContainerLow,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '$totalCount',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Total Bin',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Perlu Aksi
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: errorContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '$criticalCount',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: errorColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Perlu Aksi',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: errorColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Aman
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: secondaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '$safeCount',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: onSecondaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Aman',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: onSecondaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 3. BANNER MOTIVASI RINGKAS (MOMENT OF DELIGHT)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD3FFD5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: 'Kerja hebat, Pak Budi! Hanya ',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF005323),
                              height: 1.3,
                            ),
                            children: [
                              TextSpan(
                                text: '$criticalCount tong',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: primary,
                                ),
                              ),
                              const TextSpan(
                                text: ' tersisa untuk diselesaikan pagi ini.',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // 4. BAGIAN PRIORITAS UTAMA: Perlu Ditangani Sekarang
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Perlu Ditangani Sekarang',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            color: errorColor,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '$criticalCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Prioritas pengosongan berdasarkan kapasitas sensor IoT.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),

                // Daftar Kartu Bin Kritis
                if (criticalBins.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 48,
                          color: primaryContainer,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Semua Beres!',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Tidak ada tong sampah berkategori kritis saat ini.',
                          style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                else
                  ...criticalBins.map((bin) => _buildStitchBinCard(bin)),

                const SizedBox(height: 16),

                // 5. BAGIAN LIHAT SEMUA BIN KAMPUS
                InkWell(
                  onTap: () {
                    setState(() => _showAllBins = !_showAllBins);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.format_list_bulleted_rounded,
                              size: 20,
                              color: primary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _showAllBins
                                  ? 'Sembunyikan Daftar Lainnya'
                                  : 'Lihat Semua (12 Bin Kampus)',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: onSurface,
                              ),
                            ),
                          ],
                        ),
                        Icon(
                          _showAllBins
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.chevron_right_rounded,
                          color: onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),

                if (_showAllBins) ...[
                  const SizedBox(height: 12),
                  ...safeBins.map((bin) => _buildStitchBinCard(bin)),
                ],

                // 6. Tugas Khusus dari Server (Jika Ada)
                if (_taskList.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Text(
                        'Tugas Penjemputan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '(${_taskList.length})',
                        style: const TextStyle(
                          fontSize: 13,
                          color: onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ..._taskList.map(_taskTile),
                ],

                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Beranda',
                  isSelected: _currentTabIndex == 0,
                  onTap: () => setState(() => _currentTabIndex = 0),
                ),
                _buildNavItem(
                  icon: Icons.notifications_rounded,
                  label: 'Notifikasi',
                  badgeText: '3',
                  isSelected: _currentTabIndex == 1,
                  onTap: () {
                    setState(() => _currentTabIndex = 1);
                    _snack('3 Notifikasi status tong sampah kritis');
                  },
                ),
                _buildNavItem(
                  icon: Icons.person_rounded,
                  label: 'Profil',
                  isSelected: _currentTabIndex == 2,
                  onTap: () {
                    setState(() => _currentTabIndex = 2);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    const primary = Color(0xFF00652C);
    const onSurfaceVariant = Color(0xFF3F493F);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: isSelected ? primary : onSurfaceVariant,
                ),
                if (badgeText != null)
                  Positioned(
                    top: -2,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFFBA1A1A),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 14,
                        minHeight: 14,
                      ),
                      child: Center(
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? primary : onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStitchBinCard(Map<String, dynamic> bin) {
    final fill = (bin['fill_percentage'] as num?)?.toInt() ?? 0;
    final isCritical = fill >= 90;
    final isWarning = fill >= 80 && fill < 90;

    final accentColor = isCritical
        ? const Color(0xFFBA1A1A)
        : isWarning
            ? const Color(0xFFC34500)
            : const Color(0xFF15803D);

    final pillBg = isCritical
        ? const Color(0xFFFFDAD6)
        : isWarning
            ? const Color(0xFFFFDBCE)
            : const Color(0xFF82F5C1);

    final pillText = isCritical
        ? const Color(0xFFBA1A1A)
        : isWarning
            ? const Color(0xFF9A3500)
            : const Color(0xFF00714E);

    final statusText = isCritical
        ? 'Segera dikosongkan'
        : isWarning
            ? 'Perlu dipantau'
            : 'Kondisi aman';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Left Accent Bar Indicator
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 5,
              child: Container(color: accentColor),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Card
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${bin['category'] ?? 'Sampah'} • ${bin['building'] ?? '-'}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF3F493F),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              bin['code_name']?.toString() ?? '-',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF131B2E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: pillBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isCritical)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.only(right: 4),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFBA1A1A),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                Text(
                                  '$fill% Penuh',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: pillText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: pillText,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Progress Bar Meter
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: fill / 100,
                      minHeight: 10,
                      backgroundColor: const Color(0xFFE2E7FF),
                      valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Metadata Location & Update Time
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 14,
                            color: Color(0xFF6F7A6E),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            bin['location_detail']?.toString() ?? '-',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6F7A6E),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_outlined,
                            size: 14,
                            color: Color(0xFF6F7A6E),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            bin['updated_text']?.toString() ?? 'Update 5 mnt lalu',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6F7A6E),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tombol Aksi Jempol (52dp ergonomics)
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (isCritical || isWarning) {
                          _emptyDemoBin(
                            bin['id'] as String,
                            bin['code_name'] as String,
                          );
                        } else {
                          _snack('Status ${bin['code_name']} dalam kondisi aman.');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (isCritical || isWarning)
                            ? const Color(0xFF15803D)
                            : const Color(0xFFE2E7FF),
                        foregroundColor: (isCritical || isWarning)
                            ? Colors.white
                            : const Color(0xFF131B2E),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            (isCritical || isWarning)
                                ? Icons.delete_sweep_rounded
                                : Icons.visibility_outlined,
                            size: 20,
                            color: (isCritical || isWarning)
                                ? Colors.white
                                : const Color(0xFF00652C),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            (isCritical || isWarning)
                                ? 'Kosongkan Sekarang'
                                : 'Pantau Tong Ini',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfileBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final active = _profile?['shift_status'] == 'AKTIF';
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              CircleAvatar(
                radius: 32,
                backgroundColor: const Color(0xFFEAEDFF),
                child: Text(
                  _initials(_profile?['name']?.toString()),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00652C),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _profile?['name'] ?? 'Budi Santoso',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF131B2E),
                ),
              ),
              Text(
                '${_profile?['employee_code'] ?? 'PTG-01'} • Petugas Logistik Sanitasi',
                style: const TextStyle(fontSize: 12, color: Color(0xFF6F7A6E)),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                value: active,
                onChanged: _savingShift
                    ? null
                    : (val) {
                        Navigator.pop(context);
                        _toggleShift(val);
                      },
                title: const Text('Status Shift Kerja'),
                subtitle: Text(
                  active ? 'Pelacakan GPS aktif' : 'Privasi aktif (GPS mati)',
                  style: const TextStyle(fontSize: 12),
                ),
                activeColor: const Color(0xFF15803D),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Keluar Akun', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _logout();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _taskTile(Map<String, dynamic> task) {
    final status = task['status']?.toString() ?? 'WAITING';
    final priority = task['priority']?.toString() ?? 'NORMAL';
    final bin = task['bin'] is Map
        ? Map<String, dynamic>.from(task['bin'] as Map)
        : null;
    final driver = task['driver'] is Map
        ? Map<String, dynamic>.from(task['driver'] as Map)
        : null;
    final uid = AppConfig.isConfigured ? supabase.auth.currentUser?.id : null;
    final mine = task['driver_id'] == uid;

    final color = priority == 'URGENT'
        ? Colors.red
        : priority == 'WARNING'
            ? Colors.orange
            : const Color(0xFF15803D);

    Widget action;
    if (status == 'WAITING') {
      action = ElevatedButton(
        onPressed: () => _claim(task),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF15803D),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: const Text('Ambil'),
      );
    } else if (status == 'LOCKED' && mine) {
      action = ElevatedButton(
        onPressed: () => _complete(task),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF006C4A),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: const Text('Selesai'),
      );
    } else if (status == 'LOCKED') {
      action = Text(
        'Diambil ${driver?['name'] ?? 'petugas lain'}',
        style: TextStyle(fontSize: 11, color: Colors.orange.shade800),
      );
    } else {
      action = const Icon(Icons.check_circle, color: Colors.green);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flag_rounded, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  bin?['code_name']?.toString() ??
                      task['bin_id']?.toString() ??
                      '-',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              action,
            ],
          ),
          const SizedBox(height: 6),
          Text(
            task['note']?.toString() ?? 'Tugas pengosongan tong kampus',
            style: const TextStyle(fontSize: 12, color: Color(0xFF3F493F)),
          ),
          const SizedBox(height: 6),
          Text(
            '${task['id']} • ${bin?['building'] ?? 'Kampus UIM'}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF6F7A6E)),
          ),
        ],
      ),
    );
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
