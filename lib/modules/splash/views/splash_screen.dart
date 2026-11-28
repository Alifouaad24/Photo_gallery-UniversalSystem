import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:photo_gallery/modules/splash/controllers/splash_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ألوان الهوية
  static const _top = Color(0xFF2A1B5C);
  static const _bottom = Color(0xFF120B2E);
  static const _accent = Color(0xFF9B7BFF);

  late final AnimationController _intro;
  late final AnimationController _loop;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();

    // ابدأ التحقق من الجلسة من شاشة البداية فقط
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<SplashController>().initializeSettings();
    });

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    // حركة مستمرة للتوهّج وشريط التحميل
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _logoScale = Tween(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _textFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.35, 0.85, curve: Curves.easeOut),
    );
    _textSlide = Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SplashController>(
      builder: (controller) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: _bottom,
        ),
        child: Scaffold(
          backgroundColor: _bottom,
          body: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_top, _bottom],
              ),
            ),
            child: Stack(
              children: [
                // توهّج ناعم خلف الشعار
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _loop,
                    builder: (_, __) {
                      final pulse =
                          0.85 + 0.15 * math.sin(_loop.value * 2 * math.pi);
                      return Align(
                        alignment: const Alignment(0, -0.12),
                        child: Container(
                          width: 320 * pulse,
                          height: 320 * pulse,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                _accent.withOpacity(0.28),
                                _accent.withOpacity(0.0),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                SafeArea(
  child: Stack(
    children: [
      // الشعار والاسم في منتصف الشاشة تمامًا
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _logoFade,
              child: ScaleTransition(
                scale: _logoScale,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFB79CFF), Color(0xFF6C47E8)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withOpacity(0.45),
                        blurRadius: 40,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 56,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.22),
                                Colors.white.withOpacity(0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.photo_library_rounded,
                        size: 54,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            FadeTransition(
              opacity: _textFade,
              child: SlideTransition(
                position: _textSlide,
                child: Column(
                  children: [
                    const Text(
                      'Imager',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your moments, beautifully organized',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 14,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // شريط التحميل في أسفل الشاشة
      Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: FadeTransition(
            opacity: _textFade,
            child: SizedBox(
              width: 120,
              height: 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (_, __) => CustomPaint(
                    painter: _LoadingBarPainter(
                      progress: _loop.value,
                      color: _accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شريط تحميل غير محدد: قطعة مضيئة تتحرك ذهابًا وإيابًا
class _LoadingBarPainter extends CustomPainter {
  _LoadingBarPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()..color = Colors.white.withOpacity(0.12);
    canvas.drawRect(Offset.zero & size, track);

    final segment = size.width * 0.4;
    // حركة ناعمة ذهابًا وإيابًا
    final t = 0.5 - 0.5 * math.cos(progress * 2 * math.pi);
    final left = (size.width - segment) * t;

    final bar = Paint()
      ..shader = LinearGradient(
        colors: [color.withOpacity(0.0), color, color.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(left, 0, segment, size.height));

    canvas.drawRect(Rect.fromLTWH(left, 0, segment, size.height), bar);
  }

  @override
  bool shouldRepaint(_LoadingBarPainter old) => old.progress != progress;
}