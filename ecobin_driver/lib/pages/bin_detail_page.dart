import 'package:flutter/material.dart';

import '../config.dart';
import '../services/bin_store.dart';
import '../services/supabase_client.dart';
import '../services/task_service.dart';

class BinDetailPage extends StatefulWidget {
  final Map<String, dynamic>? bin;

  const BinDetailPage({super.key, this.bin});

  @override
  State<BinDetailPage> createState() => _BinDetailPageState();
}

class _BinDetailPageState extends State<BinDetailPage> {
  final _taskService = TaskService();
  late Map<String, dynamic> _bin;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _bin = widget.bin != null
        ? Map<String, dynamic>.from(widget.bin!)
        : {
            'id': 'TS-004',
            'code_name': 'Tong TB-04',
            'building': 'Gedung Rektorat Lt. 1, UIM',
            'location_detail': 'Lobby Utama Rektorat',
            'category': 'Anorganik & Plastik',
            'fill_percentage': 96,
            'current_volume_liter': 115,
            'capacity_liter': 120,
            'status': 'KRITIS',
            'detected_time': '10:14 WIB',
            'last_emptied_time': '07:30 WIB',
            'is_online': true,
          };
  }

  Future<void> _confirmEmpty() async {
    setState(() => _isUpdating = true);

    if (!AppConfig.isConfigured) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      setState(() {
        _bin['fill_percentage'] = 5;
        _bin['current_volume_liter'] = 6;
        _bin['status'] = 'AMAN';
        _bin['task_status'] = 'COMPLETED';
        _bin['last_emptied_time'] = 'Baru saja';
        _isUpdating = false;
      });
      BinStore.instance.updateBin(_bin);
      _showSuccessDialog(
        'Berhasil Dikosongkan!',
        '${_bin['code_name']} telah diperbarui menjadi kapasitas 5% (Aman).',
      );
      return;
    }

    try {
      // Panggil RPC jika ada task terkait atau update tabel
      await supabase.from('smart_bins').update({
        'fill_percentage': 5,
        'current_volume_liter': 6,
        'status': 'AMAN',
        'last_emptied_at': DateTime.now().toIso8601String(),
      }).eq('id', _bin['id']);

      if (!mounted) return;
      setState(() {
        _bin['fill_percentage'] = 5;
        _bin['current_volume_liter'] = 6;
        _bin['status'] = 'AMAN';
        _bin['task_status'] = 'COMPLETED';
        _bin['last_emptied_time'] = 'Baru saja';
        _isUpdating = false;
      });
      BinStore.instance.updateBin(_bin);
      _showSuccessDialog(
        'Berhasil Dikosongkan!',
        'Data IoT telah diperbarui ke database Supabase.',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui status: $e')),
        );
      }
    }
  }

  void _reportDamage() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFBA1A1A)),
            SizedBox(width: 8),
            Text('Lapor Kerusakan'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Laporkan kendala fisik atau sensor pada ${_bin['code_name']}:',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F3FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const TextField(
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Contoh: Sensor ultrasonik terhalang atau tutup rusak...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(fontSize: 12, color: Color(0xFF6F7A6E)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Laporan kerusakan berhasil dikirim ke Admin UIM.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Kirim Laporan'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(String title, String desc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF00652C)),
            SizedBox(width: 8),
            Text('Selesai'),
          ],
        ),
        content: Text(desc),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00652C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('Kembali'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Stitch Color Palette
    const surfaceColor = Color(0xFFFAF8FF);
    const onSurface = Color(0xFF131B2E);
    const onSurfaceVariant = Color(0xFF3F493F);
    const outline = Color(0xFF6F7A6E);
    const primary = Color(0xFF00652C);
    const primaryContainer = Color(0xFF15803D);
    const surfaceContainerLow = Color(0xFFF2F3FF);
    const errorColor = Color(0xFFBA1A1A);

    final fill = (_bin['fill_percentage'] as num?)?.toInt() ?? 0;
    final isCritical = fill >= 80;
    final codeName = _bin['code_name']?.toString() ?? 'Tong TB-04';
    final building = _bin['building']?.toString() ?? 'Gedung Rektorat Lt. 1, UIM';
    final category = _bin['category']?.toString() ?? 'Anorganik & Plastik';
    final currentVolume = _bin['current_volume_liter'] ?? 115;
    final capacity = _bin['capacity_liter'] ?? 120;
    final detectedTime = _bin['detected_time'] ?? '10:14 WIB';
    final lastEmptiedTime = _bin['last_emptied_time'] ?? '07:30 WIB';

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: onSurface),
                      onPressed: () => Navigator.pop(context, _bin),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Detail Tong',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),

                // Badge Online
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F8F0),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFA3E7C9)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Online',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- 1. BANNER STATUS KRITIS (JIKA >= 80%) ---
            if (isCritical) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCE8E8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFCDD2)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8D7DA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFC62828),
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kritis: Perlu Segera Dikosongkan',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: onSurface,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Kapasitas melebihi batas 90%',
                            style: TextStyle(
                              fontSize: 12,
                              color: outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: errorColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '$fill%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // --- 2. KARTU UTAMA DETAIL STATUS TONG ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C000000),
                    blurRadius: 18,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Info Tong
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Kategori Chip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAEDFF),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.recycling_rounded,
                                    size: 14,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    category,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Nama Tong
                            Text(
                              codeName,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: onSurface,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),

                            // Lokasi Gedung
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 15,
                                  color: primary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    building,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Persentase & Kapasitas Liter
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: '$fill',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                color: isCritical ? errorColor : primary,
                                letterSpacing: -1,
                              ),
                              children: const [
                                TextSpan(
                                  text: '%',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceContainerLow,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '$currentVolume / $capacity Liter',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: outline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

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
                          minHeight: 7,
                          backgroundColor: const Color(0xFFF2F3FF),
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: Color(0xFFEEF2F6), height: 1),
                  const SizedBox(height: 18),

                  // --- WADAH VISUAL TABUNG TONG SAMPAH REALTIME ---
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FB),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 150,
                      height: 185,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFCFD8DC),
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(begin: fill / 100, end: fill / 100),
                        builder: (context, animValue, _) {
                          final isCrit = animValue >= 0.8;
                          final isWarn = animValue >= 0.7;
                          final barColor = isCrit
                              ? const Color(0xFFBA1A1A)
                              : isWarn
                                  ? const Color(0xFFC34500)
                                  : const Color(0xFF15803D);

                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: animValue.clamp(0.08, 1.0),
                              widthFactor: 1.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  isCrit
                                      ? 'PENUH'
                                      : isWarn
                                          ? 'WASPADA'
                                          : 'AMAN',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- METRIK LOG TELEMETRI SENSOR ---
                  Row(
                    children: [
                      // Card 1: Terdeteksi Penuh
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Terdeteksi Penuh',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: outline,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 16,
                                    color: isCritical
                                        ? errorColor
                                        : outline,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    detectedTime,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Card 2: Pengosongan Lalu
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pengosongan Lalu',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: outline,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.history_rounded,
                                    size: 16,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    lastEmptiedTime,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: onSurface,
                                    ),
                                  ),
                                ],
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
            const SizedBox(height: 16),

            // --- 3. TOMBOL LAPOR RUSAK ---
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: _reportDamage,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: errorColor,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Lapor Rusak',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: errorColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // --- 4. STICKY BOTTOM BUTTON: KONFIRMASI SELESAI DIKOSONGKAN ---
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
            height: 52,
            child: ElevatedButton(
              onPressed: (_isUpdating || _bin['task_status'] == 'LOCKED_BY_OTHER')
                  ? null
                  : _confirmEmpty,
              style: ElevatedButton.styleFrom(
                backgroundColor: _bin['task_status'] == 'LOCKED_BY_OTHER'
                    ? const Color(0xFFE5E7EB)
                    : primary,
                foregroundColor: _bin['task_status'] == 'LOCKED_BY_OTHER'
                    ? const Color(0xFF6B7280)
                    : Colors.white,
                disabledBackgroundColor: const Color(0xFFE5E7EB),
                disabledForegroundColor: const Color(0xFF6B7280),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isUpdating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : _bin['task_status'] == 'LOCKED_BY_OTHER'
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Ditugaskan kepada ${_bin['locked_by'] ?? 'Petugas Lain'}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Konfirmasi Selesai Dikosongkan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.2,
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
}

