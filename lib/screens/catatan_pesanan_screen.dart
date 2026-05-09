import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class CatatanPesananScreen extends StatefulWidget {
  const CatatanPesananScreen({super.key});

  @override
  State<CatatanPesananScreen> createState() => _CatatanPesananScreenState();
}

class Pesanan {
  final int? id;
  String namaPelanggan;
  String namaBarang;
  int jumlah;
  double harga;
  String catatan;
  bool selesai;
  final DateTime tanggal;

  Pesanan({
    this.id,
    required this.namaPelanggan,
    required this.namaBarang,
    required this.jumlah,
    required this.harga,
    this.catatan = '',
    this.selesai = false,
    required this.tanggal,
  });

  factory Pesanan.fromMap(Map<String, dynamic> m) => Pesanan(
        id: m['id'] as int?,
        namaPelanggan: m['nama_pelanggan'] ?? '',
        namaBarang: m['nama_barang'] ?? '',
        jumlah: (m['jumlah'] ?? 0) as int,
        harga: (m['harga'] ?? 0).toDouble(),
        catatan: m['catatan'] ?? '',
        selesai: m['selesai'] ?? false,
        tanggal: m['tanggal'] != null
            ? DateTime.tryParse(m['tanggal'].toString()) ?? DateTime.now()
            : DateTime.now(),
      );
}

class _CatatanPesananScreenState extends State<CatatanPesananScreen> {
  final List<Pesanan> _pesanan = [];
  final _pelangganCtrl = TextEditingController();
  final _barangCtrl = TextEditingController();
  final _jumlahCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPesanan();
  }

  Future<void> _loadPesanan() async {
    setState(() => _isLoading = true);
    try {
      final data = await PesananService.fetchAll();
      setState(() {
        _pesanan
          ..clear()
          ..addAll(data.map(Pesanan.fromMap));
      });
    } catch (e) {
      _showError('Gagal memuat pesanan: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  void _showForm({Pesanan? edit, int? index}) {
    if (edit != null) {
      _pelangganCtrl.text = edit.namaPelanggan;
      _barangCtrl.text = edit.namaBarang;
      _jumlahCtrl.text = edit.jumlah.toString();
      _hargaCtrl.text = edit.harga.toString();
      _catatanCtrl.text = edit.catatan;
    } else {
      _pelangganCtrl.clear();
      _barangCtrl.clear();
      _jumlahCtrl.clear();
      _hargaCtrl.clear();
      _catatanCtrl.clear();
    }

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
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Colors.grey[300], borderRadius: BorderRadius.circular(4))),
                ),
                const SizedBox(height: 20),
                Text(edit == null ? 'Tambah Pesanan' : 'Edit Pesanan',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 20),
                _field(_pelangganCtrl, 'Nama Pelanggan', Icons.person_outline),
                const SizedBox(height: 12),
                _field(_barangCtrl, 'Nama Barang', Icons.shopping_bag_outlined),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _field(_jumlahCtrl, 'Jumlah', Icons.numbers_rounded, TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_hargaCtrl, 'Harga', Icons.payments_outlined, TextInputType.number)),
                  ],
                ),
                const SizedBox(height: 12),
                _field(_catatanCtrl, 'Catatan (opsional)', Icons.note_outlined),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (_pelangganCtrl.text.trim().isEmpty ||
                          _barangCtrl.text.trim().isEmpty) return;
                      final jumlah = int.tryParse(_jumlahCtrl.text) ?? 0;
                      final harga = double.tryParse(_hargaCtrl.text) ?? 0.0;
                      Navigator.pop(ctx);
                      try {
                        if (edit != null && edit.id != null && index != null) {
                          // UPDATE
                          await PesananService.update(
                            id: edit.id!,
                            namaPelanggan: _pelangganCtrl.text.trim(),
                            namaBarang: _barangCtrl.text.trim(),
                            jumlah: jumlah,
                            harga: harga,
                            catatan: _catatanCtrl.text.trim(),
                          );
                          setState(() {
                            _pesanan[index].namaPelanggan = _pelangganCtrl.text.trim();
                            _pesanan[index].namaBarang = _barangCtrl.text.trim();
                            _pesanan[index].jumlah = jumlah;
                            _pesanan[index].harga = harga;
                            _pesanan[index].catatan = _catatanCtrl.text.trim();
                          });
                        } else {
                          // INSERT
                          final data = await PesananService.insert(
                            namaPelanggan: _pelangganCtrl.text.trim(),
                            namaBarang: _barangCtrl.text.trim(),
                            jumlah: jumlah,
                            harga: harga,
                            catatan: _catatanCtrl.text.trim(),
                            tanggal: DateTime.now(),
                          );
                          setState(() => _pesanan.insert(0, Pesanan.fromMap(data)));
                        }
                      } catch (e) {
                        _showError('Gagal menyimpan pesanan: $e');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: Text(edit == null ? 'Simpan Pesanan' : 'Update',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),
              ],
            ),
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
        prefixIcon: Icon(icon, color: const Color(0xFFF59E0B), size: 20),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFF59E0B), width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return '${hari[dt.weekday - 1]}, ${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  void dispose() {
    _pelangganCtrl.dispose();
    _barangCtrl.dispose();
    _jumlahCtrl.dispose();
    _hargaCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final belumSelesai = _pesanan.where((p) => !p.selesai).length;
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBEB),
      appBar: AppBar(
        title: const Text('Catatan Pesanan', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFFF59E0B),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadPesanan,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: const Color(0xFFF59E0B),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Pesanan Baru', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF59E0B)))
          : Column(
              children: [
                if (_pesanan.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Pesanan', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text('${_pesanan.length} pesanan',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Belum Selesai', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text('$belumSelesai pesanan',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _pesanan.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 70, color: Colors.amber.withOpacity(0.2)),
                              const SizedBox(height: 12),
                              Text('Belum ada pesanan', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          itemCount: _pesanan.length,
                          itemBuilder: (context, index) {
                            final p = _pesanan[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: p.selesai ? Colors.green.withOpacity(0.3) : Colors.transparent,
                                ),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 5)),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                leading: GestureDetector(
                                  onTap: () async {
                                    if (p.id == null) return;
                                    final newVal = !p.selesai;
                                    setState(() => p.selesai = newVal);
                                    try {
                                      await PesananService.toggleSelesai(p.id!, newVal);
                                    } catch (e) {
                                      setState(() => p.selesai = !newVal);
                                      _showError('Gagal update status: $e');
                                    }
                                  },
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: p.selesai
                                          ? Colors.green.withOpacity(0.1)
                                          : const Color(0xFFF59E0B).withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      p.selesai ? Icons.check_circle_rounded : Icons.pending_rounded,
                                      color: p.selesai ? Colors.green : const Color(0xFFF59E0B),
                                      size: 24,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  p.namaPelanggan,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    decoration: p.selesai ? TextDecoration.lineThrough : null,
                                    color: p.selesai ? Colors.grey : const Color(0xFF1F2937),
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${p.namaBarang} × ${p.jumlah}',
                                        style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                                    Text(
                                      'Rp${(p.jumlah * p.harga).toStringAsFixed(0)}  •  ${_formatDate(p.tanggal)}',
                                      style: const TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.w600, fontSize: 12),
                                    ),
                                    if (p.catatan.isNotEmpty)
                                      Text('📝 ${p.catatan}',
                                          style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: Color(0xFFF59E0B), size: 20),
                                      onPressed: () => _showForm(edit: p, index: index),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                      onPressed: () async {
                                        if (p.id == null) return;
                                        try {
                                          await PesananService.delete(p.id!);
                                          setState(() => _pesanan.removeAt(index));
                                        } catch (e) {
                                          _showError('Gagal hapus: $e');
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
