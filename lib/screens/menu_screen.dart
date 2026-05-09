import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with TickerProviderStateMixin {
  String _namaToko = '';
  late List<AnimationController> _cardControllers;
  late List<Animation<Offset>> _cardSlides;

  final List<_MenuItem> _menuItems = [
    _MenuItem(
      icon: Icons.people_alt_rounded,
      label: 'Data Supplier',
      subtitle: 'Kelola data pemasok barang',
      color: const Color(0xFF6C63FF),
      route: '/data-supplier',
    ),
    _MenuItem(
      icon: Icons.bar_chart_rounded,
      label: 'Laporan',
      subtitle: 'Laporan harian & bulanan',
      color: const Color(0xFF10B981),
      route: '/laporan',
    ),
    _MenuItem(
      icon: Icons.receipt_long_rounded,
      label: 'Catatan Pesanan',
      subtitle: 'Catat & kelola pesanan',
      color: const Color(0xFFF59E0B),
      route: '/catatan-pesanan',
    ),
    _MenuItem(
      icon: Icons.receipt_rounded,
      label: 'Format Nota',
      subtitle: 'Buat & cetak nota suplier',
      color: const Color(0xFF059669),
      route: '/format-nota',
    ),
    _MenuItem(
      icon: Icons.table_chart_rounded,
      label: 'Data Suplier',
      subtitle: 'Daftar harga snack per suplier',
      color: const Color(0xFF0EA5E9),
      route: '/data-suplier-harga',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _cardControllers = List.generate(
      5,
      (i) => AnimationController(vsync: this, duration: const Duration(milliseconds: 600)),
    );
    _cardSlides = _cardControllers
        .map((c) => Tween<Offset>(begin: const Offset(0.4, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: c, curve: Curves.easeOut)))
        .toList();

    _loadNamaToko();
    for (int i = 0; i < _cardControllers.length; i++) {
      Future.delayed(Duration(milliseconds: 150 * i), () {
        if (mounted) _cardControllers[i].forward();
      });
    }
  }

  Future<void> _loadNamaToko() async {
    final args = ModalRoute.of(context)?.settings.arguments as String?;
    if (args != null && args.isNotEmpty) {
      setState(() => _namaToko = args);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    setState(() => _namaToko = prefs.getString('nama_toko') ?? 'Toko Saya');
  }

  @override
  void dispose() {
    for (final c in _cardControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.storefront_rounded,
                                  color: Colors.white, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _namaToko.isEmpty ? 'Toko Saya' : _namaToko,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'Pilih menu di bawah',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.75), fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  Navigator.pushReplacementNamed(context, '/home'),
                              icon: const Icon(Icons.edit_rounded, color: Colors.white),
                              tooltip: 'Ganti Nama Toko',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = _menuItems[index];
                  return SlideTransition(
                    position: _cardSlides[index],
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _MenuCard(item: item),
                    ),
                  );
                },
                childCount: _menuItems.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final String route;
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.route,
  });
}

class _MenuCard extends StatefulWidget {
  final _MenuItem item;
  const _MenuCard({required this.item});

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.identity()..scale(_hovered ? 1.02 : 1.0),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: _hovered ? 8 : 2,
          shadowColor: widget.item.color.withOpacity(0.3),
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, widget.item.route),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: widget.item.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(widget.item.icon, color: widget.item.color, size: 32),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.item.subtitle,
                          style: TextStyle(color: Colors.grey[500], fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: widget.item.color, size: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
