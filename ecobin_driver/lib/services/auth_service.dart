import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_client.dart';

class AuthService {
  User? get user => supabase.auth.currentUser;

  Future<AuthResponse> login(String email, String password) {
    return supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> logout() => supabase.auth.signOut();

  Future<Map<String, dynamic>> profile() async {
    final uid = supabase.auth.currentUser!.id;
    return await supabase.from('profiles').select().eq('id', uid).single();
  }
}
