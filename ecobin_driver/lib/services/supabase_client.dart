import 'package:supabase_flutter/supabase_flutter.dart';

/// Client global. Hanya tersedia setelah Supabase.initialize() di main.dart.
SupabaseClient get supabase => Supabase.instance.client;
