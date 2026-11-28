import 'package:flutter/material.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../services/bin_service.dart';
import '../services/bin_store.dart';
import '../services/supabase_client.dart';
import '../services/task_service.dart';
import 'register_page.dart';
import 'profile_page.dart';
import 'notification_page.dart';
import 'bin_detail_page.dart';
import 'admin_bin_page.dart';

class HomePage extends StatefulWidget {
  final Map<String, dynamic>? initialProfile;
  const HomePage({super.key, this.initialProfile});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _auth = AuthService();
  final _binService = BinService();
  final _taskService = TaskService();
  final _binStore = BinStore.instance;

  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _taskList = [];
  bool _savingShift = false;
  int _currentTabIndex = 0;

  List<Map<String, dynamic>> get _demoBins => _binStore.bins;

  @override
  void initState() {
    super.initState();
    _binStore.addListener(_onStoreChanged);
    _initDemoData();
    _load();
  }

  @override
  void dispose() {
    _binStore.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  void _initDemoData() {
    _profile = widget.initialProfile ?? AuthService.activeProfile;
  }

  Future<void> _load() async {
    if (!AppConfig.isConfigured) {
      if (widget.initialProfile != null || _profile != null) {
        return;
      }
      _profile = AuthService.activeProfile;
      return;
    }
    try {
      final profile = await _auth.profile();
      final tasks = await _taskService.fetch();
      if (!mounted) return;
      setState(() {
        _profile = profile;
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
      _snack(
        value
            ? 'Shift Aktif: GPS Pelacakan Aktif'
            : 'Shift Nonaktif: Privasi Dijaga',
      );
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
      _showSuccessDialog(
        'Tugas Berhasil Diklaim',
        'Anda telah mengunci tugas ini (Atomic Lock aktif).',
      );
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
      _showSuccessDialog(
        'Status Diperbarui!',
        'Data IoT telah diperbarui ke status aman.',
      );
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

  Future<void> _claimBinTask(Map<String, dynamic> bin) async {
    final binId = (bin['id'] ?? bin['bin_id']).toString();
    final binName =
        (bin['code_name'] ?? bin['bin_name'] ?? 'Tong Sampah').toString();
    if (bin['task_status'] == 'LOCKED_BY_OTHER') {
      return;
    }

    if (AppConfig.isConfigured && bin['task_id'] != null) {
      try {
        final result = await _taskService.claim(bin['task_id'].toString());
        if (result['code'] == 'TASK_ALREADY_LOCKED') {
          _showCollisionDialog(
            binName,
            'Petugas lain',
          );
          return;
        }
      } catch (_) {}
    }

    _binStore.claimTask(
      binId,
      driverName: _profile?['name'] ?? 'Budi Santoso',
      driverCode: _profile?['employee_code'] ?? 'PTG-01',
    );

    _showSuccessDialog(
      'Tugas Berhasil Diambil!',
      'Anda resmi mengunci $binName (Atomic Lock Aktif).',
    );
  }

  void _openBinDetail(Map<String, dynamic> bin) async {
    if (bin['task_status'] == 'LOCKED_BY_OTHER') {
      return;
    }

    final binData = {
      'id': bin['id'] ?? bin['bin_id'] ?? 'TS-001',
      'code_name': bin['code_name'] ?? bin['bin_name'] ?? 'Tong Kampus',
      'building': bin['building'] ?? bin['location'] ?? 'Kampus UIM',
      'location_detail':
          bin['location_detail'] ?? bin['location'] ?? 'Lantai 1',
      'category': bin['category'] ?? 'Organik',
      'fill_percentage': bin['fill_percentage'] ?? 95,
      'status': (bin['fill_percentage'] as num? ?? 0) >= 80 ? 'KRITIS' : 'AMAN',
      'current_volume_liter':
          (((bin['fill_percentage'] as num? ?? 90) / 100) * 120).round(),
      'capacity_liter': 120,
      'detected_time': bin['updated_text'] ?? bin['time_ago'] ?? '12 mnt lalu',
      'last_emptied_time': '07:30 WIB',
      'is_online': true,
    };

    final res = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BinDetailPage(bin: binData)),
    );

    if (res != null && mounted) {
      _binStore.updateBin(res);
    }
  }

  void _showCollisionDialog(String binName, String lockedBy) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFDAD6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_rounded, color: Color(0xFFBA1A1A)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Atomic Mutex: $binName sedang dikunci oleh $lockedBy.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF93000A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Sistem EcoBin mencegah dua petugas mengambil tugas yang sama. Anda dapat memilih tugas penjemputan lainnya.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF3F493F)),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Paham'),
          ),
        ],
      ),
    );
  }

  Future<void> _emptyDemoBin(String binId, String name) async {
    _binStore.completeTask(binId);
    _showSuccessDialog(
      'Tugas Diselesaikan',
      '$name telah ditandai kosong (5%).',
    );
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
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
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
      MaterialPageRoute(builder: (_) => const RegisterPage()),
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
    const surfaceContainerHigh = Color(0xFFE2E7FF);
    const surfaceContainerLow = Color(0xFFF2F3FF);
    const errorContainer = Color(0xFFFFDAD6);
    const errorColor = Color(0xFFBA1A1A);

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: _currentTabIndex == 0
          ? PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 8,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Brand Logo & UIM Chip
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: secondaryContainer.withAlpha(90),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.recycling_rounded,
                                  color: primary,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'EcoBin',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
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
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'UIM',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: onSecondaryContainer,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Action Buttons: Admin & Profile Avatar
                        Row(
                          children: [
                            // Tombol Admin Kelola Tong
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AdminBinPage(),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: primary.withAlpha(50),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.tune_rounded,
                                      size: 14,
                                      color: primary,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Kelola Tong',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Profile Avatar
                            InkWell(
                              onTap: () => setState(() => _currentTabIndex = 2),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: primary.withAlpha(70),
                                    width: 1.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 15,
                                  backgroundColor: surfaceContainerHigh,
                                  backgroundImage:
                                      _profile?['avatar_url'] != null &&
                                          _profile!['avatar_url']
                                              .toString()
                                              .isNotEmpty
                                      ? NetworkImage(
                                          _profile!['avatar_url'].toString(),
                                        )
                                      : null,
                                  child:
                                      _profile?['avatar_url'] == null ||
                                          _profile!['avatar_url'].toString().isEmpty
                                      ? Text(
                                          _initials(_profile?['name']?.toString()),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: primary,
                                          ),
                                        )
                                      : null,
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
            )
          : null,
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          SafeArea(
              bottom: false,
              child: StreamBuilder<List<Map<String, dynamic>>>(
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        // 1. Sapaan Petugas & Header Ringkas (Stitch Style)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                    _profile?['name']?.toString() ??
                                        'Budi Santoso',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: onSurface,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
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
                                          size: 14,
                                          color: primary,
                                        ),
                                        SizedBox(width: 5),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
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

                        // 4. DAFTAR TEMPAT SAMPAH KAMPUS
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Daftar Tempat Sampah Kampus',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: onSurface,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: criticalCount > 0
                                        ? errorColor
                                        : primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$totalCount Unit',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Prioritas pengosongan dan pemantauan kapasitas sensor IoT.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Render semua tong sampah secara langsung
                        if (bins.isEmpty)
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
                                  'Tidak Ada Tempat Sampah',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...bins.map(
                            (bin) => _buildStitchBinCard(bin),
                          ),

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
            ),
            NotificationPage(onTaskClaimed: _load),
            ProfilePage(
              initialProfile: _profile,
              onProfileUpdated: (updated) {
                setState(() => _profile = updated);
              },
              onShiftChanged: _load,
            ),
          ],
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
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifikasi',
                  badgeText: '${_binStore.totalCount}',
                  isSelected: _currentTabIndex == 1,
                  onTap: () {
                    setState(() => _currentTabIndex = 1);
                  },
                ),
                _buildNavItem(
                  icon: Icons.person_outline_rounded,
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
    final isCompleted = bin['task_status'] == 'COMPLETED' || fill <= 10;
    final isUrgent = fill >= 80 && !isCompleted;
    final isLockedByOther =
        bin['task_status'] == 'LOCKED_BY_OTHER' && !isCompleted;
    final isLockedByMe = bin['task_status'] == 'LOCKED_BY_ME' && !isCompleted;
    final isWaiting =
        (bin['task_status'] == 'WAITING' || bin['task_status'] == null) &&
            !isCompleted;

    // Card border / accent styling persis notification_page.dart
    final Color cardBorder = isCompleted
        ? const Color(0xFFA3E7C9) // Green border when completed
        : isLockedByOther
            ? const Color(0xFFFFD54F) // Amber border when locked by other
            : isUrgent
                ? const Color(0xFFFFCDD2) // Red tint border when urgent
                : const Color(0xFFE2E7FF); // Soft blue border

    final Color accentColor = isCompleted
        ? const Color(0xFF00652C)
        : isLockedByOther
            ? const Color(0xFF6F7A6E)
            : isUrgent
                ? const Color(0xFFBA1A1A)
                : const Color(0xFF15803D);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: AbsorbPointer(
        absorbing: isLockedByOther,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: isLockedByOther ? null : () => _openBinDetail(bin),
            child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon Container (42x42 persis notification_page)
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isLockedByOther
                            ? const Color(0xFFF2F3FF)
                            : isLockedByMe
                            ? const Color(0xFFFFECEB)
                            : isUrgent
                            ? const Color(0xFFFFECEB)
                            : const Color(0xFFD3FFD5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          isLockedByOther
                              ? Icons.lock_outline_rounded
                              : isUrgent
                              ? Icons.delete_outline_rounded
                              : Icons.recycling_rounded,
                          size: 22,
                          color: isLockedByOther
                              ? const Color(0xFF6F7A6E)
                              : isUrgent
                              ? const Color(0xFFBA1A1A)
                              : const Color(0xFF00652C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Title & Badges
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bin['code_name']?.toString() ?? '-',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF131B2E),
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Status pill row
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (isCompleted)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD3FFD5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 11,
                                        color: Color(0xFF00652C),
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Selesai Dikosongkan',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF00652C),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (isLockedByOther)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF2F3FF),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.lock_rounded,
                                        size: 11,
                                        color: Color(0xFF3F493F),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Sudah Diambil • ${bin['locked_by']}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF3F493F),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (isLockedByMe)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD3FFD5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 11,
                                        color: Color(0xFF00652C),
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Sedang Anda Kerjakan',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF00652C),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUrgent
                                        ? const Color(0xFFFFDAD6)
                                        : const Color(0xFFD3FFD5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isUrgent
                                            ? Icons.error_outline_rounded
                                            : Icons.check_circle_rounded,
                                        size: 11,
                                        color: isUrgent
                                            ? const Color(0xFFBA1A1A)
                                            : const Color(0xFF00652C),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isUrgent
                                            ? 'Segera Dikosongkan'
                                            : 'Kondisi Aman',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isUrgent
                                              ? const Color(0xFFBA1A1A)
                                              : const Color(0xFF00652C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              Text(
                                '$fill% ${isUrgent ? 'penuh' : 'kapasitas'}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                              Text(
                                '• ${bin['updated_text'] ?? "2 mnt lalu"}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF6F7A6E),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Location
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: Color(0xFF6F7A6E),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${bin['location_detail'] ?? bin['building'] ?? '-'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6F7A6E),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Code Tag (misal TS-001)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F3FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        bin['id']?.toString() ?? 'TS-001',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF6F7A6E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Meter Progress Bar dengan Animasi Penurunan Volume Halus
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(begin: fill / 100, end: fill / 100),
                  builder: (context, animValue, _) {
                    final barColor = animValue >= 0.8
                        ? const Color(0xFFBA1A1A)
                        : animValue >= 0.7
                            ? const Color(0xFFC34500)
                            : const Color(0xFF15803D);
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: animValue,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFF2F3FF),
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Warning Alert Box jika Terkunci oleh Petugas Lain
                if (isLockedByOther) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF9E6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              size: 14,
                              color: Color(0xFF795548),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Tugas sedang ditangani oleh Petugas ${bin['locked_by']} (${bin['locked_code'] ?? 'PTG-02'})',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5D4037),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Terkunci sejak ${bin['locked_time'] ?? 'Baru saja'}. Tidak dapat diambil oleh petugas lain.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6D4C41),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Tombol Aksi (Persis notification_page.dart)
                SizedBox(
                  height: 46,
                  child: isCompleted
                      ? Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFD3FFD5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: Color(0xFF00652C),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Sudah Dikosongkan (Kapasitas 5%)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF00652C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : isLockedByOther
                      ? Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5E7EB),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 16,
                                  color: Color(0xFF6B7280),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Ditugaskan kepada ${bin['locked_by']}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : isLockedByMe
                      ? ElevatedButton.icon(
                          onPressed: () => _emptyDemoBin(
                            bin['id'] as String,
                            bin['code_name'] as String,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF006C4A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Tandai Selesai Dikosongkan',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : (isUrgent && isWaiting)
                      ? ElevatedButton.icon(
                          onPressed: () => _claimBinTask(bin),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF15803D),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.bookmark_add_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Ambil Tugas',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => _openBinDetail(bin),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAEDFF),
                            foregroundColor: const Color(0xFF131B2E),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text(
                            'Pantau Tong Ini',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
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
                activeThumbColor: const Color(0xFF15803D),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Keluar Akun',
                  style: TextStyle(color: Colors.red),
                ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text('Ambil'),
      );
    } else if (status == 'LOCKED' && mine) {
      action = ElevatedButton(
        onPressed: () => _complete(task),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF006C4A),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            final binMap =
                bin ??
                {
                  'id': task['bin_id'] ?? task['id'],
                  'code_name': task['bin_id'] ?? 'Tong TB',
                  'building': task['note'] ?? 'Kampus UIM',
                  'location_detail': 'Kampus UIM',
                  'category': 'Umum',
                  'fill_percentage': 90,
                  'status': 'KRITIS',
                };
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BinDetailPage(bin: binMap)),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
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
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    action,
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  task['note']?.toString() ?? 'Tugas pengosongan tong kampus',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF3F493F),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${task['id']} • ${bin?['building'] ?? 'Kampus UIM'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6F7A6E),
                  ),
                ),
              ],
            ),
          ),
        ),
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
