import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class DataSupplierScreen extends StatefulWidget {
  const DataSupplierScreen({super.key});

  @override
  State<DataSupplierScreen> createState() => _DataSupplierScreenState();
}

class Supplier {
  final int? id;
  String nama;
  String kontak;
  String barang;

  Supplier({this.id, required this.nama, required this.kontak, required this.barang});

  factory Supplier.fromMap(Map<String, dynamic> m) => Supplier(
        id: m['id'] as int?,
        nama: m['nama'] ?? '',
        kontak: m['kontak'] ?? '',
        barang: m['barang'] ?? '',
      );
}

class _DataSupplierScreenState extends State<DataSupplierScreen> {
  final List<Supplier> _suppliers = [];
  final _namaCtrl = TextEditingController();
  final _kontakCtrl = TextEditingController();
  final _barangCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    setState(() => _isLoading = true);
    try {
      final data = await SupplierService.fetchAll();
      setState(() {
        _suppliers
          ..clear()
          ..addAll(data.map(Supplier.fromMap));
      });
    } catch (e) {
      _showError('Gagal memuat supplier: $e');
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

  void _showForm({Supplier? edit, int? index}) {
    if (edit != null) {
      _namaCtrl.text = edit.nama;
      _kontakCtrl.text = edit.kontak;
      _barangCtrl.text = edit.barang;
    } else {
      _namaCtrl.clear();
      _kontakCtrl.clear();
      _barangCtrl.clear();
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 20),
              Text(edit == null ? 'Tambah Supplier' : 'Edit Supplier',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              _field(_namaCtrl, 'Nama Supplier', Icons.person_outline),
              const SizedBox(height: 12),
              _field(_kontakCtrl, 'Nomor Kontak', Icons.phone_outlined, TextInputType.phone),
              const SizedBox(height: 12),
              _field(_barangCtrl, 'Jenis Barang', Icons.category_outlined),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_namaCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    try {
                      if (edit != null && edit.id != null && index != null) {
                        // UPDATE
                        await SupplierService.update(
                          id: edit.id!,
                          nama: _namaCtrl.text.trim(),
                          kontak: _kontakCtrl.text.trim(),
                          barang: _barangCtrl.text.trim(),
                        );
                        setState(() {
                          _suppliers[index] = Supplier(
                            id: edit.id,
                            nama: _namaCtrl.text.trim(),
                            kontak: _kontakCtrl.text.trim(),
                            barang: _barangCtrl.text.trim(),
                          );
                        });
                      } else {
                        // INSERT
                        final data = await SupplierService.insert(
                          nama: _namaCtrl.text.trim(),
                          kontak: _kontakCtrl.text.trim(),
                          barang: _barangCtrl.text.trim(),
                        );
                        setState(() => _suppliers.add(Supplier.fromMap(data)));
                      }
                    } catch (e) {
                      _showError('Gagal menyimpan: $e');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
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
        prefixIcon: Icon(icon, color: const Color(0xFF6C63FF), size: 20),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _kontakCtrl.dispose();
    _barangCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      appBar: AppBar(
        title: const Text('Data Supplier', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadSuppliers,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
          : _suppliers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 70, color: Colors.purple.withOpacity(0.2)),
                      const SizedBox(height: 12),
                      Text('Belum ada supplier', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: _suppliers.length,
                  itemBuilder: (context, index) {
                    final s = _suppliers[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 5)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C63FF).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              s.nama.isNotEmpty ? s.nama[0].toUpperCase() : '?',
                              style: const TextStyle(
                                  color: Color(0xFF6C63FF), fontWeight: FontWeight.w800, fontSize: 18),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.nama,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                if (s.kontak.isNotEmpty)
                                  Text(s.kontak, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                                if (s.barang.isNotEmpty)
                                  Text(s.barang, style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 12)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, color: Color(0xFF6C63FF), size: 20),
                            onPressed: () => _showForm(edit: s, index: index),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                            onPressed: () async {
                              if (s.id == null) return;
                              try {
                                await SupplierService.delete(s.id!);
                                setState(() => _suppliers.removeAt(index));
                              } catch (e) {
                                _showError('Gagal hapus: $e');
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
