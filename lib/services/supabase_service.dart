import 'package:supabase_flutter/supabase_flutter.dart';

/// ─── Konfigurasi Supabase ───────────────────────────────────────────────────
const String supabaseUrl = 'https://ifkxwxvzqtygizvbnmlq.supabase.co';
const String supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imlma3h3eHZ6cXR5Z2l6dmJubWxxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgzMTQ1NzEsImV4cCI6MjA5Mzg5MDU3MX0.FnpOb61PGHlWqa4Sewtw9yF_PHReG7J_oE56uRwDXnA';

/// Shortcut client global
SupabaseClient get supabase => Supabase.instance.client;

// ═══════════════════════════════════════════════════════════════════════════
//  TABLE: laporan_data
//  Kolom: id, minggu (int 1-4), hari (int 0-6), nama_suplier, jenis_snack,
//          setor (int), laku (int), harga_dasar (float), harga_jual (float),
//          created_at (timestampz default now())
// ═══════════════════════════════════════════════════════════════════════════

class LaporanService {
  static const _table = 'laporan_data';

  /// Ambil semua data laporan
  static Future<List<Map<String, dynamic>>> fetchAll() async {
    final res = await supabase
        .from(_table)
        .select()
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  /// Ambil data laporan berdasarkan minggu & hari tertentu
  static Future<List<Map<String, dynamic>>> fetchByWeekDay(
      int minggu, int hari) async {
    final res = await supabase
        .from(_table)
        .select()
        .eq('minggu', minggu)
        .eq('hari', hari)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  /// Tambah baris laporan baru
  static Future<Map<String, dynamic>> insert({
    required int minggu,
    required int hari,
    required String namaSuplier,
    required String jenisSnack,
    required int setor,
    required int laku,
    required double hargaDasar,
    required double hargaJual,
  }) async {
    final res = await supabase
        .from(_table)
        .insert({
          'minggu': minggu,
          'hari': hari,
          'nama_suplier': namaSuplier,
          'jenis_snack': jenisSnack,
          'setor': setor,
          'laku': laku,
          'harga_dasar': hargaDasar,
          'harga_jual': hargaJual,
        })
        .select()
        .single();
    return res;
  }

  /// Update data laporan berdasarkan id
  static Future<void> update({
    required int id,
    required String namaSuplier,
    required String jenisSnack,
    required int setor,
    required int laku,
    required double hargaDasar,
    required double hargaJual,
  }) async {
    await supabase.from(_table).update({
      'nama_suplier': namaSuplier,
      'jenis_snack': jenisSnack,
      'setor': setor,
      'laku': laku,
      'harga_dasar': hargaDasar,
      'harga_jual': hargaJual,
    }).eq('id', id);
  }

  /// Hapus satu baris laporan berdasarkan id
  static Future<void> delete(int id) async {
    await supabase.from(_table).delete().eq('id', id);
  }

  /// Hapus semua data dalam satu minggu & hari
  static Future<void> deleteByWeekDay(int minggu, int hari) async {
    await supabase
        .from(_table)
        .delete()
        .eq('minggu', minggu)
        .eq('hari', hari);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TABLE: suppliers
//  Kolom: id, nama (text), kontak (text), barang (text),
//          created_at (timestampz default now())
// ═══════════════════════════════════════════════════════════════════════════

class SupplierService {
  static const _table = 'suppliers';

  /// Ambil semua supplier
  static Future<List<Map<String, dynamic>>> fetchAll() async {
    final res = await supabase
        .from(_table)
        .select()
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  /// Tambah supplier baru
  static Future<Map<String, dynamic>> insert({
    required String nama,
    required String kontak,
    required String barang,
  }) async {
    final res = await supabase
        .from(_table)
        .insert({
          'nama': nama,
          'kontak': kontak,
          'barang': barang,
        })
        .select()
        .single();
    return res;
  }

  /// Update supplier berdasarkan id
  static Future<void> update({
    required int id,
    required String nama,
    required String kontak,
    required String barang,
  }) async {
    await supabase.from(_table).update({
      'nama': nama,
      'kontak': kontak,
      'barang': barang,
    }).eq('id', id);
  }

  /// Hapus supplier berdasarkan id
  static Future<void> delete(int id) async {
    await supabase.from(_table).delete().eq('id', id);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TABLE: pesanan
//  Kolom: id, nama_pelanggan, nama_barang, jumlah (int), harga (float),
//          catatan (text), selesai (bool default false),
//          tanggal (date), created_at (timestampz default now())
// ═══════════════════════════════════════════════════════════════════════════

class PesananService {
  static const _table = 'pesanan';

  /// Ambil semua pesanan (terbaru dahulu)
  static Future<List<Map<String, dynamic>>> fetchAll() async {
    final res = await supabase
        .from(_table)
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  /// Tambah pesanan baru
  static Future<Map<String, dynamic>> insert({
    required String namaPelanggan,
    required String namaBarang,
    required int jumlah,
    required double harga,
    required String catatan,
    required DateTime tanggal,
  }) async {
    final res = await supabase
        .from(_table)
        .insert({
          'nama_pelanggan': namaPelanggan,
          'nama_barang': namaBarang,
          'jumlah': jumlah,
          'harga': harga,
          'catatan': catatan,
          'selesai': false,
          'tanggal': tanggal.toIso8601String().substring(0, 10),
        })
        .select()
        .single();
    return res;
  }

  /// Update pesanan berdasarkan id
  static Future<void> update({
    required int id,
    required String namaPelanggan,
    required String namaBarang,
    required int jumlah,
    required double harga,
    required String catatan,
  }) async {
    await supabase.from(_table).update({
      'nama_pelanggan': namaPelanggan,
      'nama_barang': namaBarang,
      'jumlah': jumlah,
      'harga': harga,
      'catatan': catatan,
    }).eq('id', id);
  }

  /// Toggle status selesai
  static Future<void> toggleSelesai(int id, bool selesai) async {
    await supabase.from(_table).update({'selesai': selesai}).eq('id', id);
  }

  /// Hapus pesanan berdasarkan id
  static Future<void> delete(int id) async {
    await supabase.from(_table).delete().eq('id', id);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TABLE: format_nota + format_nota_items (Sheet 7 – input mandiri)
// ═══════════════════════════════════════════════════════════════════════════

class FormatNotaService {
  static const _nota = 'format_nota';
  static const _items = 'format_nota_items';

  /// Ambil semua nota (terbaru dahulu), beserta items-nya
  static Future<List<Map<String, dynamic>>> fetchAll() async {
    final res = await supabase
        .from(_nota)
        .select('*, format_nota_items(*)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  /// Buat nota baru + items sekaligus
  static Future<Map<String, dynamic>> insertNota({
    required String namaToko,
    required String namaSuplier,
    required String hariTgl,
    required List<Map<String, dynamic>> items, // {jenis_snack, setor, laku, harga}
  }) async {
    // 1. Insert header nota
    final nota = await supabase.from(_nota).insert({
      'nama_toko': namaToko,
      'nama_suplier': namaSuplier,
      'hari_tgl': hariTgl,
    }).select().single();

    final notaId = nota['id'] as int;

    // 2. Insert semua items
    if (items.isNotEmpty) {
      await supabase.from(_items).insert(
        items.map((item) => {...item, 'nota_id': notaId}).toList(),
      );
    }
    return nota;
  }

  /// Hapus nota (items terhapus otomatis via CASCADE)
  static Future<void> deleteNota(int notaId) async {
    await supabase.from(_nota).delete().eq('id', notaId);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TABLE: data_suplier (Sheet 9 – daftar harga per suplier)
//  Kolom: id, nama_suplier, jenis_snack, harga_dasar, harga_jual
// ═══════════════════════════════════════════════════════════════════════════

class DataSuplierHargaService {
  static const _table = 'data_suplier';

  /// Ambil semua data suplier
  static Future<List<Map<String, dynamic>>> fetchAll() async {
    final res = await supabase
        .from(_table)
        .select()
        .order('nama_suplier', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  /// Tambah entri baru
  static Future<Map<String, dynamic>> insert({
    required String namaSuplier,
    required String jenisSnack,
    required double hargaDasar,
    required double hargaJual,
  }) async {
    final res = await supabase.from(_table).insert({
      'nama_suplier': namaSuplier,
      'jenis_snack': jenisSnack,
      'harga_dasar': hargaDasar,
      'harga_jual': hargaJual,
    }).select().single();
    return res;
  }

  /// Update entri berdasarkan id
  static Future<void> update({
    required int id,
    required String namaSuplier,
    required String jenisSnack,
    required double hargaDasar,
    required double hargaJual,
  }) async {
    await supabase.from(_table).update({
      'nama_suplier': namaSuplier,
      'jenis_snack': jenisSnack,
      'harga_dasar': hargaDasar,
      'harga_jual': hargaJual,
    }).eq('id', id);
  }

  /// Hapus berdasarkan id
  static Future<void> delete(int id) async {
    await supabase.from(_table).delete().eq('id', id);
  }
}


