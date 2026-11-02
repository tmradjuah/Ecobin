import 'supabase_client.dart';

class BinService {
  Future<List<Map<String, dynamic>>> fetch() async {
    final rows = await supabase
        .from('smart_bins')
        .select()
        .order('fill_percentage', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> stream() {
    return supabase
        .from('smart_bins')
        .stream(primaryKey: ['id'])
        .order('fill_percentage', ascending: false)
        .map((rows) => List<Map<String, dynamic>>.from(rows));
  }
}
