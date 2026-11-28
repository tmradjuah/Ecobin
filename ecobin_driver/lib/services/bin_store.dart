import 'package:flutter/foundation.dart';

class BinStore extends ChangeNotifier {
  static final BinStore instance = BinStore._internal();
  factory BinStore() => instance;

  BinStore._internal() {
    _initBins();
  }

  late List<Map<String, dynamic>> _bins;

  List<Map<String, dynamic>> get bins => _bins;

  void _initBins() {
    _bins = [
      {
        'id': 'TS-004',
        'bin_id': 'TS-004',
        'task_id': 'TSK-004',
        'code_name': 'Tong TB-04 (Rektorat)',
        'bin_name': 'Tong TB-04 (Rektorat)',
        'building': 'Gedung Rektorat Lt. 1, UIM',
        'location': 'Lobby Utama Rektorat',
        'location_detail': 'Lobby Utama Rektorat',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 96,
        'status': 'KRITIS',
        'priority': 'URGENT',
        'task_status': 'LOCKED_BY_ME',
        'locked_by': 'Budi Santoso',
        'locked_code': 'PTG-01',
        'locked_time': '10 mnt lalu',
        'updated_text': '2 mnt lalu',
        'time_ago': '2 mnt lalu',
        'capacity_liter': 120,
        'current_volume_liter': 115,
      },
      {
        'id': 'TS-001',
        'bin_id': 'TS-001',
        'task_id': 'TSK-001',
        'code_name': 'Kantin Utama – Area Barat',
        'bin_name': 'Kantin Utama – Area Barat',
        'building': 'Kantin Barat',
        'location': 'Lantai 1 (Lobby Depan)',
        'location_detail': 'Lantai 1 (Lobby Depan)',
        'category': 'Organik',
        'fill_percentage': 95,
        'status': 'KRITIS',
        'priority': 'URGENT',
        'task_status': 'WAITING',
        'locked_by': null,
        'locked_code': null,
        'locked_time': null,
        'updated_text': '12 mnt lalu',
        'time_ago': '12 mnt lalu',
        'capacity_liter': 120,
        'current_volume_liter': 114,
      },
      {
        'id': 'TS-002',
        'bin_id': 'TS-002',
        'task_id': 'TSK-002',
        'code_name': 'Gedung A – Lantai 1',
        'bin_name': 'Gedung A – Lantai 1',
        'building': 'Gedung A',
        'location': 'Lantai 1 (Lobby)',
        'location_detail': 'Lantai 1 (Lobby)',
        'category': 'Anorganik & Plastik',
        'fill_percentage': 92,
        'status': 'KRITIS',
        'priority': 'URGENT',
        'task_status': 'LOCKED_BY_OTHER',
        'locked_by': 'Ahmad Fauzi',
        'locked_code': 'PTG-02',
        'locked_time': '10:15 WIB (5 menit lalu)',
        'updated_text': '18 mnt lalu',
        'time_ago': '18 mnt lalu',
        'capacity_liter': 120,
        'current_volume_liter': 110,
      },
    ];
  }

  int get totalCount => _bins.length;

  int get criticalCount => _bins.where((b) {
        final f = (b['fill_percentage'] as num?)?.toInt() ?? 0;
        final isCompleted =
            b['task_status'] == 'COMPLETED' || b['status'] == 'COMPLETED';
        return f >= 80 && !isCompleted;
      }).length;

  int get safeCount => _bins.where((b) {
        final f = (b['fill_percentage'] as num?)?.toInt() ?? 0;
        final isCompleted =
            b['task_status'] == 'COMPLETED' || b['status'] == 'COMPLETED';
        return f < 80 || isCompleted;
      }).length;

  int get myTasksCount =>
      _bins.where((b) => b['task_status'] == 'LOCKED_BY_ME').length;

  int get waitingCount =>
      _bins.where((b) => b['task_status'] == 'WAITING').length;

  int get lockedByOtherCount =>
      _bins.where((b) => b['task_status'] == 'LOCKED_BY_OTHER').length;

  void claimTask(String binId,
      {String driverName = 'Budi Santoso', String driverCode = 'PTG-01'}) {
    final idx =
        _bins.indexWhere((b) => b['id'] == binId || b['bin_id'] == binId);
    if (idx != -1) {
      _bins[idx]['task_status'] = 'LOCKED_BY_ME';
      _bins[idx]['status'] = 'LOCKED_BY_ME';
      _bins[idx]['locked_by'] = driverName;
      _bins[idx]['locked_code'] = driverCode;
      _bins[idx]['locked_time'] = 'Baru saja';
      notifyListeners();
    }
  }

  void completeTask(String binId) {
    final idx =
        _bins.indexWhere((b) => b['id'] == binId || b['bin_id'] == binId);
    if (idx != -1) {
      _bins[idx]['fill_percentage'] = 5;
      _bins[idx]['status'] = 'AMAN';
      _bins[idx]['task_status'] = 'COMPLETED';
      _bins[idx]['priority'] = 'NORMAL';
      _bins[idx]['updated_text'] = 'Baru saja';
      _bins[idx]['time_ago'] = 'Baru saja';
      _bins[idx]['current_volume_liter'] = 6;
      notifyListeners();
    }
  }

  void updateBin(Map<String, dynamic> updated) {
    final id = updated['id'] ?? updated['bin_id'];
    final idx = _bins.indexWhere((b) => b['id'] == id || b['bin_id'] == id);
    if (idx != -1) {
      _bins[idx].addAll(updated);
      final fill = (updated['fill_percentage'] as num?)?.toInt();
      if (fill != null && fill <= 10) {
        _bins[idx]['fill_percentage'] = fill;
        _bins[idx]['status'] = 'AMAN';
        _bins[idx]['task_status'] = 'COMPLETED';
        _bins[idx]['priority'] = 'NORMAL';
        _bins[idx]['updated_text'] = 'Baru saja';
        _bins[idx]['time_ago'] = 'Baru saja';
        _bins[idx]['current_volume_liter'] = 6;
      }
      notifyListeners();
    }
  }

  void setBinPercentage(String binId, int fill) {
    final idx =
        _bins.indexWhere((b) => b['id'] == binId || b['bin_id'] == binId);
    if (idx != -1) {
      _bins[idx]['fill_percentage'] = fill;
      final isCrit = fill >= 80;
      _bins[idx]['status'] = isCrit ? 'KRITIS' : 'AMAN';
      _bins[idx]['priority'] = fill >= 90
          ? 'URGENT'
          : fill >= 80
              ? 'WARNING'
              : 'NORMAL';
      _bins[idx]['current_volume_liter'] = ((fill / 100) * 120).round();
      if (fill > 10 && _bins[idx]['task_status'] == 'COMPLETED') {
        _bins[idx]['task_status'] = 'WAITING';
      }
      notifyListeners();
    }
  }

  void setBinTaskStatus(String binId, String status, {String? lockedBy}) {
    final idx =
        _bins.indexWhere((b) => b['id'] == binId || b['bin_id'] == binId);
    if (idx != -1) {
      _bins[idx]['task_status'] = status;
      if (status == 'LOCKED_BY_ME') {
        _bins[idx]['locked_by'] = lockedBy ?? 'Budi Santoso';
        _bins[idx]['locked_code'] = 'PTG-01';
        _bins[idx]['locked_time'] = 'Baru saja';
      } else if (status == 'LOCKED_BY_OTHER') {
        _bins[idx]['locked_by'] = lockedBy ?? 'Ahmad Fauzi';
        _bins[idx]['locked_code'] = 'PTG-02';
        _bins[idx]['locked_time'] = 'Baru saja';
      } else if (status == 'WAITING') {
        _bins[idx]['locked_by'] = null;
        _bins[idx]['locked_code'] = null;
        _bins[idx]['locked_time'] = null;
      } else if (status == 'COMPLETED') {
        _bins[idx]['fill_percentage'] = 5;
        _bins[idx]['status'] = 'AMAN';
        _bins[idx]['priority'] = 'NORMAL';
        _bins[idx]['current_volume_liter'] = 6;
      }
      notifyListeners();
    }
  }

  void addBin(Map<String, dynamic> newBin) {
    final binId = (newBin['id'] ?? newBin['bin_id'] ?? 'TS-${_bins.length + 1}')
        .toString();
    final name = (newBin['code_name'] ?? newBin['bin_name'] ?? 'Tong Baru')
        .toString();
    final building =
        (newBin['building'] ?? newBin['location'] ?? 'Kampus UIM').toString();
    final locDetail = (newBin['location_detail'] ??
            newBin['location'] ??
            'Lantai 1')
        .toString();
    final category =
        (newBin['category'] ?? 'Anorganik & Plastik').toString();
    final fill = (newBin['fill_percentage'] as num?)?.toInt() ?? 50;
    final taskStatus =
        (newBin['task_status'] ?? newBin['status'] ?? 'WAITING').toString();

    final item = {
      'id': binId,
      'bin_id': binId,
      'task_id': 'TSK-$binId',
      'code_name': name,
      'bin_name': name,
      'building': building,
      'location': locDetail,
      'location_detail': locDetail,
      'category': category,
      'fill_percentage': fill,
      'status': fill >= 80 ? 'KRITIS' : 'AMAN',
      'priority': fill >= 90
          ? 'URGENT'
          : fill >= 80
              ? 'WARNING'
              : 'NORMAL',
      'task_status': taskStatus,
      'locked_by': newBin['locked_by'],
      'locked_code': newBin['locked_code'],
      'locked_time': newBin['locked_time'],
      'updated_text': 'Baru saja',
      'time_ago': 'Baru saja',
      'capacity_liter': 120,
      'current_volume_liter': ((fill / 100) * 120).round(),
    };

    _bins.add(item);
    notifyListeners();
  }

  void removeBin(String binId) {
    _bins.removeWhere((b) => b['id'] == binId || b['bin_id'] == binId);
    notifyListeners();
  }

  void resetToDefault() {
    _initBins();
    notifyListeners();
  }

  void lockByOtherDemo(String binId, String otherDriver, String otherCode) {
    final idx =
        _bins.indexWhere((b) => b['id'] == binId || b['bin_id'] == binId);
    if (idx != -1) {
      _bins[idx]['task_status'] = 'LOCKED_BY_OTHER';
      _bins[idx]['locked_by'] = otherDriver;
      _bins[idx]['locked_code'] = otherCode;
      _bins[idx]['locked_time'] = 'Baru saja';
      notifyListeners();
    }
  }
}
