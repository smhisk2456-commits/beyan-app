import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../../../main.dart';
import '../../onboarding/screens/onboarding_setup_screen.dart';

/// Lüks İslami Animasyonlu Açılış (Splash) Ekranı.
/// Yenilenen HD Beyân logosu, altın parıltı aurası ve Besmele-i Şerif içerir.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _pulseController;
  late final AnimationController _textController;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _haloPulse;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;

  Timer? _navigationTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    debugPrint('>>> SPLASH SCREEN INIT STARTED');

    // 1. Giriş Animasyonu (Logo büyüme ve beliriş)
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _logoScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutBack,
      ),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeIn),
      ),
    );

    // 2. Altın Işık Aurası Nefes Animasyonu (Sürekli yumuşak nabız)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _haloPulse = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOutSine,
      ),
    );

    // 3. Yazı ve Besmele Belirme Animasyonu
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: Curves.easeOut,
      ),
    );

    _textSlide = Tween<Offset>(
      begin: const Offset(0.0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: Curves.easeOutCubic,
      ),
    );

    // Animasyon zincirini başlat
    _startAnimationSequence();
  }

  void _startAnimationSequence() async {
    _entranceController.forward();
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) {
      _textController.forward();
    }

    // 3.2 saniye sonra ana menüye zarif geçiş yap (veya ekrana dokunulduğunda)
    _navigationTimer = Timer(const Duration(milliseconds: 3200), () {
      _navigateToHome();
    });

    // Widget'a tıklanarak açılmışsa uzun süre bekletmeden hemen ana menüye geç
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      if (uri != null && mounted && !_navigated) {
        _navigationTimer?.cancel();
        _navigationTimer = Timer(const Duration(milliseconds: 300), () {
          _navigateToHome();
        });
      }
    });
  }

  Future<void> _navigateToHome() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    final showOnboarding = await OnboardingSetupScreen.shouldShow();
    if (!mounted) return;
    final Widget destination =
        showOnboarding ? const OnboardingSetupScreen() : const MainNavigation();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 700),
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _entranceController.dispose();
    _pulseController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('>>> SPLASH SCREEN BUILD CALLED');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF01201D) : const Color(0xFFF6F4EE);

    return Scaffold(
      backgroundColor: bgColor,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          _navigateToHome();
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      Color(0xFF001512),
                      Color(0xFF01201D),
                      Color(0xFF012E2B),
                      Color(0xFF023E36),
                      Color(0xFF001714),
                    ]
                  : const [
                      Color(0xFFFFFEFB),
                      Color(0xFFF8F5EE),
                      Color(0xFFF3EFE4),
                      Color(0xFFF7F4EC),
                      Color(0xFFFFFFFF),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ── Arka Plan Yumuşak 24K Altın Işık Aurası (Breathing Halo) ──
              AnimatedBuilder(
                animation: _haloPulse,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _haloPulse.value,
                    child: Container(
                      width: 320,
                      height: 320,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: isDark
                              ? [
                                  const Color(0xFFFFDF7A).withValues(alpha: 0.28),
                                  const Color(0xFF033E35).withValues(alpha: 0.15),
                                  Colors.transparent,
                                ]
                              : [
                                  const Color(0xFFD4AF37).withValues(alpha: 0.20),
                                  const Color(0xFF0A463B).withValues(alpha: 0.05),
                                  Colors.transparent,
                                ],
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // ── İçerik: Logo + Beyân + Besmele ──
              SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 3),

                    // 1. Logo ve Parıltılı Çerçeve
                    AnimatedBuilder(
                      animation: _entranceController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _logoScale.value,
                          child: Opacity(
                            opacity: _logoFade.value,
                            child: child,
                          ),
                        );
                      },
                      child: Container(
                        width: 154,
                        height: 154,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(38),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFFFFDF7A).withValues(alpha: 0.65)
                                : const Color(0xFFD4AF37).withValues(alpha: 0.7),
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD4AF37).withValues(alpha: isDark ? 0.38 : 0.25),
                              blurRadius: isDark ? 40 : 30,
                              spreadRadius: isDark ? 4 : 2,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.55)
                                  : const Color(0xFF0A463B).withValues(alpha: 0.14),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(36),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            width: 154,
                            height: 154,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 2. Uygulama Adı & Besmele-i Şerif
                    AnimatedBuilder(
                      animation: _textController,
                      builder: (context, child) {
                        return SlideTransition(
                          position: _textSlide,
                          child: FadeTransition(
                            opacity: _textFade,
                            child: child,
                          ),
                        );
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Beyân Başlığı
                          ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              colors: isDark
                                  ? const [
                                      Color(0xFFFFF4D0),
                                      Color(0xFFFFDF7A),
                                      Color(0xFFD4AF37),
                                      Color(0xFFA57D1B),
                                    ]
                                  : const [
                                      Color(0xFF0A463B),
                                      Color(0xFF0F5E4F),
                                      Color(0xFF8A6B1A),
                                    ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ).createShader(bounds),
                            child: const Text(
                              'Beyân',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 3.2,
                                color: Colors.white,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // İnce Altın Ayraç
                          Container(
                            width: 64,
                            height: 2,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Color(0xFFD4AF37),
                                  Colors.transparent,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Sade ve Zarif Alt Başlık
                          Text(
                            'Vakitler • Kur\'an • Tesbihat',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 2.0,
                              color: isDark ? const Color(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(flex: 3),

                    // Alt Zarafet Göstergesi
                    FadeTransition(
                      opacity: _textFade,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(3, (index) {
                              final barColor = isDark ? const Color(0xFFD4AF37) : const Color(0xFF9E7B20);
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: index == 1 ? 18 : 6,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: index == 1
                                      ? barColor
                                      : barColor.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
