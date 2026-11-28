import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_client.dart';

class AuthService {
  User? get user => supabase.auth.currentUser;

  /// Profil aktif saat ini (disimpan di memory aplikasi)
  static Map<String, dynamic> activeProfile = {
    'name': 'Tamara',
    'email': 'tamara@gmail.com',
    'employee_code': 'PTG-01',
    'role': 'DRIVER',
    'shift_status': 'AKTIF',
    'shift_start': '06:00',
    'shift_end': '14:00',
    'points': 1250,
    'motto': 'Menjaga kampus asri, langkah kecil bernilai ibadah.',
    'avatar_url': '',
  };

  /// Set profil aktif secara manual / setelah login
  static void setActiveProfile(Map<String, dynamic> newProfile) {
    activeProfile = Map<String, dynamic>.from(activeProfile)..addAll(newProfile);
  }

  /// Login / Register dengan akun Google via OAuth
  Future<bool> signInWithGoogle() async {
    return await supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? Uri.base.origin : 'ecobin://login-callback',
      queryParams: {
        'prompt': 'select_account',
      },
    );
  }

  Future<void> logout() async {
    if (user != null) {
      await supabase.auth.signOut();
    }
  }

  Future<Map<String, dynamic>> profile() async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      return activeProfile;
    }

    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', currentUser.id)
          .maybeSingle();
      if (data != null) {
        activeProfile = Map<String, dynamic>.from(data);
        return activeProfile;
      }
    } catch (_) {}

    // Fallback otomatis dari metadata akun Google pengguna
    final meta = currentUser.userMetadata ?? {};
    final fullName = meta['full_name'] ??
        meta['name'] ??
        currentUser.email?.split('@').first ??
        'Petugas';
    final avatar = meta['avatar_url'] ?? meta['picture'] ?? '';
    final code = currentUser.id.length >= 4
        ? 'PTG-${currentUser.id.substring(0, 4).toUpperCase()}'
        : 'PTG-01';

    final prof = {
      'id': currentUser.id,
      'name': fullName,
      'email': currentUser.email ?? 'driver@ecobin.id',
      'employee_code': code,
      'role': 'DRIVER',
      'shift_status': 'AKTIF',
      'shift_start': '06:00',
      'shift_end': '14:00',
      'avatar_url': avatar,
      'points': 1250,
      'motto': 'Menjaga kampus asri, langkah kecil bernilai ibadah.',
    };
    activeProfile = prof;
    return prof;
  }
}
