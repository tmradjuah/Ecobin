import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_client.dart';

class AuthService {
  User? get user => supabase.auth.currentUser;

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

  Future<void> logout() => supabase.auth.signOut();

  Future<Map<String, dynamic>?> profile() async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) return null;

    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', currentUser.id)
          .maybeSingle();
      if (data != null) return data;
    } catch (_) {}

    // Fallback otomatis dari metadata akun Google pengguna
    final meta = currentUser.userMetadata ?? {};
    final fullName = meta['full_name'] ?? meta['name'] ?? currentUser.email?.split('@').first ?? 'Petugas';
    final avatar = meta['avatar_url'] ?? meta['picture'] ?? '';

    return {
      'id': currentUser.id,
      'name': fullName,
      'email': currentUser.email ?? '-',
      'employee_code': 'PTG-${currentUser.id.substring(0, 4).toUpperCase()}',
      'role': 'DRIVER',
      'shift_status': 'AKTIF',
      'avatar_url': avatar,
      'points': 100,
    };
  }
}
