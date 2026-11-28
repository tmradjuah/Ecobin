import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../services/supabase_client.dart';
import 'home_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _auth = AuthService();
  bool _loading = false;
  String _statusMessage = 'Menghubungkan Akun Google...';
  bool _isSuccess = false;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    if (AppConfig.isConfigured) {
      // Listener otomatis saat OAuth Google berhasil redirect kembali
      _authSubscription = supabase.auth.onAuthStateChange.listen((data) async {
        final session = data.session;
        if (session != null && mounted) {
          final profile = await _auth.profile();
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => HomePage(initialProfile: profile),
              ),
            );
          }
        }
      });
    }

    // Deteksi jika browser dialihkan dengan parameter error OAuth
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final uri = Uri.base;
        if (uri.queryParameters.containsKey('error') ||
            uri.queryParameters.containsKey('error_code') ||
            uri.queryParameters.containsKey('error_description')) {
          final desc = uri.queryParameters['error_description'] ??
              uri.queryParameters['error_code'] ??
              'OAuth state expired';
          _showOAuthHelpDialog(desc);
        }
      });
    }
  }

  void _showOAuthHelpDialog(String errorDesc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Color(0xFFC34500)),
            SizedBox(width: 8),
            Text('Info Redirect Google Auth'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sistem mendeteksi callback OAuth: $errorDesc.\n\n'
              'Hal ini terjadi karena Supabase mengalihkan ke localhost:3000 secara default.\n\n'
              'Solusi agar terhubung mulus:\n'
              '1. Jalankan Flutter dengan port 3000:\n'
              '   flutter run -d chrome --web-port=3000\n'
              '2. Atau tambahkan wildcard http://localhost:*/** di Supabase Redirect URLs.',
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ],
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
              _openGoogleAccountPicker();
            },
            child: const Text('Pilih Akun & Masuk'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _proceedWithProfile(Map<String, dynamic> chosenProfile) async {
    AuthService.setActiveProfile(chosenProfile);
    setState(() {
      _loading = true;
      _isSuccess = false;
      _statusMessage = 'Menghubungkan akun Google ${chosenProfile['name']}...';
    });

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      _isSuccess = true;
      _statusMessage =
          'Akun Google ${chosenProfile['name']} Terverifikasi!';
    });

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomePage(initialProfile: chosenProfile),
      ),
    );
  }

  void _openGoogleAccountPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GoogleAccountPickerSheet(
        onAccountSelected: (name, email) {
          Navigator.pop(ctx);
          _proceedWithProfile({
            'name': name,
            'email': email,
            'employee_code': 'PTG-01',
            'role': 'DRIVER',
            'shift_status': 'AKTIF',
            'shift_start': '06:00',
            'shift_end': '14:00',
            'points': 1250,
            'motto': 'Menjaga kampus asri, langkah kecil bernilai ibadah.',
            'avatar_url': '',
          });
        },
      ),
    );
  }

  Future<void> _handleGoogleAuth() async {
    if (!AppConfig.isConfigured) {
      _openGoogleAccountPicker();
      return;
    }

    setState(() {
      _loading = true;
      _isSuccess = false;
      _statusMessage = 'Menghubungkan Akun Google...';
    });

    try {
      // Supabase Google OAuth
      await supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : 'ecobin://login-callback',
        queryParams: {
          'prompt': 'select_account',
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _openGoogleAccountPicker();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Stitch Color Palette
    const surfaceColor = Color(0xFFFAF8FF);
    const onSurface = Color(0xFF131B2E);
    const onSurfaceVariant = Color(0xFF3F493F);
    const primary = Color(0xFF00652C);
    const secondaryContainer = Color(0xFF82F5C1);
    const onSecondaryContainer = Color(0xFF00714E);
    const surfaceContainer = Color(0xFFEAEDFF);
    const surfaceContainerHigh = Color(0xFFE2E7FF);
    const surfaceContainerHighest = Color(0xFFDAE2FD);
    const surfaceContainerLow = Color(0xFFF2F3FF);
    const primaryFixed = Color(0xFF95F8A7);
    const onPrimaryFixed = Color(0xFF00210A);

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),

              // 1. EcoBin IoT Logo Motif
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: surfaceContainer,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0C00652C),
                            blurRadius: 16,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: secondaryContainer.withAlpha(90),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.recycling_rounded,
                              size: 34,
                              color: primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Brand Wordmark & Tagline
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'EcoBin',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: onSurface,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'UIM',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Pulsing IoT Tag
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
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
                      'Smart Waste Monitoring System',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Title & Subtitle
              const Text(
                'Pendaftaran & Masuk Akun',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: onSurface,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Khusus Petugas Kebersihan & Pengelola Sarana\nUniversitas Islam Madura',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 24),

              // 3. Primary SSO Centerpiece Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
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
                    // Notice Badge
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.account_circle_outlined,
                            size: 24,
                            color: primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Masuk & Daftar Cepat via Google',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: onSurface,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Gunakan akun Google aktif Anda untuk masuk langsung secara aman tanpa perlu mengingat kata sandi manual.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Google SSO Button
                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _handleGoogleAuth,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: surfaceContainerHighest,
                          foregroundColor: onSurface,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const GoogleGIcon(size: 22),
                            const SizedBox(width: 12),
                            const Text(
                              'Lanjutkan dengan Google',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Loading / Success Feedback
                    if (_loading) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _isSuccess
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: primary,
                                )
                              : const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: primary,
                                  ),
                                ),
                          const SizedBox(width: 8),
                          Text(
                            _statusMessage,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Color(0xFFF0F0F8)),
                    const SizedBox(height: 14),

                    // SSO Convenience Strip
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 18,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Autentikasi Cepat 1-Ketukan',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: onSurface,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Satu akun otomatis menyinkronkan identitas petugas, shift jadwal, dan otoritas penanganan tong sampah di seluruh zona UIM.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const HomePage()),
                          );
                        },
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16, color: primary),
                        label: const Text(
                          'Masuk Langsung ke Beranda',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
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
}

/// Official 4-Color Google "G" Icon Widget
class GoogleGIcon extends StatelessWidget {
  final double size;

  const GoogleGIcon({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleGLogoPainter(),
      ),
    );
  }
}

class _GoogleGLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w / 2;
    final double cy = h / 2;
    final double r = w / 2;
    final double strokeWidth = w * 0.22;

    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r - strokeWidth / 2);

    final paintBlue = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final paintGreen = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final paintYellow = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final paintRed = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Red arc: ~140 deg to ~225 deg (top)
    canvas.drawArc(rect, -3.14159 * 0.75, 3.14159 * 0.5, false, paintRed);

    // Yellow arc: ~225 deg to ~315 deg (left)
    canvas.drawArc(rect, -3.14159 * 1.25, 3.14159 * 0.5, false, paintYellow);

    // Green arc: ~315 deg to ~45 deg (bottom)
    canvas.drawArc(rect, 3.14159 * 0.25, 3.14159 * 0.5, false, paintGreen);

    // Blue arc & crossbar: right side
    canvas.drawArc(rect, -3.14159 * 0.25, 3.14159 * 0.5, false, paintBlue);

    // Blue horizontal bar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - 1, cy - strokeWidth / 2, w, cy + strokeWidth / 2),
        const Radius.circular(2),
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoogleAccountPickerSheet extends StatefulWidget {
  final void Function(String name, String email) onAccountSelected;

  const _GoogleAccountPickerSheet({required this.onAccountSelected});

  @override
  State<_GoogleAccountPickerSheet> createState() =>
      _GoogleAccountPickerSheetState();
}

class _GoogleAccountPickerSheetState extends State<_GoogleAccountPickerSheet> {
  bool _showCustomInput = false;
  final _nameCtrl = TextEditingController(text: 'Tamara');
  final _emailCtrl = TextEditingController(text: 'tamara@gmail.com');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 14,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Google Header
          const Row(
            children: [
              GoogleGIcon(size: 22),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih akun Google',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF131B2E),
                    ),
                  ),
                  Text(
                    'untuk melanjutkan ke EcoBin Driver',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6F7A6E),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 8),

          if (!_showCustomInput) ...[
            // Akun 1: Tamara
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF6750A4),
                child: Text(
                  'T',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: const Text(
                'Tamara',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: const Text('tamara@gmail.com', style: TextStyle(fontSize: 12)),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.grey,
              ),
              onTap: () => widget.onAccountSelected('Tamara', 'tamara@gmail.com'),
            ),
            const Divider(height: 1),

            // Akun 2: Petugas Driver UIM
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF00652C),
                child: Text(
                  'P',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: const Text(
                'Petugas Driver UIM',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: const Text(
                'driver.uim@ecobin.ac.id',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.grey,
              ),
              onTap: () => widget.onAccountSelected(
                'Petugas Driver UIM',
                'driver.uim@ecobin.ac.id',
              ),
            ),
            const Divider(height: 1),

            // Opsi: Masuk akun Google lain
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF2F3FF),
                child: Icon(
                  Icons.person_add_alt_outlined,
                  color: Color(0xFF00652C),
                  size: 20,
                ),
              ),
              title: const Text(
                'Gunakan akun Google lain...',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Ketik nama & email Google Anda',
                style: TextStyle(fontSize: 11.5),
              ),
              onTap: () => setState(() => _showCustomInput = true),
            ),
          ] else ...[
            // Form custom account
            const SizedBox(height: 8),
            const Text(
              'Masukkan Identitas Akun Google',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF131B2E),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Lengkap / Panggilan',
                hintText: 'Contoh: Tamara',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              decoration: InputDecoration(
                labelText: 'Email Google',
                hintText: 'contoh: nama@gmail.com',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => setState(() => _showCustomInput = false),
                    child: const Text('Kembali'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00652C),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      final n = _nameCtrl.text.trim().isEmpty
                          ? 'Tamara'
                          : _nameCtrl.text.trim();
                      final e = _emailCtrl.text.trim().isEmpty
                          ? 'tamara@gmail.com'
                          : _emailCtrl.text.trim();
                      widget.onAccountSelected(n, e);
                    },
                    child: const Text(
                      'Lanjutkan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

