import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase_service.dart';
import '../services/bluetooth_print_service.dart' as bts;
import '../widgets/bluetooth_printer_dialog.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class LaporanRow {
  final int? id; // Supabase row id
  String namaSuplier;
  String jenisSnack;
  int setor;
  int laku;
  double hargaDasar;
  double hargaJual;

  LaporanRow({
    this.id,
    required this.namaSuplier,
    required this.jenisSnack,
    required this.setor,
    required this.laku,
    required this.hargaDasar,
    required this.hargaJual,
  });

  int get sisa => setor - laku;
  double get totalBayar => laku * hargaDasar;
  double get keuntungan => laku * (hargaJual - hargaDasar);

  factory LaporanRow.fromSupabase(Map<String, dynamic> j) => LaporanRow(
    id: j['id'] as int?,
    namaSuplier: j['nama_suplier'] ?? '',
    jenisSnack: j['jenis_snack'] ?? '',
    setor: (j['setor'] ?? 0) as int,
    laku: (j['laku'] ?? 0) as int,
    hargaDasar: (j['harga_dasar'] ?? 0).toDouble(),
    hargaJual: (j['harga_jual'] ?? 0).toDouble(),
  );
}

class _LaporanScreenState extends State<LaporanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _namaToko = 'Toko Saya';

  final List<String> _hariLabels = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Laporan Bulanan'
  ];

  // Data per minggu per tab: _weeklyData[minggu][hari]
  // minggu: 0-3 (Minggu 1-4), hari: 0-5 (Senin-Sabtu), 6 = Bulanan
  final List<List<List<LaporanRow>>> _weeklyData =
      List.generate(4, (_) => List.generate(7, (_) => []));
  int _currentWeek = 0; // 0-3 = Minggu 1-4

  bool _isExporting = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    _loadNamaToko();
    _loadData(); // Load from Supabase on startup
  }

  Future<void> _loadNamaToko() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _namaToko = prefs.getString('nama_toko') ?? 'Toko Saya');
  }

  // ── Load data dari Supabase ───────────────────────────────────────
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data = await LaporanService.fetchAll();
      // Reset semua minggu-hari
      final loaded = List.generate(4, (_) => List.generate(7, (_) => <LaporanRow>[])); 
      for (final row in data) {
        final minggu = (row['minggu'] as int? ?? 1) - 1; // 0-indexed
        final hari = (row['hari'] as int? ?? 0);
        if (minggu >= 0 && minggu < 4 && hari >= 0 && hari < 7) {
          loaded[minggu][hari].add(LaporanRow.fromSupabase(row));
        }
      }
      if (mounted) {
        setState(() {
          for (int w = 0; w < 4; w++) {
            for (int d = 0; d < 7; d++) {
              _weeklyData[w][d] = loaded[w][d];
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('⚠️ Gagal load data: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showNota(int tabIndex, String namaSuplier) {
    final hari = _hariLabels[tabIndex];
    final rows = _weeklyData[_currentWeek][tabIndex]
        .where((r) => r.namaSuplier == namaSuplier)
        .toList();
    final total = rows.fold(0.0, (sum, r) => sum + r.totalBayar);
    final now = DateTime.now();
    final tgl = '${now.day}/${now.month}/${now.year}';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(_namaToko,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900)),
              ),
              const Divider(height: 24),
              Text('Suplier : $namaSuplier',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('Hari/Tgl : $hari, $tgl',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                color: const Color(0xFFD1FAE5),
                child: const Row(
                  children: [
                    Expanded(flex: 3, child: Text('Snack', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                    Expanded(child: Text('Setor', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12), textAlign: TextAlign.center)),
                    Expanded(child: Text('Sisa', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12), textAlign: TextAlign.center)),
                    Expanded(child: Text('Laku', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12), textAlign: TextAlign.center)),
                    Expanded(flex: 2, child: Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12), textAlign: TextAlign.right)),
                  ],
                ),
              ),
              ...rows.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text(r.jenisSnack, style: const TextStyle(fontSize: 12))),
                    Expanded(child: Text('${r.setor}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                    Expanded(child: Text('${r.sisa}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                    Expanded(child: Text('${r.laku}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                    Expanded(flex: 2, child: Text('Rp${r.totalBayar.toStringAsFixed(0)}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                  ],
                ),
              )),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Keseluruhan', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('Rp${total.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF059669), fontSize: 15)),
                ],
              ),
              const SizedBox(height: 16),
              // Tombol print 58mm & 80mm
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _printNota(tabIndex, namaSuplier, 58);
                    },
                    icon: const Icon(Icons.print_outlined, size: 16),
                    label: const Text('Print 58mm'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF059669),
                      side: const BorderSide(color: Color(0xFF059669)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _printNota(tabIndex, namaSuplier, 80);
                    },
                    icon: const Icon(Icons.print_rounded, size: 16),
                    label: const Text('Print 80mm'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Dialog pilih ukuran kertas untuk print nota per suplier ─────────
  void _showPrintDialog(int tabIndex, String supplierName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 16),
            const Text('Pilih Metode Print',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('Suplier: $supplierName',
                style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            const SizedBox(height: 20),
            // Bluetooth Print
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _printNotaBluetooth(tabIndex, supplierName);
                },
                icon: const Icon(Icons.bluetooth_rounded),
                label: const Text('Print via Bluetooth',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // PDF Preview/Print
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () { Navigator.pop(ctx); _printNota(tabIndex, supplierName, 58); },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('PDF 58mm'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF059669),
                    side: const BorderSide(color: Color(0xFF059669)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () { Navigator.pop(ctx); _printNota(tabIndex, supplierName, 80); },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('PDF 80mm'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF059669),
                    side: const BorderSide(color: Color(0xFF059669)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () { Navigator.pop(ctx); _showNota(tabIndex, supplierName); },
              icon: const Icon(Icons.visibility_outlined, size: 16),
              label: const Text('Preview Nota'),
              style: TextButton.styleFrom(foregroundColor: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Print via Bluetooth ESC/POS ──────────────────────────────────────
  Future<void> _printNotaBluetooth(int tabIndex, String supplierName) async {
    final result = await showBluetoothPrinterDialog(context);
    if (result == null || !mounted) return;

    final mac = result['mac'] as String;
    final mm  = result['mm'] as int;

    final items = _weeklyData[_currentWeek][tabIndex]
        .where((r) => r.namaSuplier == supplierName)
        .toList();
    if (items.isEmpty) return;

    final now = DateTime.now();
    final hariTgl = '${_hariLabels[tabIndex]}, ${now.day}/${now.month}/${now.year}';
    final minggu  = 'Minggu ${_currentWeek + 1}';
    final totalKeseluruhan = items.fold(0.0, (s, r) => s + r.totalBayar);

    try {
      final connected = await bts.connectPrinter(mac);
      if (!connected) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ Gagal konek ke printer!'), backgroundColor: Colors.red));
        }
        return;
      }

      final success = await bts.printNotaSuplier(
        mm: mm,
        namaToko: _namaToko,
        namaSuplier: supplierName,
        hariTgl: hariTgl,
        minggu: minggu,
        items: items.map((r) => {
          'snack': r.jenisSnack,
          'setor': r.setor,
          'sisa': r.sisa,
          'laku': r.laku,
          'total': r.totalBayar,
        }).toList(),
        totalKeseluruhan: totalKeseluruhan,
      );

      await bts.disconnectPrinter();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(success ? '✅ Berhasil dicetak!' : '⚠️ Print gagal'),
          backgroundColor: success ? const Color(0xFF059669) : Colors.orange,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }


  void _showAddForm(int tabIndex) {
    final suplierCtrl = TextEditingController();
    final snackCtrl = TextEditingController();
    final setorCtrl = TextEditingController();
    final lakuCtrl = TextEditingController();
    final hDasarCtrl = TextEditingController();
    final hJualCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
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
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Tambah Data',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: _inputField(suplierCtrl, 'Nama Suplier', Icons.person_outline)),
                    const SizedBox(width: 12),
                    Expanded(child: _inputField(snackCtrl, 'Jenis Snack', Icons.cookie_outlined)),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _inputField(setorCtrl, 'Setor', Icons.input_rounded, TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(child: _inputField(lakuCtrl, 'Laku', Icons.shopping_cart_outlined, TextInputType.number)),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _inputField(hDasarCtrl, 'Harga Dasar', Icons.money_off_rounded, TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(child: _inputField(hJualCtrl, 'Harga Jual', Icons.sell_outlined, TextInputType.number)),
                  ]),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        // Bersihkan input dari koma (ubah ke titik)
                        String cleanSetor = setorCtrl.text.replaceAll(',', '.');
                        String cleanLaku = lakuCtrl.text.replaceAll(',', '.');
                        String cleanHDasar = hDasarCtrl.text.replaceAll(',', '.');
                        String cleanHJual = hJualCtrl.text.replaceAll(',', '.');

                        final setor = int.tryParse(cleanSetor) ?? 0;
                        final laku = int.tryParse(cleanLaku) ?? 0;
                        final hDasar = double.tryParse(cleanHDasar) ?? 0;
                        final hJual = double.tryParse(cleanHJual) ?? 0;

                        if (suplierCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Nama Suplier harus diisi!'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        if (snackCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Jenis Snack harus diisi!'), backgroundColor: Colors.red),
                          );
                          return;
                        }

                        Navigator.pop(ctx);
                        try {
                          // INSERT ke Supabase
                          final result = await LaporanService.insert(
                            minggu: _currentWeek + 1,
                            hari: tabIndex,
                            namaSuplier: suplierCtrl.text.trim(),
                            jenisSnack: snackCtrl.text.trim(),
                            setor: setor,
                            laku: laku,
                            hargaDasar: hDasar,
                            hargaJual: hJual,
                          );
                          if (mounted) {
                            setState(() {
                              _weeklyData[_currentWeek][tabIndex]
                                  .add(LaporanRow.fromSupabase(result));
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✅ Data berhasil disimpan!'),
                                backgroundColor: Color(0xFF10B981),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('⚠️ Gagal simpan: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                      child: const Text('Simpan',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inputField(TextEditingController ctrl, String label, IconData icon,
      [TextInputType? type]) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF10B981), size: 18),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF10B981), width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Future<void> _exportToExcel() async {
    // Web platform tidak mendukung penyimpanan file langsung
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Export Excel hanya tersedia di Android/Windows'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final bool anyData =
        _weeklyData.any((week) => week.any((day) => day.isNotEmpty));
    if (!anyData) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada data untuk diekspor!')));
      return;
    }
    setState(() => _isExporting = true);
    try {
      var excel = Excel.createExcel();
      excel.delete('Sheet1');

      final sheetNames = [
        'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Bulanan'
      ];

      // Sheet 1-6 (Senin-Sabtu): gabungan semua minggu
      for (int i = 0; i < 6; i++) {
        Sheet sheet = excel[sheetNames[i]];
        sheet.appendRow([
          TextCellValue('Minggu'), TextCellValue('Nama Suplier'),
          TextCellValue('Jenis Snack'), TextCellValue('Setor'),
          TextCellValue('Laku'), TextCellValue('Sisa'),
          TextCellValue('Harga Dasar'), TextCellValue('Harga Jual'),
          TextCellValue('Total Bayar'), TextCellValue('Keuntungan'),
        ]);
        double totalKeuntungan = 0;
        for (int w = 0; w < 4; w++) {
          for (final row in _weeklyData[w][i]) {
            sheet.appendRow([
              TextCellValue('Minggu ${w + 1}'),
              TextCellValue(row.namaSuplier), TextCellValue(row.jenisSnack),
              IntCellValue(row.setor), IntCellValue(row.laku),
              IntCellValue(row.sisa), DoubleCellValue(row.hargaDasar),
              DoubleCellValue(row.hargaJual), DoubleCellValue(row.totalBayar),
              DoubleCellValue(row.keuntungan),
            ]);
            totalKeuntungan += row.keuntungan;
          }
        }
        if (totalKeuntungan > 0) {
          sheet.appendRow([
            TextCellValue(''), TextCellValue(''), TextCellValue(''),
            TextCellValue(''), TextCellValue(''), TextCellValue(''),
            TextCellValue(''), TextCellValue(''), TextCellValue('Total Keuntungan:'),
            DoubleCellValue(totalKeuntungan),
          ]);
        }
      }

      // Sheet 7 (Bulanan): tab index 6
      {
        Sheet sheet = excel[sheetNames[6]];
        sheet.appendRow([
          TextCellValue('Minggu'), TextCellValue('Nama Suplier'),
          TextCellValue('Jenis Snack'), TextCellValue('Setor'),
          TextCellValue('Laku'), TextCellValue('Sisa'),
          TextCellValue('Harga Dasar'), TextCellValue('Harga Jual'),
          TextCellValue('Total Bayar'), TextCellValue('Keuntungan'),
        ]);
        double totalKeuntungan = 0;
        for (int w = 0; w < 4; w++) {
          for (final row in _weeklyData[w][6]) {
            sheet.appendRow([
              TextCellValue('Minggu ${w + 1}'),
              TextCellValue(row.namaSuplier), TextCellValue(row.jenisSnack),
              IntCellValue(row.setor), IntCellValue(row.laku),
              IntCellValue(row.sisa), DoubleCellValue(row.hargaDasar),
              DoubleCellValue(row.hargaJual), DoubleCellValue(row.totalBayar),
              DoubleCellValue(row.keuntungan),
            ]);
            totalKeuntungan += row.keuntungan;
          }
        }
        if (totalKeuntungan > 0) {
          sheet.appendRow([
            TextCellValue(''), TextCellValue(''), TextCellValue(''),
            TextCellValue(''), TextCellValue(''), TextCellValue(''),
            TextCellValue(''), TextCellValue(''), TextCellValue('Total Keuntungan:'),
            DoubleCellValue(totalKeuntungan),
          ]);
        }
      }

      // Sheet 8: Format Nota per Suplier per Hari
      Sheet notaSheet = excel['Format Nota'];
      final now = DateTime.now();
      final tgl = '${now.day}/${now.month}/${now.year}';

      for (int w = 0; w < 4; w++) {
        for (int i = 0; i < 7; i++) {
          if (_weeklyData[w][i].isEmpty) continue;
          final supliers =
              _weeklyData[w][i].map((r) => r.namaSuplier).toSet();
          for (final suplier in supliers) {
            final items = _weeklyData[w][i]
                .where((r) => r.namaSuplier == suplier)
                .toList();
            final totalNota =
                items.fold(0.0, (sum, r) => sum + r.totalBayar);

            notaSheet.appendRow([TextCellValue('"$_namaToko"')]);
            notaSheet.appendRow([TextCellValue('Minggu ${w + 1}')]);
            notaSheet.appendRow([TextCellValue('')]);
            notaSheet.appendRow([
              TextCellValue('Suplier :'), TextCellValue(suplier),
            ]);
            notaSheet.appendRow([
              TextCellValue('Hari/Tgl :'),
              TextCellValue('${sheetNames[i]}, $tgl'),
            ]);
            notaSheet.appendRow([TextCellValue('')]);
            notaSheet.appendRow([
              TextCellValue('Snack'), TextCellValue('Setor'),
              TextCellValue('Sisa'), TextCellValue('Laku'),
              TextCellValue('Total'),
            ]);
            for (final item in items) {
              notaSheet.appendRow([
                TextCellValue(item.jenisSnack),
                IntCellValue(item.setor), IntCellValue(item.sisa),
                IntCellValue(item.laku), DoubleCellValue(item.totalBayar),
              ]);
            }
            notaSheet.appendRow([TextCellValue('')]);
            notaSheet.appendRow([
              TextCellValue(''), TextCellValue(''), TextCellValue(''),
              TextCellValue('Total Keseluruhan'), DoubleCellValue(totalNota),
            ]);
            notaSheet.appendRow([TextCellValue('')]);
            notaSheet.appendRow([
              TextCellValue('====================================='),
            ]);
            notaSheet.appendRow([TextCellValue('')]);
          }
        }
      }

      // Sheet 9: Laporan Bulanan (sesuai sketsa)
      Sheet bulananSheet = excel['Laporan Bulanan'];
      final hariNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
      double grandTotal = 0;

      bulananSheet.appendRow([TextCellValue('LAPORAN BULANAN')]);
      bulananSheet.appendRow([TextCellValue(_namaToko)]);
      bulananSheet.appendRow([TextCellValue('')]);

      for (int w = 0; w < 4; w++) {
        bulananSheet.appendRow([TextCellValue('Minggu ${w + 1}')]);
        double totalMinggu = 0;
        for (int i = 0; i < 6; i++) {
          final keuntHari = _weeklyData[w][i]
              .fold(0.0, (sum, r) => sum + r.keuntungan);
          totalMinggu += keuntHari;
          bulananSheet.appendRow([
            TextCellValue('  ${hariNames[i]}'),
            DoubleCellValue(keuntHari),
          ]);
        }
        bulananSheet.appendRow([
          TextCellValue('  Total Minggu ${w + 1}'),
          DoubleCellValue(totalMinggu),
        ]);
        bulananSheet.appendRow([TextCellValue('')]);
        grandTotal += totalMinggu;
      }

      bulananSheet.appendRow([
        TextCellValue('TOTAL KEUNTUNGAN BULAN INI'),
        DoubleCellValue(grandTotal),
      ]);

      // Sheet 10: Data Suplier
      // Kumpulkan semua kombinasi unik: namaSuplier + jenisSnack + harga
      Sheet suplierSheet = excel['Data Suplier'];
      suplierSheet.appendRow([
        TextCellValue('Nama Suplier'),
        TextCellValue('Jenis Snack'),
        TextCellValue('Harga Dasar'),
        TextCellValue('Harga Jual'),
      ]);

      // Pakai Set untuk hindari duplikat (key = "suplier||snack")
      final seen = <String>{};
      for (int w = 0; w < 4; w++) {
        for (int i = 0; i < 7; i++) {
          for (final row in _weeklyData[w][i]) {
            final key = '${row.namaSuplier}||${row.jenisSnack}';
            if (seen.add(key)) {
              suplierSheet.appendRow([
                TextCellValue(row.namaSuplier),
                TextCellValue(row.jenisSnack),
                DoubleCellValue(row.hargaDasar),
                DoubleCellValue(row.hargaJual),
              ]);
            }
          }
        }
      }

      // Simpan ke temp dir lalu share (agar bisa disimpan ke Downloads/Drive/dll)
      final tempDir = await getTemporaryDirectory();
      final outputFile = p.join(tempDir.path, 'laporan_jualan.xlsx');
      final bytes = excel.save();
      if (bytes != null) {
        final file = File(outputFile)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes);
        if (mounted) {
          await Share.shareXFiles(
            [XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
            subject: 'Laporan Jualan - $_namaToko',
            text: 'Laporan jualan ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
          );
        }
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal ekspor: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      appBar: AppBar(
        title: const Text('Laporan', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFF10B981),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: _isLoading
            ? const Center(
                child: SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                ))
            : IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh dari Supabase',
                onPressed: _loadData,
              ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: _isExporting
                ? const Center(
                    child: SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    ))
                : IconButton(
                    onPressed: _exportToExcel,
                    icon: const Icon(Icons.file_download_rounded),
                    tooltip: 'Ekspor ke Excel',
                  ),
          ),
          // Tombol Pusat Cetak
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: _showPrintCenter,
              icon: const Icon(Icons.print_rounded,
                  color: Colors.white, size: 20),
              label: const Text('Cetak',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700),
          tabs: _hariLabels.map((h) => Tab(text: h)).toList(),
        ),
      ),
      body: Column(
        children: [
          // ── Week selector ───────────────────────────────────────
          Container(
            color: const Color(0xFF10B981),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (w) {
                final selected = _currentWeek == w;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => setState(() => _currentWeek = w),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white
                            : Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Minggu ${w + 1}',
                        style: TextStyle(
                          color: selected
                              ? const Color(0xFF10B981)
                              : Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          // ── Tab content ─────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: List.generate(7, (i) => _buildTabContent(i)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent(int tabIndex) {
    // Tab Laporan Bulanan (index 6): tampilkan auto-summary
    if (tabIndex == 6) return _buildLaporanBulananTab();

    final rows = _weeklyData[_currentWeek][tabIndex];
    final totalKeuntungan = rows.fold(0.0, (sum, r) => sum + r.keuntungan);

    // Group by supplier
    final Map<String, List<LaporanRow>> grouped = {};
    for (final r in rows) {
      grouped.putIfAbsent(r.namaSuplier, () => []).add(r);
    }

    return Column(
      children: [
        // Tambah Button
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _showAddForm(tabIndex),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah Data',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ),

        // Total Keuntungan banner
        if (rows.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF059669), Color(0xFF10B981)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${rows.length} item  •  Total Keuntungan',
                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
                Text(
                  'Rp${totalKeuntungan.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18),
                ),
              ],
            ),
          ),

        // Grouped list by supplier
        Expanded(
          child: rows.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.table_chart_outlined,
                          size: 64, color: Colors.green.withOpacity(0.15)),
                      const SizedBox(height: 12),
                      Text('Belum ada data',
                          style: TextStyle(color: Colors.grey[400])),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  children: [
                    for (final entry in grouped.entries)
                      _buildSupplierGroup(tabIndex, entry.key, entry.value),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildSupplierGroup(
      int tabIndex, String supplierName, List<LaporanRow> items) {
    final subtotalBayar = items.fold(0.0, (s, r) => s + r.totalBayar);
    final subtotalUntung = items.fold(0.0, (s, r) => s + r.keuntungan);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Supplier header + Print button
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    supplierName.isNotEmpty
                        ? supplierName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: Color(0xFF059669),
                        fontWeight: FontWeight.w800,
                        fontSize: 16),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    supplierName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Color(0xFF1F2937)),
                  ),
                ),
                // Print button
                ElevatedButton.icon(
                  onPressed: () =>
                      _showPrintDialog(tabIndex, supplierName),
                  icon: const Icon(Icons.print_rounded, size: 16),
                  label: const Text('Print',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),

          // Column headers — horizontal scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                _fixedHeader('Jenis Snack', 110),
                _fixedHeader('Setor', 55),
                _fixedHeader('Laku', 55),
                _fixedHeader('Sisa', 55),
                _fixedHeader('H.Dasar', 80),
                _fixedHeader('H.Jual', 80),
                _fixedHeader('Total Bayar', 90),
                _fixedHeader('Keuntungan', 90),
                const SizedBox(width: 32),
              ],
            ),
          ),

          // Item rows
          for (int idx = 0; idx < items.length; idx++)
            _buildItemRow(tabIndex, items[idx]),

          // Subtotal footer
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Total Bayar: Rp${subtotalBayar.toStringAsFixed(0)}',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(width: 16),
                Text(
                  'Untung: Rp${subtotalUntung.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF059669)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow(int tabIndex, LaporanRow r) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          _fixedCell(r.jenisSnack, 110),
          _fixedCell(r.setor.toString(), 55, align: TextAlign.center),
          _fixedCell(r.laku.toString(), 55,
              align: TextAlign.center, color: const Color(0xFF10B981)),
          _fixedCell(r.sisa.toString(), 55,
              align: TextAlign.center,
              color: r.sisa < 0 ? Colors.red : Colors.orange),
          _fixedCell('Rp${r.hargaDasar.toStringAsFixed(0)}', 80,
              align: TextAlign.right, color: Colors.grey[600]),
          _fixedCell('Rp${r.hargaJual.toStringAsFixed(0)}', 80,
              align: TextAlign.right, color: Colors.grey[600]),
          _fixedCell('Rp${r.totalBayar.toStringAsFixed(0)}', 90,
              align: TextAlign.right),
          _fixedCell('Rp${r.keuntungan.toStringAsFixed(0)}', 90,
              align: TextAlign.right, color: const Color(0xFF059669)),
          SizedBox(
            width: 32,
            child: GestureDetector(
              onTap: () async {
                if (r.id == null) return;
                try {
                  await LaporanService.delete(r.id!);
                  setState(() {
                    _weeklyData[_currentWeek][tabIndex].remove(r);
                  });
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Gagal hapus: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Icon(Icons.delete_outline,
                  color: Colors.redAccent, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ── Generate & print thermal nota ───────────────────────────────

  Future<void> _printNota(
      int tabIndex, String supplierName, int paperWidthMm) async {
    final items = _weeklyData[_currentWeek][tabIndex]
        .where((r) => r.namaSuplier == supplierName)
        .toList();
    if (items.isEmpty) return;

    final now = DateTime.now();
    final tgl = '${now.day}/${now.month}/${now.year}';
    final hari = _hariLabels[tabIndex];
    final minggu = 'Minggu ${_currentWeek + 1}';
    final totalBayar = items.fold(0.0, (s, r) => s + r.totalBayar);

    // Paper dimensions
    final double pageWidthPt = paperWidthMm * PdfPageFormat.mm;
    // Font size adaptive to paper width
    final double fs = paperWidthMm == 58 ? 9.0 : 11.0;
    final double fsSmall = paperWidthMm == 58 ? 8.0 : 9.5;
    final double fsBold = paperWidthMm == 58 ? 10.0 : 12.0;

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          pageWidthPt,
          double.infinity,
          marginAll: 4 * PdfPageFormat.mm,
        ),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Store name
              pw.Center(
                child: pw.Text(
                  _namaToko,
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: fsBold + 2),
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 2),

              // Header info
              pw.Row(children: [
                pw.Text('Suplier : ',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: fs)),
                pw.Text(supplierName,
                    style: pw.TextStyle(fontSize: fs)),
              ]),
              pw.Row(children: [
                pw.Text('Hari/Tgl : ',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: fs)),
                pw.Text('$hari, $tgl',
                    style: pw.TextStyle(fontSize: fs)),
              ]),
              pw.Row(children: [
                pw.Text('Minggu : ',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: fs)),
                pw.Text(minggu,
                    style: pw.TextStyle(fontSize: fs)),
              ]),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 1),

              // Table header
              pw.Row(children: [
                pw.Expanded(
                    flex: 3,
                    child: pw.Text('Snack',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: fsSmall))),
                pw.Expanded(
                    child: pw.Text('Setor',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: fsSmall))),
                pw.Expanded(
                    child: pw.Text('Sisa',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: fsSmall))),
                pw.Expanded(
                    child: pw.Text('Laku',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: fsSmall))),
                pw.Expanded(
                    flex: 2,
                    child: pw.Text('Total',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: fsSmall))),
              ]),
              pw.Divider(thickness: 0.5),

              // Item rows
              ...items.map(
                (item) => pw.Row(children: [
                  pw.Expanded(
                      flex: 3,
                      child: pw.Text(item.jenisSnack,
                          style: pw.TextStyle(fontSize: fsSmall))),
                  pw.Expanded(
                      child: pw.Text('${item.setor}',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: fsSmall))),
                  pw.Expanded(
                      child: pw.Text('${item.sisa}',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: fsSmall))),
                  pw.Expanded(
                      child: pw.Text('${item.laku}',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: fsSmall))),
                  pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                          'Rp${item.totalBayar.toStringAsFixed(0)}',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(fontSize: fsSmall))),
                ]),
              ),

              pw.Divider(thickness: 1),
              // Total
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Keseluruhan',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: fs)),
                  pw.Text('Rp${totalBayar.toStringAsFixed(0)}',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: fsBold)),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Center(
                child: pw.Text('Terima kasih',
                    style: pw.TextStyle(
                        fontSize: fsSmall,
                        fontStyle: pw.FontStyle.italic)),
              ),
              pw.SizedBox(height: 4),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Nota_${supplierName}_$hari',
    );
  }

  // ── Tab Laporan Bulanan: auto-summary dari sheet 1-6 ────────────
  Widget _buildLaporanBulananTab() {
    final hariNames = ['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu'];
    double grandTotal = 0;
    final List<Map<String, dynamic>> weeks = [];

    for (int w = 0; w < 4; w++) {
      double totalMinggu = 0;
      final List<Map<String, dynamic>> hariData = [];
      for (int i = 0; i < 6; i++) {
        final keunt = _weeklyData[w][i]
            .fold(0.0, (s, r) => s + r.keuntungan);
        totalMinggu += keunt;
        hariData.add({'hari': hariNames[i], 'keunt': keunt});
      }
      grandTotal += totalMinggu;
      weeks.add({'minggu': w + 1, 'total': totalMinggu, 'hari': hariData});
    }

    return Column(
      children: [
        // Print button
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Cetak Laporan Bulanan',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 20),
                        Row(children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _printLaporanBulanan(58);
                              },
                              icon: const Icon(Icons.receipt_outlined),
                              label: const Text('58 mm'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _printLaporanBulanan(80);
                              },
                              icon: const Icon(Icons.receipt_long_outlined),
                              label: const Text('80 mm'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF059669),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.print_rounded),
              label: const Text('Cetak Laporan Bulanan',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ),

        // Grand total banner
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF059669), Color(0xFF10B981)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Keuntungan Bulan Ini',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              Text('Rp${grandTotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18)),
            ],
          ),
        ),

        // Weekly breakdown list
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: weeks.map((week) {
              final hariList =
                  week['hari'] as List<Map<String, dynamic>>;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3))
                  ],
                ),
                child: Column(
                  children: [
                    // Minggu header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.1),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Minggu ${week['minggu']}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: Color(0xFF059669))),
                          Text(
                              'Rp${(week['total'] as double).toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: Color(0xFF10B981))),
                        ],
                      ),
                    ),
                    // Hari rows
                    ...hariList.map((h) => Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(h['hari'],
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF374151))),
                              Text(
                                  'Rp${(h['keunt'] as double).toStringAsFixed(0)}',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: (h['keunt'] as double) > 0
                                          ? const Color(0xFF059669)
                                          : Colors.grey[400])),
                            ],
                          ),
                        )),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ── PUSAT CETAK — jelas berlabel Sheet 7, 8, 9 ──────────────────
  void _showPrintCenter() {
    final hariLabels = ['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu'];
    int selectedHari = _tabController.index < 6 ? _tabController.index : 0;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (ctx, scrollCtrl) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('🖨 Pusat Cetak',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('Pilih dokumen yang ingin dicetak ke thermal printer',
                    style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                const SizedBox(height: 20),

                // ── SHEET 7: Format Nota ──────────────────────────
                _printCenterSection(
                  badge: 'SHEET 7',
                  badgeColor: const Color(0xFF6C63FF),
                  title: 'Format Nota',
                  subtitle: 'Nota pengambilan per supplier per hari',
                  icon: Icons.receipt_long_rounded,
                  extra: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      const Text('Pilih Hari:',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: List.generate(6, (i) {
                          final sel = selectedHari == i;
                          return ChoiceChip(
                            label: Text(hariLabels[i]),
                            selected: sel,
                            onSelected: (_) =>
                                setModal(() => selectedHari = i),
                            selectedColor:
                                const Color(0xFF6C63FF).withOpacity(0.2),
                            labelStyle: TextStyle(
                                color: sel
                                    ? const Color(0xFF6C63FF)
                                    : Colors.grey[700],
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.normal),
                          );
                        }),
                      ),
                      const SizedBox(height: 10),
                      // Supplier list for selected day
                      Builder(builder: (_) {
                        final rows = _weeklyData[_currentWeek]
                            [selectedHari];
                        final suppliers = rows
                            .map((r) => r.namaSuplier)
                            .toSet()
                            .toList();
                        if (suppliers.isEmpty) {
                          return Text(
                              'Belum ada data untuk ${hariLabels[selectedHari]}',
                              style: TextStyle(color: Colors.grey[400]));
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Pilih Supplier:',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13)),
                            const SizedBox(height: 8),
                            ...suppliers.map((sup) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(children: [
                                    Expanded(
                                      child: Text(sup,
                                          style: const TextStyle(
                                              fontSize: 14)),
                                    ),
                                    OutlinedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _printNota(selectedHari, sup, 58);
                                      },
                                      style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              const Color(0xFF6C63FF),
                                          side: const BorderSide(
                                              color: Color(0xFF6C63FF)),
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4)),
                                      child: const Text('58mm'),
                                    ),
                                    const SizedBox(width: 6),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _printNota(selectedHari, sup, 80);
                                      },
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF6C63FF),
                                          foregroundColor: Colors.white,
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4)),
                                      child: const Text('80mm'),
                                    ),
                                  ]),
                                )),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── SHEET 8: Laporan Bulanan ──────────────────────
                _printCenterSection(
                  badge: 'SHEET 8',
                  badgeColor: const Color(0xFF10B981),
                  title: 'Laporan Bulanan',
                  subtitle: 'Rekap keuntungan Minggu 1–4 otomatis dari data harian',
                  icon: Icons.calendar_month_rounded,
                  extra: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _printLaporanBulanan(58);
                          },
                          icon: const Icon(Icons.receipt_outlined, size: 16),
                          label: const Text('Print 58mm'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF10B981),
                              side: const BorderSide(
                                  color: Color(0xFF10B981)),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _printLaporanBulanan(80);
                          },
                          icon: const Icon(Icons.receipt_long_outlined,
                              size: 16),
                          label: const Text('Print 80mm'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12)),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),

                // ── SHEET 9: Data Suplier ─────────────────────────
                _printCenterSection(
                  badge: 'SHEET 9',
                  badgeColor: const Color(0xFFF59E0B),
                  title: 'Data Suplier',
                  subtitle: 'Daftar nama suplier, jenis snack, harga dasar & jual',
                  icon: Icons.people_alt_rounded,
                  extra: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _printDataSuplier(58);
                          },
                          icon: const Icon(Icons.receipt_outlined, size: 16),
                          label: const Text('Print 58mm'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFF59E0B),
                              side: const BorderSide(
                                  color: Color(0xFFF59E0B)),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _printDataSuplier(80);
                          },
                          icon: const Icon(Icons.receipt_long_outlined,
                              size: 16),
                          label: const Text('Print 80mm'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12)),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _printCenterSection({
    required String badge,
    required Color badgeColor,
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget extra,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: badgeColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(8)),
              child: Text(badge,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11)),
            ),
            const SizedBox(width: 10),
            Icon(icon, color: badgeColor, size: 20),
            const SizedBox(width: 8),
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: badgeColor)),
          ]),
          const SizedBox(height: 6),
          Text(subtitle,
              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          extra,
        ],
      ),
    );
  }

  // ── Dispatch print menu ──────────────────────────────────────────
  void _showPrintMenuDialog(String type, int paperWidthMm) {
    if (type == 'bulanan') {
      _printLaporanBulanan(paperWidthMm);
    } else if (type == 'suplier') {
      _printDataSuplier(paperWidthMm);
    }
  }

  // ── Print Laporan Bulanan ────────────────────────────────────────
  Future<void> _printLaporanBulanan(int paperWidthMm) async {
    final hariNames = ['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu'];
    final now = DateTime.now();
    final bulan = '${now.month}/${now.year}';
    final double pageWidthPt = paperWidthMm * PdfPageFormat.mm;
    final double fs = paperWidthMm == 58 ? 9.0 : 11.0;
    final double fsBold = paperWidthMm == 58 ? 10.0 : 13.0;

    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat(pageWidthPt, double.infinity,
          marginAll: 4 * PdfPageFormat.mm),
      build: (pw.Context ctx) {
        double grandTotal = 0;
        final List<pw.Widget> rows = [];

        for (int w = 0; w < 4; w++) {
          double totalMinggu = 0;
          rows.add(pw.SizedBox(height: 4));
          rows.add(pw.Text('Minggu ${w + 1}',
              style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold, fontSize: fs)));
          rows.add(pw.Divider(thickness: 0.5));

          for (int i = 0; i < 6; i++) {
            final keunt = _weeklyData[w][i]
                .fold(0.0, (s, r) => s + r.keuntungan);
            totalMinggu += keunt;
            rows.add(pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('  ${hariNames[i]}',
                    style: pw.TextStyle(fontSize: fs)),
                pw.Text('Rp${keunt.toStringAsFixed(0)}',
                    style: pw.TextStyle(fontSize: fs)),
              ],
            ));
          }

          grandTotal += totalMinggu;
          rows.add(pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Minggu ${w + 1}',
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: fs)),
              pw.Text('Rp${totalMinggu.toStringAsFixed(0)}',
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: fs)),
            ],
          ));
        }

        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
                child: pw.Text('LAPORAN BULANAN',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: fsBold + 1))),
            pw.Center(
                child: pw.Text(_namaToko,
                    style: pw.TextStyle(fontSize: fs))),
            pw.Center(
                child: pw.Text('Bulan: $bulan',
                    style: pw.TextStyle(fontSize: fs))),
            pw.Divider(thickness: 1),
            ...rows,
            pw.Divider(thickness: 1),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL KEUNTUNGAN',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: fsBold)),
                pw.Text('Rp${grandTotal.toStringAsFixed(0)}',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: fsBold)),
              ],
            ),
            pw.SizedBox(height: 8),
          ],
        );
      },
    ));

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Laporan_Bulanan_${now.month}_${now.year}',
    );
  }

  // ── Print Data Suplier ───────────────────────────────────────────
  Future<void> _printDataSuplier(int paperWidthMm) async {
    final double pageWidthPt = paperWidthMm * PdfPageFormat.mm;
    final double fs = paperWidthMm == 58 ? 8.5 : 10.5;
    final double fsBold = paperWidthMm == 58 ? 10.0 : 12.0;

    // Kumpulkan data unik
    final seen = <String>{};
    final List<LaporanRow> uniqueItems = [];
    for (int w = 0; w < 4; w++) {
      for (int i = 0; i < 7; i++) {
        for (final row in _weeklyData[w][i]) {
          final key = '${row.namaSuplier}||${row.jenisSnack}';
          if (seen.add(key)) uniqueItems.add(row);
        }
      }
    }

    if (uniqueItems.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Belum ada data suplier untuk dicetak')));
      }
      return;
    }

    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat(pageWidthPt, double.infinity,
          marginAll: 4 * PdfPageFormat.mm),
      build: (pw.Context ctx) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
                child: pw.Text('DATA SUPLIER',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: fsBold + 1))),
            pw.Center(
                child: pw.Text(_namaToko,
                    style: pw.TextStyle(fontSize: fs))),
            pw.Divider(thickness: 1),
            // Header
            pw.Row(children: [
              pw.Expanded(
                  flex: 2,
                  child: pw.Text('Nama Suplier',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: fs))),
              pw.Expanded(
                  flex: 2,
                  child: pw.Text('Jenis Snack',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: fs))),
              pw.Expanded(
                  child: pw.Text('H.Dasar',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: fs))),
              pw.Expanded(
                  child: pw.Text('H.Jual',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: fs))),
            ]),
            pw.Divider(thickness: 0.5),
            // Data rows
            ...uniqueItems.map((item) => pw.Row(children: [
                  pw.Expanded(
                      flex: 2,
                      child: pw.Text(item.namaSuplier,
                          style: pw.TextStyle(fontSize: fs))),
                  pw.Expanded(
                      flex: 2,
                      child: pw.Text(item.jenisSnack,
                          style: pw.TextStyle(fontSize: fs))),
                  pw.Expanded(
                      child: pw.Text(
                          item.hargaDasar.toStringAsFixed(0),
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(fontSize: fs))),
                  pw.Expanded(
                      child: pw.Text(
                          item.hargaJual.toStringAsFixed(0),
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(fontSize: fs))),
                ])),
            pw.Divider(thickness: 1),
            pw.SizedBox(height: 4),
          ],
        );
      },
    ));

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Data_Suplier',
    );
  }

  // Fixed-width cell helpers for horizontal-scroll table
  Widget _fixedHeader(String text, double width) {
    return SizedBox(
      width: width,
      child: Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: Color(0xFF059669))),
    );
  }

  Widget _fixedCell(String text, double width,
      {TextAlign align = TextAlign.left, Color? color}) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color ?? const Color(0xFF374151)),
      ),
    );
  }

  Widget _headerCell(String text, {required int flex}) {

    return Expanded(
      flex: flex,
      child: Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: Color(0xFF059669))),
    );
  }

  Widget _dataCell(String text, {required int flex, Color? color}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color ?? const Color(0xFF374151)),
        textAlign: TextAlign.center,
      ),
    );
  }
}
