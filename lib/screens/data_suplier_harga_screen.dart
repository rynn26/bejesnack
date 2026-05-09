import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class DataSuplierHarga {
  final int? id;
  String namaSuplier;
  String jenisSnack;
  double hargaDasar;
  double hargaJual;

  DataSuplierHarga({
    this.id,
    required this.namaSuplier,
    required this.jenisSnack,
    required this.hargaDasar,
    required this.hargaJual,
  });

  factory DataSuplierHarga.fromMap(Map<String, dynamic> m) => DataSuplierHarga(
        id: m['id'] as int?,
        namaSuplier: m['nama_suplier'] ?? '',
        jenisSnack: m['jenis_snack'] ?? '',
        hargaDasar: (m['harga_dasar'] ?? 0).toDouble(),
        hargaJual: (m['harga_jual'] ?? 0).toDouble(),
      );
}

class DataSuplierHargaScreen extends StatefulWidget {
  const DataSuplierHargaScreen({super.key});

  @override
  State<DataSuplierHargaScreen> createState() => _DataSuplierHargaScreenState();
}

class _DataSuplierHargaScreenState extends State<DataSuplierHargaScreen> {
  final List<DataSuplierHarga> _data = [];
  bool _isLoading = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final res = await DataSuplierHargaService.fetchAll();
      setState(() {
        _data
          ..clear()
          ..addAll(res.map(DataSuplierHarga.fromMap));
      });
    } catch (e) {
      _showError('Gagal memuat data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  void _showForm({DataSuplierHarga? edit, int? index}) {
    final namaCtrl = TextEditingController(text: edit?.namaSuplier ?? '');
    final snackCtrl = TextEditingController(text: edit?.jenisSnack ?? '');
    final hDasarCtrl = TextEditingController(text: edit != null ? edit.hargaDasar.toStringAsFixed(0) : '');
    final hJualCtrl = TextEditingController(text: edit != null ? edit.hargaJual.toStringAsFixed(0) : '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              Text(edit == null ? 'Tambah Data Suplier' : 'Edit Data Suplier',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              _field(namaCtrl, 'Nama Suplier', Icons.person_outline),
              const SizedBox(height: 10),
              _field(snackCtrl, 'Jenis Snack', Icons.cookie_outlined),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field(hDasarCtrl, 'Harga Dasar', Icons.money_off_rounded, TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _field(hJualCtrl, 'Harga Jual', Icons.sell_outlined, TextInputType.number)),
              ]),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    if (namaCtrl.text.trim().isEmpty || snackCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Nama Suplier & Jenis Snack harus diisi!')));
                      return;
                    }
                    final hDasar = double.tryParse(hDasarCtrl.text.replaceAll(',', '.')) ?? 0;
                    final hJual = double.tryParse(hJualCtrl.text.replaceAll(',', '.')) ?? 0;
                    Navigator.pop(ctx);
                    try {
                      if (edit != null && edit.id != null && index != null) {
                        await DataSuplierHargaService.update(
                          id: edit.id!,
                          namaSuplier: namaCtrl.text.trim(),
                          jenisSnack: snackCtrl.text.trim(),
                          hargaDasar: hDasar,
                          hargaJual: hJual,
                        );
                        setState(() {
                          _data[index] = DataSuplierHarga(
                            id: edit.id,
                            namaSuplier: namaCtrl.text.trim(),
                            jenisSnack: snackCtrl.text.trim(),
                            hargaDasar: hDasar,
                            hargaJual: hJual,
                          );
                        });
                      } else {
                        final res = await DataSuplierHargaService.insert(
                          namaSuplier: namaCtrl.text.trim(),
                          jenisSnack: snackCtrl.text.trim(),
                          hargaDasar: hDasar,
                          hargaJual: hJual,
                        );
                        setState(() => _data.add(DataSuplierHarga.fromMap(res)));
                      }
                    } catch (e) {
                      _showError('Gagal simpan: $e');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text(edit == null ? 'Simpan' : 'Update',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      [TextInputType? type]) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF0EA5E9), size: 20),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        isDense: true,
      ),
    );
  }

  List<DataSuplierHarga> get _filtered {
    if (_searchQuery.isEmpty) return _data;
    final q = _searchQuery.toLowerCase();
    return _data.where((d) =>
        d.namaSuplier.toLowerCase().contains(q) ||
        d.jenisSnack.toLowerCase().contains(q)).toList();
  }

  // Group by nama suplier
  Map<String, List<DataSuplierHarga>> get _grouped {
    final map = <String, List<DataSuplierHarga>>{};
    for (final d in _filtered) {
      map.putIfAbsent(d.namaSuplier, () => []).add(d);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _grouped;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        title: const Text('Data Suplier', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFF0EA5E9),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh_rounded), tooltip: 'Refresh'),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Cari suplier atau snack...',
                hintStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, color: Colors.white60),
                filled: true,
                fillColor: Colors.white.withOpacity(0.15),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: const Color(0xFF0EA5E9),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0EA5E9)))
          : _data.isEmpty
              ? Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.people_alt_outlined, size: 70, color: Colors.blue.withOpacity(0.2)),
                    const SizedBox(height: 12),
                    Text('Belum ada data suplier', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
                  ]),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  children: [
                    // Tabel header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0EA5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(children: [
                        Expanded(flex: 3, child: Text('Nama Suplier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                        Expanded(flex: 3, child: Text('Jenis Snack', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                        Expanded(flex: 2, child: Text('H. Dasar', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                        Expanded(flex: 2, child: Text('H. Jual', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                        SizedBox(width: 60),
                      ]),
                    ),
                    const SizedBox(height: 10),

                    // Data per group suplier
                    for (final entry in grouped.entries) ...[
                      // Group header
                      Container(
                        margin: const EdgeInsets.only(top: 8, bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0EA5E9).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(children: [
                          Container(
                            width: 28, height: 28,
                            decoration: BoxDecoration(color: const Color(0xFF0EA5E9).withOpacity(0.2), shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Text(
                              entry.key.isNotEmpty ? entry.key[0].toUpperCase() : '?',
                              style: const TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(entry.key,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0EA5E9))),
                          const Spacer(),
                          Text('${entry.value.length} item',
                              style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                        ]),
                      ),

                      // Rows
                      ...entry.value.asMap().entries.map((e) {
                        final d = e.value;
                        final globalIdx = _data.indexOf(d);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
                          ),
                          child: Row(children: [
                            Expanded(flex: 3, child: Text(d.namaSuplier,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                            Expanded(flex: 3, child: Text(d.jenisSnack,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF374151)))),
                            Expanded(flex: 2, child: Text('Rp${d.hargaDasar.toStringAsFixed(0)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]))),
                            Expanded(flex: 2, child: Text('Rp${d.hargaJual.toStringAsFixed(0)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0EA5E9)))),
                            SizedBox(
                              width: 60,
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                GestureDetector(
                                  onTap: () => _showForm(edit: d, index: globalIdx),
                                  child: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF0EA5E9)),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () async {
                                    if (d.id == null) return;
                                    try {
                                      await DataSuplierHargaService.delete(d.id!);
                                      setState(() => _data.removeAt(globalIdx));
                                    } catch (e) {
                                      _showError('Gagal hapus: $e');
                                    }
                                  },
                                  child: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                ),
                              ]),
                            ),
                          ]),
                        );
                      }),
                    ],
                  ],
                ),
    );
  }
}
