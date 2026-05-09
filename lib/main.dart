import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/supabase_service.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/data_supplier_screen.dart';
import 'screens/laporan_screen.dart';
import 'screens/catatan_pesanan_screen.dart';
import 'screens/format_nota_screen.dart';
import 'screens/data_suplier_harga_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const JualanApp());
}

class JualanApp extends StatelessWidget {
  const JualanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aplikasi Jualan',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.light,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/home': (context) => const HomeScreen(),
        '/menu': (context) => const MenuScreen(),
        '/data-supplier': (context) => const DataSupplierScreen(),
        '/laporan': (context) => const LaporanScreen(),
        '/catatan-pesanan': (context) => const CatatanPesananScreen(),
        '/format-nota': (context) => const FormatNotaScreen(),
        '/data-suplier-harga': (context) => const DataSuplierHargaScreen(),
      },
    );
  }
}
