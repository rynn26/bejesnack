import 'package:flutter/material.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── brand colours ───────────────────────────────────────────────
  static const Color _darkGreen = Color(0xFF2D6A4F);
  static const Color _pink      = Color(0xFFCB7A8A);
  static const Color _pinkLight = Color(0xFFE8A8B6);
  static const Color _bgColor   = Color(0xFFFAF9F7);
  static const Color _textGrey  = Color(0xFF9E9E9E);

  // ── controllers ─────────────────────────────────────────────────
  late final AnimationController _logoCtrl;
  late final AnimationController _magelangCtrl;
  late final AnimationController _taglineCtrl;
  late final AnimationController _dividerCtrl;
  late final AnimationController _dotCtrl;
  late final AnimationController _exitCtrl;

  // ── animations ──────────────────────────────────────────────────
  late final Animation<double> _logoFade;
  late final Animation<Offset>  _logoSlide;
  late final Animation<double> _magelangFade;
  late final Animation<Offset>  _magelangSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _dividerWidth;
  late final Animation<double> _dotFade;
  late final Animation<double> _exitFade;

  @override
  void initState() {
    super.initState();

    // 1. "BeJe Snack" fades + slides in
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoFade = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut);
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut));

    // 2. "Magelang" fades + slides in
    _magelangCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _magelangFade = CurvedAnimation(parent: _magelangCtrl, curve: Curves.easeOut);
    _magelangSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _magelangCtrl, curve: Curves.easeOut));

    // 3. Divider line expands
    _dividerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _dividerWidth = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _dividerCtrl, curve: Curves.easeOut),
    );

    // 4. Dot pulse
    _dotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _dotFade = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _dotCtrl, curve: Curves.easeInOut),
    );

    // 5. Tagline fades in
    _taglineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _taglineFade = CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeOut);

    // 6. Exit fade
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _exitFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn),
    );

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 400));
    await _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 100));
    await _magelangCtrl.forward();
    await _dividerCtrl.forward();
    await _taglineCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 1600));
    await _exitCtrl.forward();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _magelangCtrl.dispose();
    _taglineCtrl.dispose();
    _dividerCtrl.dispose();
    _dotCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: FadeTransition(
        opacity: _exitFade,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── subtle top-left green accent ─────────────────────
            Positioned(
              top: -120,
              left: -120,
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _darkGreen.withOpacity(0.06),
                      _darkGreen.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            // ── subtle bottom-right pink accent ───────────────────
            Positioned(
              bottom: -100,
              right: -100,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _pink.withOpacity(0.08),
                      _pink.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),

            // ── centre content ───────────────────────────────────
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── "BeJe Snack" ───────────────────────────────
                  SlideTransition(
                    position: _logoSlide,
                    child: FadeTransition(
                      opacity: _logoFade,
                      child: const Text(
                        'BeJe Snack',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 38,
                          fontWeight: FontWeight.bold,
                          color: _darkGreen,
                          letterSpacing: 1.0,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // ── "Magelang" italic pink ─────────────────────
                  SlideTransition(
                    position: _magelangSlide,
                    child: FadeTransition(
                      opacity: _magelangFade,
                      child: const Text(
                        'Magelang',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 22,
                          fontStyle: FontStyle.italic,
                          color: _pink,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── expanding divider ──────────────────────────
                  AnimatedBuilder(
                    animation: _dividerWidth,
                    builder: (_, __) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 140 * _dividerWidth.value,
                            height: 1,
                            child: Container(color: _pinkLight.withOpacity(0.6)),
                          ),
                          const SizedBox(width: 8),
                          FadeTransition(
                            opacity: _dotFade,
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: _pink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 140 * _dividerWidth.value,
                            height: 1,
                            child: Container(color: _pinkLight.withOpacity(0.6)),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // ── tagline ────────────────────────────────────
                  FadeTransition(
                    opacity: _taglineFade,
                    child: const Text(
                      'Aneka Snack & Jajan Pasar',
                      style: TextStyle(
                        fontSize: 13,
                        color: _textGrey,
                        letterSpacing: 1.8,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── bottom version label ─────────────────────────────
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _taglineFade,
                child: const Text(
                  'v1.0.0',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textGrey,
                    fontSize: 11,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
