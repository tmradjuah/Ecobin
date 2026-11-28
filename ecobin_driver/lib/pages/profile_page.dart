import 'package:flutter/material.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../services/supabase_client.dart';
import 'register_page.dart';
import 'admin_bin_page.dart';

class ProfilePage extends StatefulWidget {
  final Map<String, dynamic>? initialProfile;
  final VoidCallback? onShiftChanged;
  final ValueChanged<Map<String, dynamic>>? onProfileUpdated;

  const ProfilePage({
    super.key,
    this.initialProfile,
    this.onShiftChanged,
    this.onProfileUpdated,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _auth = AuthService();
  Map<String, dynamic>? _profile;
  bool _savingShift = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile ?? AuthService.activeProfile;
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    if (!AppConfig.isConfigured) return;
    try {
      final p = await _auth.profile();
      if (p != null && mounted) {
        setState(() => _profile = p);
      }
    } catch (_) {}
  }

  Future<void> _toggleShift() async {
    final currentStatus = _profile?['shift_status'] == 'AKTIF';
    final newStatus = !currentStatus;
    setState(() => _savingShift = true);

    if (!AppConfig.isConfigured) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      final updated = Map<String, dynamic>.from(_profile ?? {});
      updated['shift_status'] = newStatus ? 'AKTIF' : 'NONAKTIF';
      setState(() {
        _profile = updated;
        _savingShift = false;
      });
      widget.onShiftChanged?.call();
      _snack(newStatus
          ? 'Status diubah: Aktif Bekerja (GPS Aktif)'
          : 'Status diubah: Off Shift (Privasi Aktif)');
      return;
    }

    try {
      final result = await supabase.rpc(
        'set_shift_status',
        params: {'p_status': newStatus ? 'AKTIF' : 'NONAKTIF'},
      );
      if (!mounted) return;
      if (result['success'] == true) {
        final updated = Map<String, dynamic>.from(_profile ?? {});
        updated['shift_status'] = newStatus ? 'AKTIF' : 'NONAKTIF';
        setState(() => _profile = updated);
        widget.onShiftChanged?.call();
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

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Konfirmasi Keluar'),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun EcoBin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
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
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (AppConfig.isConfigured) {
        await _auth.logout();
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RegisterPage()),
        (route) => false,
      );
    }
  }

  void _showEditProfileDialog() {
    final nameCtrl = TextEditingController(
      text: _profile?['name']?.toString() ?? '',
    );
    final emailCtrl = TextEditingController(
      text: _profile?['email']?.toString() ?? '',
    );
    final mottoCtrl = TextEditingController(
      text: _profile?['motto']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.manage_accounts_rounded, color: Color(0xFF00652C)),
            SizedBox(width: 8),
            Text(
              'Edit Profil Petugas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap / Panggilan',
                  hintText: 'Contoh: Tamara',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                decoration: InputDecoration(
                  labelText: 'Email Akun Google',
                  hintText: 'Contoh: tamara@gmail.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: mottoCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Motto Petugas',
                  prefixIcon: const Icon(Icons.format_quote_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00652C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final updated = Map<String, dynamic>.from(_profile ?? {});
              if (nameCtrl.text.trim().isNotEmpty) {
                updated['name'] = nameCtrl.text.trim();
              }
              if (emailCtrl.text.trim().isNotEmpty) {
                updated['email'] = emailCtrl.text.trim();
              }
              if (mottoCtrl.text.trim().isNotEmpty) {
                updated['motto'] = mottoCtrl.text.trim();
              }
              setState(() => _profile = updated);
              AuthService.setActiveProfile(updated);
              widget.onProfileUpdated?.call(updated);
              Navigator.pop(ctx);
              _snack('Profil berhasil diperbarui!');
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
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

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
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
    const surfaceContainer = Color(0xFFEAEDFF);
    const surfaceContainerHigh = Color(0xFFE2E7FF);
    const surfaceContainerLow = Color(0xFFF2F3FF);
    const errorColor = Color(0xFFBA1A1A);
    const errorContainer = Color(0xFFFFDAD6);

    final isActive = _profile?['shift_status'] == 'AKTIF';
    final name = _profile?['name']?.toString() ?? 'Budi Santoso';
    final email = _profile?['email']?.toString() ?? 'budi@ecobin.id';
    final motto = _profile?['motto']?.toString() ??
        'Menjaga kampus asri, langkah kecil bernilai ibadah.';
    final shiftStart = _profile?['shift_start']?.toString() ?? '06:00';
    final shiftEnd = _profile?['shift_end']?.toString() ?? '14:00';

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- 1. KARTU PROFIL UTAMA (STITCH STYLE) ---
              Container(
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
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFE8F8F0),
                        Colors.white,
                      ],
                      stops: [0.0, 0.45],
                    ),
                  ),
                  child: Column(
                    children: [
                      // Avatar + Status Badge Overlap
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            radius: 46,
                            backgroundColor: surfaceContainer,
                            backgroundImage: (_profile?['avatar_url'] != null &&
                                    _profile!['avatar_url']
                                        .toString()
                                        .isNotEmpty)
                                ? NetworkImage(
                                    _profile!['avatar_url'].toString(),
                                  )
                                : null,
                            child: (_profile?['avatar_url'] != null &&
                                    _profile!['avatar_url']
                                        .toString()
                                        .isNotEmpty)
                                ? null
                                : Text(
                                    _initials(name),
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: primary,
                                    ),
                                  ),
                          ),
                          Positioned(
                            bottom: -8,
                            child: InkWell(
                              onTap: _savingShift ? null : _toggleShift,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? primary
                                      : const Color(0xFF6F7A6E),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x1F000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isActive
                                          ? Icons.verified_rounded
                                          : Icons.pause_circle_outline_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      isActive ? 'Aktif Bekerja' : 'Off Shift',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Nama Petugas
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Role & Shift Subtitle
                      const Text(
                        'Petugas Kebersihan • Shift Pagi',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Email Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.mail_outline_rounded,
                              size: 16,
                              color: primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              email,
                              style: const TextStyle(
                                fontSize: 13,
                                color: onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Motto Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.eco_rounded,
                            size: 16,
                            color: primaryContainer,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '"$motto"',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: onSurfaceVariant,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Tombol Edit Info Profil
                      OutlinedButton.icon(
                        onPressed: _showEditProfileDialog,
                        icon: const Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: primary,
                        ),
                        label: const Text(
                          'Edit Info Profil',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: primary.withAlpha(80)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // --- 2. JADWAL SHIFT KAMPUS ---
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Shift $shiftStart - $shiftEnd',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // --- 3. PENGATURAN & PREFERENSI ---
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pengaturan & Preferensi',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      'Konfigurasi Operasional',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: outline,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Card Kelompok Pengaturan
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                elevation: 0,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF0F0FA)),
                  ),
                  child: Column(
                    children: [
                    // Item Admin: Panel Admin Kelola Tong
                    ListTile(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminBinPage(),
                          ),
                        );
                      },
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F8F0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: primary,
                          size: 22,
                        ),
                      ),
                      title: const Row(
                        children: [
                          Text(
                            'Panel Admin Tempat Sampah',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: onSurface,
                            ),
                          ),
                        ],
                      ),
                      subtitle: const Text(
                        'Atur jumlah tong, tambah, edit status & volume dummy',
                        style: TextStyle(fontSize: 12, color: outline),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: outline,
                      ),
                    ),
                    const Divider(height: 1, indent: 68),

                    // Item 1: Bantuan & FAQ
                    ListTile(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            title: const Row(
                              children: [
                                Icon(Icons.help_outline_rounded, color: primary),
                                SizedBox(width: 8),
                                Text('Bantuan & FAQ'),
                              ],
                            ),
                            content: const Text(
                              'Panduan Petugas EcoBin:\n\n'
                              '1. Buka halaman Beranda untuk memantau kapasitas tong.\n'
                              '2. Tong dengan tingkat isi ≥80% memerlukan pengosongan segera.\n'
                              '3. Klik tombol "Kosongkan Sekarang" atau "Klaim Tugas" untuk mengunci tugas.\n'
                              '4. Pastikan status "Aktif Bekerja" menyala selama jam operasional.',
                              style: TextStyle(fontSize: 13, height: 1.4),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        );
                      },
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.help_outline_rounded,
                          color: onSurface,
                          size: 22,
                        ),
                      ),
                      title: const Text(
                        'Bantuan & FAQ',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                        ),
                      ),
                      subtitle: const Text(
                        'Panduan penggunaan aplikasi EcoBin',
                        style: TextStyle(fontSize: 12, color: outline),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: outline,
                      ),
                    ),
                    const Divider(height: 1, indent: 68),

                    // Item 2: Tentang Aplikasi
                    ListTile(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            title: const Row(
                              children: [
                                Icon(Icons.info_outline_rounded, color: primary),
                                SizedBox(width: 8),
                                Text('Tentang EcoBin'),
                              ],
                            ),
                            content: const Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'EcoBin Smart Waste Monitoring System',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Versi 2.4.0\n'
                                  'Universitas Islam Madura (UIM)\n'
                                  'Pamekasan, Madura',
                                  style: TextStyle(fontSize: 13, color: onSurfaceVariant),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        );
                      },
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.info_outline_rounded,
                          color: onSurface,
                          size: 22,
                        ),
                      ),
                      title: const Text(
                        'Tentang Aplikasi',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                        ),
                      ),
                      subtitle: const Text(
                        'EcoBin v2.4.0 • Universitas Islam Madura',
                        style: TextStyle(fontSize: 12, color: outline),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'v2.4.0',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
              const SizedBox(height: 24),

              // --- 4. TOMBOL KELUAR DARI AKUN (MERAH LEMBUT) ---
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _confirmLogout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF0F0),
                    foregroundColor: errorColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded, size: 20, color: errorColor),
                      SizedBox(width: 8),
                      Text(
                        'Keluar dari Akun',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: errorColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

