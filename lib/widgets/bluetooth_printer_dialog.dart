import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../services/bluetooth_print_service.dart' as bts;

/// Dialog untuk memilih printer Bluetooth dan ukuran kertas
/// Returns: {'mac': String, 'mm': int} atau null jika dibatalkan
Future<Map<String, dynamic>?> showBluetoothPrinterDialog(
    BuildContext context) async {
  return await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => const _BluetoothPrinterSheet(),
  );
}

class _BluetoothPrinterSheet extends StatefulWidget {
  const _BluetoothPrinterSheet();

  @override
  State<_BluetoothPrinterSheet> createState() => _BluetoothPrinterSheetState();
}

class _BluetoothPrinterSheetState extends State<_BluetoothPrinterSheet> {
  List<BluetoothInfo> _printers = [];
  BluetoothInfo? _selected;
  int _selectedMm = 58;
  bool _isLoading = true;
  bool _isPrinting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPrinters();
  }

  Future<void> _loadPrinters() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final btEnabled = await bts.isBluetoothEnabled();
      if (!btEnabled) {
        setState(() { _error = 'Bluetooth tidak aktif. Aktifkan Bluetooth dulu.'; _isLoading = false; });
        return;
      }
      final list = await bts.getPairedPrinters();
      setState(() {
        _printers = list;
        _isLoading = false;
        if (list.isNotEmpty) _selected = list.first;
      });
    } catch (e) {
      setState(() { _error = 'Gagal cari printer: $e'; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 16),

          // Title
          Row(children: [
            const Icon(Icons.bluetooth_rounded, color: Color(0xFF059669), size: 22),
            const SizedBox(width: 8),
            const Text('Pilih Printer Bluetooth',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const Spacer(),
            IconButton(
              onPressed: _loadPrinters,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              tooltip: 'Refresh',
            ),
          ]),
          const SizedBox(height: 12),

          // Error
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                const Icon(Icons.warning_rounded, color: Colors.red, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13))),
              ]),
            ),

          // Loading
          if (_isLoading) const Center(child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: CircularProgressIndicator(color: Color(0xFF059669)),
          )),

          // Printer list
          if (!_isLoading && _error == null) ...[
            if (_printers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('Tidak ada printer yang dipasangkan.\nPasangkan printer via Settings > Bluetooth.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 13))),
              )
            else ...[
              const Text('Printer:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              ...(_printers.map((p) => InkWell(
                onTap: () => setState(() => _selected = p),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _selected?.macAdress == p.macAdress
                        ? const Color(0xFF059669).withOpacity(0.1)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selected?.macAdress == p.macAdress
                          ? const Color(0xFF059669)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Row(children: [
                    Icon(Icons.print_rounded,
                        color: _selected?.macAdress == p.macAdress
                            ? const Color(0xFF059669)
                            : Colors.grey,
                        size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text(p.macAdress, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                    ])),
                    if (_selected?.macAdress == p.macAdress)
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 20),
                  ]),
                ),
              ))),

              const SizedBox(height: 14),

              // Pilih ukuran kertas
              const Text('Ukuran Kertas:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _mmButton(58)),
                const SizedBox(width: 12),
                Expanded(child: _mmButton(80)),
              ]),
              const SizedBox(height: 16),

              // Tombol Print
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isPrinting || _selected == null ? null : () {
                    Navigator.pop(context, {
                      'mac': _selected!.macAdress,
                      'mm': _selectedMm,
                    });
                  },
                  icon: _isPrinting
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.print_rounded),
                  label: Text(_isPrinting ? 'Menghubungkan...' : 'Cetak Sekarang',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ],
          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    );
  }

  Widget _mmButton(int mm) {
    final selected = _selectedMm == mm;
    return GestureDetector(
      onTap: () => setState(() => _selectedMm = mm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF059669) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF059669) : const Color(0xFFE5E7EB),
          ),
        ),
        alignment: Alignment.center,
        child: Text('${mm}mm',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: selected ? Colors.white : Colors.grey[600],
            )),
      ),
    );
  }
}
