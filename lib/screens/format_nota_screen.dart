import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase_service.dart';
import '../services/bluetooth_print_service.dart' as bts;
import '../widgets/bluetooth_printer_dialog.dart';

// ── Model ──────────────────────────────────────────────────────────────────
class NotaItem {
  String jenisSnack;
  int setor;
  int laku;
  double harga;

  NotaItem({
    this.jenisSnack = '',
    this.setor = 0,
    this.laku = 0,
    this.harga = 0,
  });

  int get sisa => setor - laku;
  double get total => laku * harga;

  factory NotaItem.fromMap(Map<String, dynamic> m) => NotaItem(
        jenisSnack: m['jenis_snack'] ?? '',
        setor: (m['setor'] ?? 0) as int,
        laku: (m['laku'] ?? 0) as int,
        harga: (m['harga'] ?? 0).toDouble(),
      );
}

class FormNota {
  final int id;
  final String namaToko;
  final String namaSuplier;
  final String hariTgl;
  final List<NotaItem> items;

  FormNota({
    required this.id,
    required this.namaToko,
    required this.namaSuplier,
    required this.hariTgl,
    required this.items,
  });

  double get totalKeseluruhan =>
      items.fold(0.0, (s, i) => s + i.total);

  factory FormNota.fromMap(Map<String, dynamic> m) {
    final rawItems = m['format_nota_items'] as List? ?? [];
    return FormNota(
      id: m['id'] as int,
      namaToko: m['nama_toko'] ?? '',
      namaSuplier: m['nama_suplier'] ?? '',
      hariTgl: m['hari_tgl'] ?? '',
      items: rawItems.map((i) => NotaItem.fromMap(i)).toList(),
    );
  }
}

// ── Screen ─────────────────────────────────────────────────────────────────
class FormatNotaScreen extends StatefulWidget {
  const FormatNotaScreen({super.key});

  @override
  State<FormatNotaScreen> createState() => _FormatNotaScreenState();
}

class _FormatNotaScreenState extends State<FormatNotaScreen> {
  String _namaToko = 'Toko Saya';
  final List<FormNota> _notaList = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadNamaToko();
    _loadData();
  }

  Future<void> _loadNamaToko() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _namaToko = prefs.getString('nama_toko') ?? 'Toko Saya');
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data = await FormatNotaService.fetchAll();
      setState(() {
        _notaList
          ..clear()
          ..addAll(data.map(FormNota.fromMap));
      });
    } catch (e) {
      _showError('Gagal load: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  // ── Form tambah nota baru ─────────────────────────────────────────────
  void _showAddNota() {
    final suplierCtrl = TextEditingController();
    final hariCtrl = TextEditingController(
      text: () {
        final now = DateTime.now();
        final hari = ['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'];
        return '${hari[now.weekday - 1]}, ${now.day}/${now.month}/${now.year}';
      }(),
    );
    final List<Map<String, TextEditingController>> rows = [];

    void addRow() {
      rows.add({
        'snack': TextEditingController(),
        'setor': TextEditingController(),
        'laku': TextEditingController(),
        'harga': TextEditingController(),
      });
    }

    addRow(); // start with 1 row

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          initialChildSize: 0.92,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (ctx, scroll) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Handle
                const SizedBox(height: 12),
                Container(width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 12),
                // Header form
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Buat Nota Baru',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setModal(() => addRow());
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Baris'),
                      ),
                    ],
                  ),
                ),
                // Preview header nota
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF059669).withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      Text(_namaToko,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 8),
                      _field(suplierCtrl, 'Nama Suplier', Icons.person_outline),
                      const SizedBox(height: 8),
                      _field(hariCtrl, 'Hari / Tanggal', Icons.calendar_today_outlined),
                    ],
                  ),
                ),
                // Tabel header
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Expanded(flex: 3, child: Text('Snack', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))),
                      Expanded(child: Text('Setor', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))),
                      Expanded(child: Text('Laku', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))),
                      Expanded(child: Text('Sisa', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))),
                      Expanded(flex: 2, child: Text('Harga', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))),
                    ],
                  ),
                ),
                // Baris input
                Expanded(
                  child: ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 80),
                    itemCount: rows.length,
                    itemBuilder: (_, idx) {
                      final r = rows[idx];
                      final setor = int.tryParse(r['setor']!.text) ?? 0;
                      final laku = int.tryParse(r['laku']!.text) ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(flex: 3, child: _miniField(r['snack']!, 'Snack', onChanged: () => setModal(() {}))),
                            const SizedBox(width: 4),
                            Expanded(child: _miniField(r['setor']!, 'Setor', isNum: true, onChanged: () => setModal(() {}))),
                            const SizedBox(width: 4),
                            Expanded(child: _miniField(r['laku']!, 'Laku', isNum: true, onChanged: () => setModal(() {}))),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Container(
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: (setor - laku) < 0 ? Colors.red.withOpacity(0.1) : Colors.grey.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('${setor - laku}',
                                    style: TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w600,
                                      color: (setor - laku) < 0 ? Colors.red : Colors.black87,
                                    )),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(flex: 2, child: _miniField(r['harga']!, 'Harga', isNum: true, onChanged: () => setModal(() {}))),
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 18),
                              onPressed: rows.length > 1 ? () => setModal(() => rows.removeAt(idx)) : null,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                // Tombol simpan
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(ctx).viewInsets.bottom + 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        if (suplierCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Nama Suplier harus diisi!')));
                          return;
                        }
                        Navigator.pop(ctx);
                        try {
                          final items = rows
                              .where((r) => r['snack']!.text.trim().isNotEmpty)
                              .map((r) => {
                                    'jenis_snack': r['snack']!.text.trim(),
                                    'setor': int.tryParse(r['setor']!.text) ?? 0,
                                    'laku': int.tryParse(r['laku']!.text) ?? 0,
                                    'harga': double.tryParse(r['harga']!.text) ?? 0,
                                  })
                              .toList();
                          await FormatNotaService.insertNota(
                            namaToko: _namaToko,
                            namaSuplier: suplierCtrl.text.trim(),
                            hariTgl: hariCtrl.text.trim(),
                            items: items,
                          );
                          await _loadData();
                        } catch (e) {
                          _showError('Gagal simpan: $e');
                        }
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('Simpan Nota', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF059669), size: 18),
        filled: true, fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF059669), width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
    );
  }

  Widget _miniField(TextEditingController ctrl, String hint, {bool isNum = false, required VoidCallback onChanged}) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: ctrl,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        onChanged: (_) => onChanged(),
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 11, color: Colors.grey),
          filled: true, fillColor: const Color(0xFFF9FAFB),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF059669), width: 2)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          isDense: true,
        ),
      ),
    );
  }

  // ── Print via Bluetooth ESC/POS ────────────────────────────────────
  Future<void> _printNotaBluetooth(FormNota nota) async {
    final result = await showBluetoothPrinterDialog(context);
    if (result == null || !mounted) return;
    final mac = result['mac'] as String;
    final mm  = result['mm'] as int;
    try {
      final connected = await bts.connectPrinter(mac);
      if (!connected) {
        if (mounted) _showError('❌ Gagal konek ke printer!');
        return;
      }
      final success = await bts.printNotaSuplier(
        mm: mm,
        namaToko: nota.namaToko,
        namaSuplier: nota.namaSuplier,
        hariTgl: nota.hariTgl,
        minggu: '',
        items: nota.items.map((i) => {
          'snack': i.jenisSnack,
          'setor': i.setor,
          'sisa': i.sisa,
          'laku': i.laku,
          'total': i.total,
        }).toList(),
        totalKeseluruhan: nota.totalKeseluruhan,
      );
      await bts.disconnectPrinter();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(success ? '✅ Berhasil dicetak!' : '⚠️ Print gagal'),
          backgroundColor: success ? const Color(0xFF059669) : Colors.orange,
        ));
      }
    } catch (e) {
      if (mounted) _showError('Error: $e');
    }
  }

  // ── Print PDF (fallback) ──────────────────────────────────────────────
  Future<void> _printNota(FormNota nota, int mm) async {
    final pdf = pw.Document();
    final double pw0 = mm * PdfPageFormat.mm;
    final double fs = mm == 58 ? 9.0 : 11.0;
    final double fsBold = mm == 58 ? 10.0 : 12.0;

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat(pw0, double.infinity, marginAll: 4 * PdfPageFormat.mm),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(child: pw.Text(nota.namaToko, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fsBold + 2))),
          pw.Divider(thickness: 1),
          pw.Text('Suplier  : ${nota.namaSuplier}', style: pw.TextStyle(fontSize: fs)),
          pw.Text('Hari/Tgl : ${nota.hariTgl}', style: pw.TextStyle(fontSize: fs)),
          pw.SizedBox(height: 4),
          pw.Divider(thickness: 0.5),
          pw.Row(children: [
            pw.Expanded(flex: 3, child: pw.Text('Snack', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs))),
            pw.Expanded(child: pw.Text('Setor', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs))),
            pw.Expanded(child: pw.Text('Sisa', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs))),
            pw.Expanded(child: pw.Text('Laku', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs))),
            pw.Expanded(flex: 2, child: pw.Text('Total', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs))),
          ]),
          pw.Divider(thickness: 0.5),
          ...nota.items.map((item) => pw.Row(children: [
            pw.Expanded(flex: 3, child: pw.Text(item.jenisSnack, style: pw.TextStyle(fontSize: fs))),
            pw.Expanded(child: pw.Text('${item.setor}', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: fs))),
            pw.Expanded(child: pw.Text('${item.sisa}', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: fs))),
            pw.Expanded(child: pw.Text('${item.laku}', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: fs))),
            pw.Expanded(flex: 2, child: pw.Text('Rp${item.total.toStringAsFixed(0)}', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: fs))),
          ])),
          pw.Divider(thickness: 1),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Total Keseluruhan', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs)),
            pw.Text('Rp${nota.totalKeseluruhan.toStringAsFixed(0)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fsBold)),
          ]),
          pw.SizedBox(height: 6),
          pw.Center(child: pw.Text('Terima kasih', style: pw.TextStyle(fontSize: fs, fontStyle: pw.FontStyle.italic))),
        ],
      ),
    ));

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Nota_${nota.namaSuplier}',
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      appBar: AppBar(
        title: const Text('Format Nota', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFF059669),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh_rounded), tooltip: 'Refresh'),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddNota,
        backgroundColor: const Color(0xFF059669),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Buat Nota', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF059669)))
          : _notaList.isEmpty
              ? Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.receipt_long_outlined, size: 70, color: Colors.green.withOpacity(0.2)),
                    const SizedBox(height: 12),
                    Text('Belum ada nota', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
                  ]),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: _notaList.length,
                  itemBuilder: (_, idx) {
                    final nota = _notaList[idx];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        children: [
                          // Header nota
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF059669).withOpacity(0.08),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(nota.namaToko, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF059669))),
                                    Text('Suplier: ${nota.namaSuplier}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                    Text('Hari/Tgl: ${nota.hariTgl}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                                  ]),
                                ),
                                // Print buttons
                                Column(children: [
                                  // Bluetooth
                                  SizedBox(
                                    height: 30,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _printNotaBluetooth(nota),
                                      icon: const Icon(Icons.bluetooth_rounded, size: 13),
                                      label: const Text('BT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF059669),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        elevation: 0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  // PDF fallback
                                  SizedBox(
                                    height: 30,
                                    child: OutlinedButton(
                                      onPressed: () => _printNota(nota, 58),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF059669),
                                        side: const BorderSide(color: Color(0xFF059669)),
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                      ),
                                      child: const Text('PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                    ),
                                  ),
                                ]),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                  onPressed: () async {
                                    try {
                                      await FormatNotaService.deleteNota(nota.id);
                                      setState(() => _notaList.removeAt(idx));
                                    } catch (e) {
                                      _showError('Gagal hapus: $e');
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          // Kolom header tabel
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                            child: Row(children: [
                              _hdr('Snack', flex: 3),
                              _hdr('Setor'),
                              _hdr('Sisa'),
                              _hdr('Laku'),
                              _hdr('Total', flex: 2, right: true),
                            ]),
                          ),
                          // Baris item
                          ...nota.items.map((item) => Padding(
                            padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
                            child: Row(children: [
                              _cell(item.jenisSnack, flex: 3),
                              _cell('${item.setor}', center: true),
                              _cell('${item.sisa}', center: true, color: item.sisa < 0 ? Colors.red : null),
                              _cell('${item.laku}', center: true, color: const Color(0xFF059669)),
                              _cell('Rp${item.total.toStringAsFixed(0)}', flex: 2, right: true),
                            ]),
                          )),
                          // Total bawah
                          Container(
                            margin: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF059669), Color(0xFF10B981)]),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              const Text('Total Keseluruhan', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                              Text('Rp${nota.totalKeseluruhan.toStringAsFixed(0)}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                            ]),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  Widget _hdr(String t, {int flex = 1, bool right = false}) => Expanded(
    flex: flex,
    child: Text(t, textAlign: right ? TextAlign.right : TextAlign.center,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF059669))),
  );

  Widget _cell(String t, {int flex = 1, bool center = false, bool right = false, Color? color}) => Expanded(
    flex: flex,
    child: Text(t,
        textAlign: right ? TextAlign.right : (center ? TextAlign.center : TextAlign.left),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color ?? const Color(0xFF374151))),
  );
}
