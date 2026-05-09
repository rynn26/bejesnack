import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

/// Helper: format rupiah
String _rp(double v) => 'Rp${v.toStringAsFixed(0)}';

// ── Koneksi Bluetooth ──────────────────────────────────────────────────────

Future<List<BluetoothInfo>> getPairedPrinters() async =>
    await PrintBluetoothThermal.pairedBluetooths;

Future<bool> isBluetoothEnabled() async =>
    await PrintBluetoothThermal.bluetoothEnabled;

Future<bool> connectPrinter(String macAddress) async =>
    await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);

Future<bool> disconnectPrinter() async =>
    await PrintBluetoothThermal.disconnect;

Future<bool> get isConnected async =>
    await PrintBluetoothThermal.connectionStatus;

// ── Paper Config ───────────────────────────────────────────────────────────

PaperSize _paperSize(int mm) =>
    mm <= 58 ? PaperSize.mm58 : PaperSize.mm80;

// ── Print Nota Suplier ─────────────────────────────────────────────────────

Future<bool> printNotaSuplier({
  required int mm,
  required String namaToko,
  required String namaSuplier,
  required String hariTgl,
  required String minggu,
  required List<Map<String, dynamic>> items,
  required double totalKeseluruhan,
}) async {
  final profile = await CapabilityProfile.load();
  final generator = Generator(_paperSize(mm), profile);
  final List<int> bytes = [];

  bytes.addAll(generator.text(namaToko,
      styles: const PosStyles(bold: true, align: PosAlign.center,
          height: PosTextSize.size2, width: PosTextSize.size1)));
  bytes.addAll(generator.hr());
  bytes.addAll(generator.text('Suplier : $namaSuplier',
      styles: const PosStyles(bold: true)));
  bytes.addAll(generator.text('Hari/Tgl: $hariTgl'));
  if (minggu.isNotEmpty) bytes.addAll(generator.text('Minggu  : $minggu'));
  bytes.addAll(generator.hr());

  final colSnack = mm <= 58 ? 14 : 20;

  bytes.addAll(generator.row([
    PosColumn(text: 'Snack', width: _colW(mm, 'snack'), styles: const PosStyles(bold: true)),
    PosColumn(text: 'Str',   width: _colW(mm, 'num'),   styles: const PosStyles(bold: true, align: PosAlign.center)),
    PosColumn(text: 'Sisa',  width: _colW(mm, 'num'),   styles: const PosStyles(bold: true, align: PosAlign.center)),
    PosColumn(text: 'Laku',  width: _colW(mm, 'num'),   styles: const PosStyles(bold: true, align: PosAlign.center)),
    PosColumn(text: 'Total', width: _colW(mm, 'total'), styles: const PosStyles(bold: true, align: PosAlign.right)),
  ]));
  bytes.addAll(generator.hr(ch: '-'));

  for (final item in items) {
    bytes.addAll(generator.row([
      PosColumn(text: _truncate(item['snack'].toString(), colSnack), width: _colW(mm, 'snack')),
      PosColumn(text: '${item['setor']}', width: _colW(mm, 'num'), styles: const PosStyles(align: PosAlign.center)),
      PosColumn(text: '${item['sisa']}',  width: _colW(mm, 'num'), styles: const PosStyles(align: PosAlign.center)),
      PosColumn(text: '${item['laku']}',  width: _colW(mm, 'num'), styles: const PosStyles(align: PosAlign.center)),
      PosColumn(text: _rp((item['total'] as num).toDouble()), width: _colW(mm, 'total'), styles: const PosStyles(align: PosAlign.right)),
    ]));
  }

  bytes.addAll(generator.hr());
  bytes.addAll(generator.row([
    PosColumn(text: 'TOTAL', width: 8, styles: const PosStyles(bold: true)),
    PosColumn(text: _rp(totalKeseluruhan), width: 4,
        styles: const PosStyles(bold: true, align: PosAlign.right)),
  ]));
  bytes.addAll(generator.feed(1));
  bytes.addAll(generator.text('Terima kasih!',
      styles: const PosStyles(align: PosAlign.center)));
  bytes.addAll(generator.feed(3));
  bytes.addAll(generator.cut());

  return await PrintBluetoothThermal.writeBytes(bytes);
}

// ── Print Laporan Bulanan ──────────────────────────────────────────────────

Future<bool> printLaporanBulanan({
  required int mm,
  required String namaToko,
  required String bulan,
  required List<Map<String, dynamic>> weeks,
  required double grandTotal,
}) async {
  final profile = await CapabilityProfile.load();
  final generator = Generator(_paperSize(mm), profile);
  final List<int> bytes = [];

  bytes.addAll(generator.text('LAPORAN BULANAN',
      styles: const PosStyles(bold: true, align: PosAlign.center,
          height: PosTextSize.size2, width: PosTextSize.size1)));
  bytes.addAll(generator.text(namaToko, styles: const PosStyles(align: PosAlign.center)));
  bytes.addAll(generator.text('Bulan: $bulan', styles: const PosStyles(align: PosAlign.center)));
  bytes.addAll(generator.hr());

  for (final week in weeks) {
    bytes.addAll(generator.text('Minggu ${week['minggu']}',
        styles: const PosStyles(bold: true)));
    bytes.addAll(generator.hr(ch: '-'));
    for (final h in week['hari'] as List) {
      bytes.addAll(generator.row([
        PosColumn(text: '  ${h['hari']}', width: 8),
        PosColumn(text: _rp((h['keunt'] as num).toDouble()), width: 4,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }
    bytes.addAll(generator.row([
      PosColumn(text: 'Total Minggu ${week['minggu']}', width: 8,
          styles: const PosStyles(bold: true)),
      PosColumn(text: _rp((week['total'] as num).toDouble()), width: 4,
          styles: const PosStyles(bold: true, align: PosAlign.right)),
    ]));
    bytes.addAll(generator.feed(1));
  }

  bytes.addAll(generator.hr());
  bytes.addAll(generator.row([
    PosColumn(text: 'TOTAL KEUNTUNGAN', width: 7, styles: const PosStyles(bold: true)),
    PosColumn(text: _rp(grandTotal), width: 5,
        styles: const PosStyles(bold: true, align: PosAlign.right)),
  ]));
  bytes.addAll(generator.feed(3));
  bytes.addAll(generator.cut());

  return await PrintBluetoothThermal.writeBytes(bytes);
}

// ── Print Data Suplier ────────────────────────────────────────────────────

Future<bool> printDataSuplier({
  required int mm,
  required String namaToko,
  required List<Map<String, dynamic>> items,
}) async {
  final profile = await CapabilityProfile.load();
  final generator = Generator(_paperSize(mm), profile);
  final List<int> bytes = [];

  bytes.addAll(generator.text('DATA SUPLIER',
      styles: const PosStyles(bold: true, align: PosAlign.center,
          height: PosTextSize.size2, width: PosTextSize.size1)));
  bytes.addAll(generator.text(namaToko, styles: const PosStyles(align: PosAlign.center)));
  bytes.addAll(generator.hr());
  bytes.addAll(generator.row([
    PosColumn(text: 'Nama/Snack', width: 6, styles: const PosStyles(bold: true)),
    PosColumn(text: 'H.Dasar',   width: 3, styles: const PosStyles(bold: true, align: PosAlign.right)),
    PosColumn(text: 'H.Jual',    width: 3, styles: const PosStyles(bold: true, align: PosAlign.right)),
  ]));
  bytes.addAll(generator.hr(ch: '-'));

  String? lastNama;
  for (final item in items) {
    final nama = item['nama'] as String;
    if (nama != lastNama) {
      lastNama = nama;
      bytes.addAll(generator.text(nama, styles: const PosStyles(bold: true)));
    }
    bytes.addAll(generator.row([
      PosColumn(text: '  ${_truncate(item['snack'].toString(), mm <= 58 ? 16 : 22)}', width: 6),
      PosColumn(text: _rp((item['hDasar'] as num).toDouble()), width: 3,
          styles: const PosStyles(align: PosAlign.right)),
      PosColumn(text: _rp((item['hJual'] as num).toDouble()),  width: 3,
          styles: const PosStyles(align: PosAlign.right)),
    ]));
  }

  bytes.addAll(generator.hr());
  bytes.addAll(generator.feed(3));
  bytes.addAll(generator.cut());

  return await PrintBluetoothThermal.writeBytes(bytes);
}

// ── Helpers ────────────────────────────────────────────────────────────────

String _truncate(String s, int maxLen) =>
    s.length > maxLen ? s.substring(0, maxLen) : s;

int _colW(int mm, String type) {
  if (mm <= 58) {
    if (type == 'snack') return 5;
    if (type == 'num')   return 2;
    if (type == 'total') return 3;
  } else {
    if (type == 'snack') return 6;
    if (type == 'num')   return 2;
    if (type == 'total') return 2;
  }
  return 3;
}
