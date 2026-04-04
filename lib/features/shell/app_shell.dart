import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/widgets/neon_bottom_nav.dart';
import '../../core/widgets/neon_drawer.dart';

/// Main app shell with bottom navigation, drawer, and premium background animation.
class AppShell extends ConsumerWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final neon = Theme.of(context).extension<NeonThemeColors>();
    final isPremium = neon?.isPremium ?? false;

    return Scaffold(
      body: isPremium
          ? Stack(
              children: [
                // Premium animated particle background
                const Positioned.fill(child: _PremiumBackground()),
                child,
              ],
            )
          : child,
      drawer: NeonDrawer(
        currentRoute: location,
        onNavigate: (route) {
          context.go(route);
        },
      ),
      bottomNavigationBar: NeonBottomNav(
        currentIndex: _getNavIndex(location),
        onTap: (index) => _onNavTap(context, index),
      ),
      floatingActionButton: _buildFAB(context, neon),
    );
  }

  int _getNavIndex(String location) {
    if (location == '/' || location == '/dashboard') return 0;
    if (location == '/transactions') return 1;
    if (location == '/reports') return 2;
    if (location == '/savings') return 3;
    return 4;
  }

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/transactions');
        break;
      case 2:
        context.go('/reports');
        break;
      case 3:
        context.go('/savings');
        break;
      case 4:
        Scaffold.of(context).openDrawer();
        break;
    }
  }

  Widget? _buildFAB(BuildContext context, NeonThemeColors? neon) {
    final location = GoRouterState.of(context).uri.toString();
    if (location != '/' && location != '/dashboard' && location != '/transactions') {
      return null;
    }

    final gradient = neon?.primaryGradient ??
        const LinearGradient(
          colors: [Color(0xFFFF1744), Color(0xFFDD2C00)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    final glowColor = neon?.accent ?? const Color(0xFFFF1744);

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: gradient,
        boxShadow: [
          BoxShadow(
            color: glowColor.withOpacity(0.45),
            blurRadius: 18,
            spreadRadius: 2,
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () => context.push('/transactions/add'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: const Icon(Icons.add_rounded, size: 28, color: Colors.white),
      ),
    );
  }
}

/// Animated particle background for the premium Obsidian Ultra theme.
class _PremiumBackground extends StatefulWidget {
  const _PremiumBackground();

  @override
  State<_PremiumBackground> createState() => _PremiumBackgroundState();
}

class _PremiumBackgroundState extends State<_PremiumBackground>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<_Particle> _particles = [];
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    // Generate particles
    for (int i = 0; i < 28; i++) {
      _particles.add(_Particle(
        x: _rng.nextDouble(),
        y: _rng.nextDouble(),
        size: 1.0 + _rng.nextDouble() * 2.5,
        speed: 0.00015 + _rng.nextDouble() * 0.0003,
        opacity: 0.15 + _rng.nextDouble() * 0.45,
      ));
    }

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return CustomPaint(
          painter: _ParticlePainter(_particles, _ctrl.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class _Particle {
  double x, y;
  final double size;
  final double speed;
  final double opacity;

  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;

  _ParticlePainter(this.particles, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final yNorm = (p.y + t * p.speed * 100) % 1.0;
      final pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2 * 3 + p.x * 10);
      final alpha = (p.opacity * pulse).clamp(0.05, 0.65);

      final paint = Paint()
        ..color = const Color(0xFFBB86FC).withOpacity(alpha)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        Offset(p.x * size.width, yNorm * size.height),
        p.size * (0.8 + 0.4 * pulse),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.t != t;
}
