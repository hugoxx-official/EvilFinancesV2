import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Logo de EvilFinance con cuernos.
/// Se adapta al tamaño que se le pase.
class EvilLogo extends StatelessWidget {
  final double size;
  final Color? color;
  final bool showText;

  const EvilLogo({
    super.key,
    this.size = 56,
    this.color,
    this.showText = false,
  });

  @override
  Widget build(BuildContext context) {
    final logoColor = color ?? AppColors.neonCyan;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _EvilLogoPainter(color: logoColor),
        ),
        if (showText) ...[
          const SizedBox(height: 8),
          Text(
            'EvilFinance',
            style: TextStyle(
              color: logoColor,
              fontSize: size * 0.3,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
        ],
      ],
    );
  }
}

class _EvilLogoPainter extends CustomPainter {
  final Color color;
  _EvilLogoPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glowPaint = Paint()
      ..color = color.withOpacity(0.35)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.04
      ..strokeCap = StrokeCap.round;

    // ── Cuerno izquierdo ──────────────────────────────────────────
    final leftHorn = Path()
      ..moveTo(w * 0.28, h * 0.38) // base del cuerno
      ..quadraticBezierTo(
        w * 0.08, h * 0.00, // punta (izquierda-arriba)
        w * 0.22, h * 0.22, // salida suave
      )
      ..quadraticBezierTo(
        w * 0.28, h * 0.28,
        w * 0.35, h * 0.38,
      )
      ..close();

    // ── Cuerno derecho ─────────────────────────────────────────────
    final rightHorn = Path()
      ..moveTo(w * 0.72, h * 0.38)
      ..quadraticBezierTo(
        w * 0.92, h * 0.00,
        w * 0.78, h * 0.22,
      )
      ..quadraticBezierTo(
        w * 0.72, h * 0.28,
        w * 0.65, h * 0.38,
      )
      ..close();

    // ── Círculo principal (cabeza) ─────────────────────────────────
    final center = Offset(w * 0.5, h * 0.60);
    final radius = w * 0.30;

    // Letra "E" estilizada dentro del círculo
    final ePath = _buildLetterE(w, h, center, radius * 0.62);

    // Dibujar sombra/glow primero
    canvas.drawPath(leftHorn, glowPaint);
    canvas.drawPath(rightHorn, glowPaint);
    canvas.drawCircle(center, radius + 6, glowPaint);

    // Cuernos rellenos
    canvas.drawPath(leftHorn, fillPaint);
    canvas.drawPath(rightHorn, fillPaint);

    // Círculo relleno
    canvas.drawCircle(center, radius, fillPaint);

    // Letra E encima (en color oscuro para contraste)
    final ePaint = Paint()
      ..color = AppColors.backgroundPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;

    canvas.drawPath(ePath, ePaint);

    // Borde de los cuernos
    canvas.drawPath(leftHorn, strokePaint..color = color.withOpacity(0.8));
    canvas.drawPath(rightHorn, strokePaint..color = color.withOpacity(0.8));

    // Ojos (dos pequeños puntos brillantes)
    final eyePaint = Paint()
      ..color = AppColors.backgroundPrimary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(center.dx - radius * 0.3, center.dy - radius * 0.05), w * 0.04, eyePaint);
    canvas.drawCircle(Offset(center.dx + radius * 0.3, center.dy - radius * 0.05), w * 0.04, eyePaint);

    // Sonrisa maléfica (arco invertido)
    final smilePaint = Paint()
      ..color = AppColors.backgroundPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.04
      ..strokeCap = StrokeCap.round;
    final smileRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + radius * 0.15),
      width: radius * 1.0,
      height: radius * 0.5,
    );
    canvas.drawArc(smileRect, 0, math.pi, false, smilePaint);
  }

  Path _buildLetterE(double w, double h, Offset center, double r) {
    final left = center.dx - r;
    final top = center.dy - r;
    final path = Path()
      // Palo vertical
      ..moveTo(left, top)
      ..lineTo(left, top + r * 2)
      // Barra inferior
      ..moveTo(left, top + r * 2)
      ..lineTo(left + r * 1.4, top + r * 2)
      // Barra central
      ..moveTo(left, center.dy)
      ..lineTo(left + r * 1.1, center.dy)
      // Barra superior
      ..moveTo(left, top)
      ..lineTo(left + r * 1.4, top);
    return path;
  }

  @override
  bool shouldRepaint(_EvilLogoPainter old) => old.color != color;
}
