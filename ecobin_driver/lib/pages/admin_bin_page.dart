import 'package:flutter/material.dart';

import '../services/bin_store.dart';

class AdminBinPage extends StatefulWidget {
  const AdminBinPage({super.key});

  @override
  State<AdminBinPage> createState() => _AdminBinPageState();
}

class _AdminBinPageState extends State<AdminBinPage> {
  final _binStore = BinStore.instance;

  @override
  void initState() {
    super.initState();
    _binStore.addListener(_refresh);
  }

  @override
  void dispose() {
    _binStore.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _showAddBinDialog() {
    final codeCtrl = TextEditingController(
      text: 'TS-00${_binStore.bins.length + 1}',
    );
    final nameCtrl = TextEditingController(
      text: 'Tong Baru (Area ${_binStore.bins.length + 1})',
    );
    final buildingCtrl = TextEditingController(text: 'Gedung Rektorat');
    final locCtrl = TextEditingController(text: 'Lantai 1 Koridor');
    String category = 'Anorganik & Plastik';
    double fillPct = 75.0;
    String taskStatus = 'WAITING';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Row(
                children: [
                  Icon(Icons.add_circle_outline_rounded,
                      color: Color(0xFF00652C)),
                  SizedBox(width: 8),
                  Text(
                    'Tambah Tempat Sampah',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 380,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kode ID
                      TextField(
                        controller: codeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'ID / Kode Tong',
                          hintText: 'Contoh: TS-005',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Nama Tong
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Tempat Sampah',
                          hintText: 'Contoh: Kantin Timur Lt. 1',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Gedung & Lokasi
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: buildingCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Gedung',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: locCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Detail Lokasi',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Kategori Dropdown
                      const Text(
                        'Kategori Sampah',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: category,
                        isDense: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'Anorganik & Plastik',
                              child: Text('Anorganik & Plastik')),
                          DropdownMenuItem(
                              value: 'Organik', child: Text('Organik')),
                          DropdownMenuItem(
                              value: 'Kertas & Plastik',
                              child: Text('Kertas & Plastik')),
                          DropdownMenuItem(
                              value: 'Campuran', child: Text('Campuran')),
                        ],
                        onChanged: (val) {
                          if (val != null) setDlgState(() => category = val);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Kapasitas Volume Slider
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kapasitas Terisi Awal:',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${fillPct.round()}%',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: fillPct >= 80
                                  ? const Color(0xFFBA1A1A)
                                  : const Color(0xFF00652C),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: fillPct,
                        min: 0,
                        max: 100,
                        divisions: 20,
                        activeColor: fillPct >= 80
                            ? const Color(0xFFBA1A1A)
                            : const Color(0xFF00652C),
                        onChanged: (val) => setDlgState(() => fillPct = val),
                      ),
                      const SizedBox(height: 8),

                      // Status Tugas
                      const Text(
                        'Status Operasional:',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: taskStatus,
                        isDense: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'WAITING',
                              child: Text('Bisa Diambil (Menunggu)')),
                          DropdownMenuItem(
                              value: 'LOCKED_BY_ME',
                              child: Text('Sedang Dikerjakan (Anda)')),
                          DropdownMenuItem(
                              value: 'LOCKED_BY_OTHER',
                              child: Text('Terkunci Rekan (Ahmad Fauzi)')),
                          DropdownMenuItem(
                              value: 'COMPLETED',
                              child: Text('Sudah Dikosongkan')),
                        ],
                        onChanged: (val) {
                          if (val != null) setDlgState(() => taskStatus = val);
                        },
                      ),
                    ],
                  ),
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
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    _binStore.addBin({
                      'id': codeCtrl.text.trim(),
                      'bin_id': codeCtrl.text.trim(),
                      'code_name': nameCtrl.text.trim(),
                      'bin_name': nameCtrl.text.trim(),
                      'building': buildingCtrl.text.trim(),
                      'location': locCtrl.text.trim(),
                      'location_detail': locCtrl.text.trim(),
                      'category': category,
                      'fill_percentage': fillPct.round(),
                      'task_status': taskStatus,
                      'locked_by': taskStatus == 'LOCKED_BY_ME'
                          ? 'Budi Santoso'
                          : taskStatus == 'LOCKED_BY_OTHER'
                              ? 'Ahmad Fauzi'
                              : null,
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Tempat sampah "${nameCtrl.text}" berhasil ditambahkan.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text('Simpan Tong'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditBinDialog(Map<String, dynamic> bin) {
    final nameCtrl = TextEditingController(
      text: (bin['code_name'] ?? bin['bin_name'] ?? '').toString(),
    );
    final buildingCtrl = TextEditingController(
      text: (bin['building'] ?? '').toString(),
    );
    final locCtrl = TextEditingController(
      text: (bin['location_detail'] ?? bin['location'] ?? '').toString(),
    );
    String category = (bin['category'] ?? 'Anorganik & Plastik').toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit ${bin['id']}'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Tong'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: buildingCtrl,
                  decoration: const InputDecoration(labelText: 'Gedung'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: 'Detail Lokasi'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Anorganik & Plastik',
                        child: Text('Anorganik & Plastik')),
                    DropdownMenuItem(value: 'Organik', child: Text('Organik')),
                    DropdownMenuItem(
                        value: 'Kertas & Plastik',
                        child: Text('Kertas & Plastik')),
                    DropdownMenuItem(
                        value: 'Campuran', child: Text('Campuran')),
                  ],
                  onChanged: (val) {
                    if (val != null) category = val;
                  },
                ),
              ],
            ),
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
            ),
            onPressed: () {
              _binStore.updateBin({
                'id': bin['id'],
                'code_name': nameCtrl.text.trim(),
                'bin_name': nameCtrl.text.trim(),
                'building': buildingCtrl.text.trim(),
                'location': locCtrl.text.trim(),
                'location_detail': locCtrl.text.trim(),
                'category': category,
              });
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Map<String, dynamic> bin) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: Color(0xFFBA1A1A)),
            SizedBox(width: 8),
            Text('Hapus Tong?'),
          ],
        ),
        content: Text(
          'Hapus ${bin['code_name']} (${bin['id']}) dari daftar tempat sampah?',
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
            ),
            onPressed: () {
              _binStore.removeBin(bin['id'].toString());
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${bin['code_name']} berhasil dihapus.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF00652C);
    const surfaceColor = Color(0xFFFAF8FF);
    const onSurface = Color(0xFF131B2E);
    const errorColor = Color(0xFFBA1A1A);

    final bins = _binStore.bins;

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Panel Admin EcoBin',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: onSurface,
              ),
            ),
            Text(
              'Kelola Jumlah & Kondisi Tempat Sampah',
              style: TextStyle(fontSize: 11, color: Color(0xFF6F7A6E)),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              _binStore.resetToDefault();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tempat sampah direset ke default (3 tong).'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.refresh_rounded, size: 16, color: primary),
            label: const Text(
              'Reset (3)',
              style: TextStyle(
                color: primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        children: [
          // 1. KARTU STATISTIK & ATUR CEPAT JUMLAH
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 14,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.dashboard_customize_rounded,
                            color: primary, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Ringkasan Tempat Sampah',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD3FFD5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Total: ${bins.length} Tong',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Grid 4 Metrik
                Row(
                  children: [
                    _buildMetricCard(
                      'Total',
                      '${bins.length}',
                      const Color(0xFFF2F3FF),
                      onSurface,
                    ),
                    const SizedBox(width: 8),
                    _buildMetricCard(
                      'Kritis (≥80%)',
                      '${_binStore.criticalCount}',
                      const Color(0xFFFFECEB),
                      errorColor,
                    ),
                    const SizedBox(width: 8),
                    _buildMetricCard(
                      'Aman (<80%)',
                      '${_binStore.safeCount}',
                      const Color(0xFFE8F8F0),
                      primary,
                    ),
                    const SizedBox(width: 8),
                    _buildMetricCard(
                      'Terkunci',
                      '${_binStore.lockedByOtherCount}',
                      const Color(0xFFFFF9E6),
                      const Color(0xFFC34500),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Quick presets
                const Text(
                  'Atur Cepat Jumlah Tong:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3F493F),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildPresetButton(3, '3 Tong (Standar)'),
                    const SizedBox(width: 8),
                    _buildPresetButton(5, '5 Tong'),
                    const SizedBox(width: 8),
                    _buildPresetButton(8, '8 Tong'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Header Daftar Tong
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daftar Tempat Sampah (${bins.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: onSurface,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showAddBinDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Tambah Tong',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // List Cards
          if (bins.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(Icons.delete_sweep_outlined,
                      size: 48, color: Color(0xFF6F7A6E)),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada tempat sampah tersimpan.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _showAddBinDialog,
                    child: const Text('Tambah Sekarang'),
                  ),
                ],
              ),
            )
          else
            ...bins.map((bin) => _buildBinItemCard(bin)),
        ],
      ),
    );
  }

  Widget _buildPresetButton(int count, String label) {
    const primary = Color(0xFF00652C);
    final isCurrent = _binStore.bins.length == count;

    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          if (count == 3) {
            _binStore.resetToDefault();
          } else {
            // Sesuaikan jumlah tong
            while (_binStore.bins.length < count) {
              final nextIdx = _binStore.bins.length + 1;
              _binStore.addBin({
                'id': 'TS-00$nextIdx',
                'code_name': 'Tong TB-0$nextIdx (Gedung $nextIdx)',
                'building': 'Gedung UIM Lt. 1',
                'location_detail': 'Koridor $nextIdx',
                'category': nextIdx % 2 == 0 ? 'Organik' : 'Anorganik & Plastik',
                'fill_percentage': (30 + (nextIdx * 15)) % 100,
                'task_status': 'WAITING',
              });
            }
            while (_binStore.bins.length > count) {
              _binStore.removeBin(_binStore.bins.last['id'].toString());
            }
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Jumlah tempat sampah disetel ke $count tong.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: isCurrent ? const Color(0xFFE8F8F0) : Colors.white,
          side: BorderSide(
            color: isCurrent ? primary : const Color(0xFFCFD8DC),
            width: isCurrent ? 1.5 : 1.0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
            color: isCurrent ? primary : const Color(0xFF131B2E),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(
      String label, String value, Color bgColor, Color textColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF3F493F),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBinItemCard(Map<String, dynamic> bin) {
    const onSurface = Color(0xFF131B2E);
    const errorColor = Color(0xFFBA1A1A);
    const primary = Color(0xFF00652C);

    final binId = (bin['id'] ?? bin['bin_id'] ?? '').toString();
    final name = (bin['code_name'] ?? bin['bin_name'] ?? '-').toString();
    final location =
        (bin['location_detail'] ?? bin['location'] ?? bin['building'] ?? '-')
            .toString();
    final category = (bin['category'] ?? '-').toString();
    final fill = (bin['fill_percentage'] as num?)?.toInt() ?? 0;
    final taskStatus =
        (bin['task_status'] ?? bin['status'] ?? 'WAITING').toString();
    final isCrit = fill >= 80;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCrit ? const Color(0xFFFFCDD2) : const Color(0xFFE2E7FF),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F3FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      binId,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00652C),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        size: 19, color: Color(0xFF00652C)),
                    onPressed: () => _showEditBinDialog(bin),
                    tooltip: 'Edit Tong',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 19, color: errorColor),
                    onPressed: () => _confirmDelete(bin),
                    tooltip: 'Hapus Tong',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Lokasi & Kategori
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 13, color: Color(0xFF6F7A6E)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  location,
                  style:
                      const TextStyle(fontSize: 11.5, color: Color(0xFF6F7A6E)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F3FF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  category,
                  style:
                      const TextStyle(fontSize: 10, color: Color(0xFF3F493F)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Slider Realtime Ubah Persentase Isi
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Volume Isi IoT:',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3F493F)),
              ),
              Text(
                '$fill% ${isCrit ? '(Kritis)' : '(Aman)'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isCrit ? errorColor : primary,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: fill.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              activeColor: isCrit ? errorColor : primary,
              inactiveColor: const Color(0xFFE2E7FF),
              onChanged: (val) {
                _binStore.setBinPercentage(binId, val.round());
              },
            ),
          ),

          // Status Selector Dropdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Status Tugas:',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3F493F)),
              ),
              DropdownButton<String>(
                value: taskStatus,
                isDense: true,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: 'WAITING',
                    child: Text('Bisa Diambil',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.bold)),
                  ),
                  DropdownMenuItem(
                    value: 'LOCKED_BY_ME',
                    child: Text('Sedang Dikerjakan (Anda)',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00652C))),
                  ),
                  DropdownMenuItem(
                    value: 'LOCKED_BY_OTHER',
                    child: Text('Terkunci Rekan',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFC34500))),
                  ),
                  DropdownMenuItem(
                    value: 'COMPLETED',
                    child: Text('Sudah Dikosongkan',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF15803D))),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    _binStore.setBinTaskStatus(binId, val);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
