import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/brand_logo.dart';

/// EvilFinance V2 — Premium Animated Splash Screen
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key});

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _logoCtrl;
  late final AnimationController _textCtrl;
  late final AnimationController _exitCtrl;

  late final Animation<double> _pulseAnim;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _textOpacity;
  late final Animation<double> _exitOpacity;

  bool _visible = true;

  @override
  void initState() {
    super.initState();

    // Pulse ring — continuous
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _pulseAnim = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut);

    // Logo entrance
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.4)),
    );

    // Text entrance — delayed
    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut),
    );

    // Exit fade
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn),
    );

    _startSequence();
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    _logoCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _textCtrl.forward();

    // Keep splash visible for minimum time
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    await _exitCtrl.forward();
    if (mounted) {
      setState(() => _visible = false);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _exitOpacity,
      builder: (_, __) => Opacity(
        opacity: _exitOpacity.value,
        child: Material(
          color: AppColors.backgroundPrimary,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background radial gradient
              Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.8,
                    colors: [
                      Color(0x1AFF1744),
                      AppColors.backgroundPrimary,
                    ],
                  ),
                ),
              ),

              // Animated pulse rings
              ...List.generate(3, (i) => _PulseRing(
                animation: _pulseAnim,
                delay: i * 0.33,
                maxRadius: 80.0 + (i * 30.0),
              )),

              // Main content
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo with entrance animation
                  AnimatedBuilder(
                    animation: _logoCtrl,
                    builder: (_, __) => Opacity(
                      opacity: _logoOpacity.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.neonCyan.withOpacity(0.4),
                                blurRadius: 40,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                          child: const BrandLogo(size: 80),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // App name
                  AnimatedBuilder(
                    animation: _textCtrl,
                    builder: (_, __) => Opacity(
                      opacity: _textOpacity.value,
                      child: Column(
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) =>
                                AppColors.primaryGradient.createShader(bounds),
                            child: const Text(
                              'EvilFinance',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Control financiero sin límites',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Loading bar
                          SizedBox(
                            width: 120,
                            child: _AnimatedLoadingBar(animation: _pulseAnim),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Version bottom
              Positioned(
                bottom: 40,
                child: AnimatedBuilder(
                  animation: _textCtrl,
                  builder: (_, __) => Opacity(
                    opacity: _textOpacity.value * 0.5,
                    child: Text(
                      'V2.0',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PulseRing extends StatelessWidget {
  final Animation<double> animation;
  final double delay;
  final double maxRadius;

  const _PulseRing({
    required this.animation,
    required this.delay,
    required this.maxRadius,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, __) {
        final t = ((animation.value + delay) % 1.0);
        final radius = maxRadius * t;
        final opacity = (1.0 - t) * 0.3;

        return Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.neonCyan.withOpacity(opacity),
              width: 1.5,
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedLoadingBar extends StatelessWidget {
  final Animation<double> animation;
  const _AnimatedLoadingBar({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, __) {
        final t = (math.sin(animation.value * math.pi * 2) + 1) / 2;
        return Container(
          height: 2,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(1),
            color: AppColors.backgroundSecondary,
          ),
          child: FractionallySizedBox(
            widthFactor: 0.3 + (t * 0.5),
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1),
                gradient: const LinearGradient(
                  colors: [AppColors.neonCyan, AppColors.neonEmber],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.neonCyan.withOpacity(0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
