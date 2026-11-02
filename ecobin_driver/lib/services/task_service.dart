import 'supabase_client.dart';

class TaskService {
  Future<List<Map<String, dynamic>>> fetch() async {
    final rows = await supabase
        .from('tasks')
        .select(
          '*, bin:smart_bins(code_name, building, fill_percentage), '
          'driver:profiles!tasks_driver_id_fkey(name, employee_code)',
        )
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>> claim(String taskId) async {
    final result = await supabase.rpc(
      'claim_task',
      params: {'p_task_id': taskId},
    );
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> complete(String taskId, {String? note}) async {
    final result = await supabase.rpc(
      'complete_task',
      params: {
        'p_task_id': taskId,
        'p_note': ?note,
      },
    );
    return Map<String, dynamic>.from(result as Map);
  }
}
