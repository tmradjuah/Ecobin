import 'package:flutter/material.dart';

import '../config.dart';
import '../services/supabase_client.dart';
import '../services/task_service.dart';
import 'bin_detail_page.dart';

class NotificationPage extends StatefulWidget {
  final VoidCallback? onTaskClaimed;

  const NotificationPage({super.key, this.onTaskClaimed});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final _taskService = TaskService();

  // Active filter chip: 0: Semua (3), 1: Bisa Diambil, 2: Tugas Saya, 3: Terkunci
  int _selectedFilter = 0;

  // Task simulation state
  late List<Map<String, dynamic>> _tasks;

  @override
  void initState() {
    super.initState();
    _initTasks();
  }

  void _initTasks() {
    _tasks = [
      {
        'id': 'TSK-001',
        'bin_id': 'TS-001',
        'bin_name': 'Kantin Utama – Area Barat',
        'location': 'Lantai 1 (Lobby Depan)',
        'category': 'Organik',
        'fill_percentage': 95,
        'priority': 'URGENT',
        'time_ago': '12 mnt lalu',
        'status': 'WAITING', // WAITING, LOCKED_BY_ME, LOCKED_BY_OTHER
        'locked_by': null,
        'locked_code': null,
        'locked_time': null,
      },
      {
        'id': 'TSK-002',
        'bin_id': 'TS-002',
        'bin_name': 'Gedung A – Lantai 1',
        'location': 'Lantai 1 (Lobby)',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 92,
        'priority': 'URGENT',
        'time_ago': '18 mnt lalu',
        'status': 'LOCKED_BY_OTHER',
        'locked_by': 'Ahmad Fauzi',
        'locked_code': 'PTG-02',
        'locked_time': '10:15 WIB (5 menit lalu)',
      },
      {
        'id': 'TSK-003',
        'bin_id': 'TS-003',
        'bin_name': 'Gedung B – Perpustakaan',
        'location': 'Lantai 2',
        'category': 'Kertas & Plastik',
        'fill_percentage': 82,
        'priority': 'WARNING',
        'time_ago': '35 mnt lalu',
        'status': 'WAITING',
        'locked_by': null,
        'locked_code': null,
        'locked_time': null,
      },
    ];
  }

  Future<void> _claimTask(Map<String, dynamic> task) async {
    if (task['status'] == 'LOCKED_BY_OTHER') {
      _showCollisionDialog(
        task['bin_name'],
        task['locked_by'] ?? 'Petugas Lain',
      );
      return;
    }

    if (AppConfig.isConfigured) {
      try {
        final result = await _taskService.claim(task['id']);
        if (result['code'] == 'TASK_ALREADY_LOCKED') {
          _showCollisionDialog(
            task['bin_name'],
            'Petugas lain',
          );
          return;
        }
      } catch (_) {}
    }

    setState(() {
      task['status'] = 'LOCKED_BY_ME';
      task['locked_by'] = 'Budi Santoso';
    });

    widget.onTaskClaimed?.call();

    _showToast(
      'Tugas Berhasil Diambil!',
      'Anda resmi mengunci ${task['bin_name']} (Atomic Lock Aktif).',
    );
  }

  void _openBinDetail(Map<String, dynamic> task) async {
    final binData = {
      'id': task['bin_id'] ?? task['id'] ?? 'TS-001',
      'code_name': task['bin_name'] ?? 'Tong Kampus',
      'building': task['location'] ?? 'Kampus UIM',
      'location_detail': task['location'] ?? 'Lantai 1',
      'category': task['category'] ?? 'Organik',
      'fill_percentage': task['fill_percentage'] ?? 95,
      'status': (task['fill_percentage'] as num? ?? 0) >= 80 ? 'KRITIS' : 'AMAN',
      'current_volume_liter':
          (((task['fill_percentage'] as num? ?? 90) / 100) * 120).round(),
      'capacity_liter': 120,
      'detected_time': task['time_ago'] ?? '12 mnt lalu',
      'last_emptied_time': '07:30 WIB',
      'is_online': true,
    };

    final res = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BinDetailPage(bin: binData)),
    );

    if (res != null && mounted) {
      setState(() {
        final fill = (res['fill_percentage'] as num?)?.toInt() ?? 0;
        task['fill_percentage'] = fill;
        if (fill <= 10) {
          task['status'] = 'COMPLETED';
          task['priority'] = 'NORMAL';
          task['time_ago'] = 'Baru saja';
        }
      });
      widget.onTaskClaimed?.call();
    }
  }

  void _runCollisionTest() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.bolt_rounded, color: Color(0xFFC34500)),
            SizedBox(width: 8),
            Text('Simulasi Bentrokan Tugas'),
          ],
        ),
        content: const Text(
          'Simulator akan menembakkan 2 permintaan klaim tugas secara bersamaan:\n\n'
          '• Petugas Ahmad Fauzi (Request #1, ms: 100)\n'
          '• Petugas Budi Santoso (Request #2, ms: 102)\n\n'
          'Hasil uji Atomic Lock PostgreSQL Mutex:\n'
          '✓ Ahmad Fauzi: BERHASIL MENGUNCI\n'
          '✗ Budi Santoso: DITOLAK (TASK_ALREADY_LOCKED)',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _tasks[0]['status'] = 'LOCKED_BY_OTHER';
                _tasks[0]['locked_by'] = 'Ahmad Fauzi';
                _tasks[0]['locked_code'] = 'PTG-02';
                _tasks[0]['locked_time'] = 'Baru saja';
              });
              _showCollisionDialog(
                _tasks[0]['bin_name'],
                'Ahmad Fauzi (PTG-02)',
              );
            },
            child: const Text('Jalankan Tes'),
          ),
        ],
      ),
    );
  }

  void _showCollisionDialog(String binName, String lockedBy) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: Color(0xFFBA1A1A)),
            SizedBox(width: 8),
            Text('Pencegahan Bentrokan!'),
          ],
        ),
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

  void _showToast(String title, String desc) {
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

  @override
  Widget build(BuildContext context) {
    // Stitch Theme Palette
    const surfaceColor = Color(0xFFFAF8FF);
    const onSurface = Color(0xFF131B2E);
    const onSurfaceVariant = Color(0xFF3F493F);
    const outline = Color(0xFF6F7A6E);
    const primary = Color(0xFF00652C);
    const primaryContainer = Color(0xFF15803D);
    const secondaryContainer = Color(0xFF82F5C1);
    const onSecondaryContainer = Color(0xFF00714E);
    const surfaceContainer = Color(0xFFEAEDFF);
    const surfaceContainerHigh = Color(0xFFE2E7FF);
    const surfaceContainerLow = Color(0xFFF2F3FF);
    const errorColor = Color(0xFFBA1A1A);
    const errorContainer = Color(0xFFFFDAD6);
    const tertiaryContainer = Color(0xFFC34500);

    final myTasksCount =
        _tasks.where((t) => t['status'] == 'LOCKED_BY_ME').length;

    // Filter tasks
    List<Map<String, dynamic>> displayedTasks = _tasks;
    if (_selectedFilter == 1) {
      displayedTasks = _tasks.where((t) => t['status'] == 'WAITING').toList();
    } else if (_selectedFilter == 2) {
      displayedTasks =
          _tasks.where((t) => t['status'] == 'LOCKED_BY_ME').toList();
    } else if (_selectedFilter == 3) {
      displayedTasks =
          _tasks.where((t) => t['status'] == 'LOCKED_BY_OTHER').toList();
    }

    final urgentTasks =
        displayedTasks.where((t) => t['priority'] == 'URGENT').toList();
    final warningTasks =
        displayedTasks.where((t) => t['priority'] == 'WARNING').toList();

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- 1. HEADER HALAMAN NOTIFIKASI & TUGAS ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD3FFD5),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.notifications_active_outlined,
                        size: 24,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi & Tugas',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pencegahan Bentrokan Penjemputan',
                          style: TextStyle(
                            fontSize: 12,
                            color: onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Tombol "Tes Bentrok"
                  OutlinedButton.icon(
                    onPressed: _runCollisionTest,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC34500),
                      side: const BorderSide(color: Color(0xFFFFB74D)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                    ),
                    icon: const Icon(Icons.flash_on_rounded, size: 14),
                    label: const Text(
                      'Tes Bentrok',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // --- 2. BANNER SLA: 1 TONG = 1 TUGAS = 1 PETUGAS ---
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F8F0),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFA3E7C9)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 16,
                          color: primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          '1 Tong = 1 Tugas = 1 Petugas',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () {
                        setState(() => _selectedFilter = 2);
                      },
                      child: Text(
                        'Lihat Tugas Saya ($myTasksCount)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: primary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // --- 3. FILTER CHIP HORIZONTAL ---
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(0, 'Semua (${_tasks.length})', null),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      1,
                      'Bisa Diambil',
                      const Color(0xFF15803D),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      2,
                      'Tugas Saya',
                      const Color(0xFF1976D2),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      3,
                      'Terkunci',
                      const Color(0xFF9E9E9E),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // --- 4. SEKSI PRIORITAS TINGGI (URGENT) ---
              if (urgentTasks.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'PRIORITAS TINGGI',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: errorColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: errorContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'URGENT',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: errorColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Real-time Sync',
                      style: TextStyle(fontSize: 11, color: outline),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...urgentTasks.map((t) => _buildTaskNotificationCard(t)),
                const SizedBox(height: 18),
              ],

              // --- 5. SEKSI PERLU DIPANTAU (WARNING) ---
              if (warningTasks.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'PERLU DIPANTAU',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: tertiaryContainer,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDBCE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'WARNING',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF9A3500),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Ambang Batas 80%',
                      style: TextStyle(fontSize: 11, color: outline),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...warningTasks.map((t) => _buildTaskNotificationCard(t)),
                const SizedBox(height: 18),
              ],

              // --- 6. EDUKASI: MEKANISME DATABASE ATOMIC LOCK ---
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFDDE3EA),
                    style: BorderStyle.solid,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD3FFD5),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          'i',
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: 'Mekanisme Database Atomic Lock: ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                            height: 1.4,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  'Setiap penugasan mengunci entitas tempat sampah secara eksklusif. Begitu petugas mengklik ',
                              style: TextStyle(
                                fontWeight: FontWeight.normal,
                                color: onSurfaceVariant,
                              ),
                            ),
                            TextSpan(
                              text: 'Ambil Tugas',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                            TextSpan(
                              text:
                                  ', status di-lock di server sehingga petugas lain yang mencoba mengambilnya secara paralel akan ditolak otomatis.',
                              style: TextStyle(
                                fontWeight: FontWeight.normal,
                                color: onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(int index, String label, Color? dotColor) {
    final isSelected = _selectedFilter == index;
    const primary = Color(0xFF15803D);

    return InkWell(
      onTap: () => setState(() => _selectedFilter = index),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primary : const Color(0xFFE2E7FF),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF131B2E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskNotificationCard(Map<String, dynamic> task) {
    final isUrgent = task['priority'] == 'URGENT';
    final isLockedByOther = task['status'] == 'LOCKED_BY_OTHER';
    final isLockedByMe = task['status'] == 'LOCKED_BY_ME';
    final fill = task['fill_percentage'] as int;

    // Card border / accent styling
    Color cardBorder = isLockedByOther
        ? const Color(0xFFFFD54F) // Amber border when locked by other
        : isUrgent
            ? const Color(0xFFFFCDD2) // Red tint border when urgent
            : const Color(0xFFFFE082); // Amber warning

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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openBinDetail(task),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              // Icon Container
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isLockedByOther
                      ? const Color(0xFFF2F3FF)
                      : isUrgent
                          ? const Color(0xFFFFECEB)
                          : const Color(0xFFFFF8E1),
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
                            : const Color(0xFFC34500),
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
                      task['bin_name'],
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
                        if (isLockedByOther)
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
                                  'Sudah Diambil • ${task['locked_by']}',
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
                              color: const Color(0xFFFFF4E5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              '• Menunggu Penjemputan',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFC34500),
                              ),
                            ),
                          ),

                        Text(
                          '$fill% ${isUrgent ? 'penuh' : 'hampir penuh'}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: isUrgent
                                ? const Color(0xFFBA1A1A)
                                : const Color(0xFFC34500),
                          ),
                        ),
                        Text(
                          '• ${task['time_ago']}',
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
                        Text(
                          task['location'],
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6F7A6E),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Code Tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F3FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  task['bin_id'],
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

          // Meter Progress Bar (height 6dp)
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fill / 100,
              minHeight: 6,
              backgroundColor: const Color(0xFFF2F3FF),
              valueColor: AlwaysStoppedAnimation<Color>(
                isUrgent ? const Color(0xFFBA1A1A) : const Color(0xFFC34500),
              ),
            ),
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
                          'Tugas sedang ditangani oleh Petugas ${task['locked_by']} (${task['locked_code']})',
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
                    'Terkunci sejak ${task['locked_time']}. Tidak dapat diambil oleh petugas lain.',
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

          // Tombol Aksi
          SizedBox(
            height: 46,
            child: isLockedByOther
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
                            'Ditugaskan kepada ${task['locked_by']}',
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
                        onPressed: () {
                          _showToast(
                            'Tugas Diselesaikan',
                            'Tong telah ditandai kosong (5%).',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF006C4A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded,
                            size: 18),
                        label: const Text(
                          'Tandai Selesai Dikosongkan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: () => _claimTask(task),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text(
                          'Ambil Tugas',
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
);
  }
}

