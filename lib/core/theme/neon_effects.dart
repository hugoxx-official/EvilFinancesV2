import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Neon visual effects: glows, shadows, borders
class NeonEffects {
  NeonEffects._();

  // ═══════════════════════════════════════════
  // BOX SHADOWS (Glow Effects)
  // ═══════════════════════════════════════════
  static List<BoxShadow> glowShadow(Color color, {double intensity = 0.15}) {
    return [
      BoxShadow(
        color: color.withOpacity(intensity),
        blurRadius: 12,
        spreadRadius: 0,
      ),
    ];
  }

  static List<BoxShadow> glowShadowLg(Color color, {double intensity = 0.2}) {
    return [
      BoxShadow(
        color: color.withOpacity(intensity),
        blurRadius: 20,
        spreadRadius: 2,
      ),
      BoxShadow(
        color: color.withOpacity(intensity * 0.5),
        blurRadius: 40,
        spreadRadius: 4,
      ),
    ];
  }

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.3),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> neonCardShadow(Color accentColor) {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.3),
        blurRadius: 8,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: accentColor.withOpacity(0.08),
        blurRadius: 16,
        spreadRadius: 0,
      ),
    ];
  }

  // ═══════════════════════════════════════════
  // BORDERS
  // ═══════════════════════════════════════════
  static Border neonBorder(Color color, {double width = 1.0}) {
    return Border.all(
      color: color.withOpacity(0.3),
      width: width,
    );
  }

  static Border subtleBorder() {
    return Border.all(
      color: AppColors.borderSubtle,
      width: 1,
    );
  }

  // ═══════════════════════════════════════════
  // DECORATIONS
  // ═══════════════════════════════════════════
  static BoxDecoration neonCardDecoration({
    Color? glowColor,
    double borderRadius = 16,
    Color? backgroundColor,
  }) {
    final color = glowColor ?? AppColors.neonCyan;
    final bg = backgroundColor ?? AppColors.surface;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: color.withOpacity(0.1),
        width: 1,
      ),
      boxShadow: neonCardShadow(color),
    );
  }

  static BoxDecoration glassmorphismDecoration({
    double borderRadius = 16,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: AppColors.surface.withOpacity(0.8),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: borderColor ?? AppColors.borderSubtle,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.2),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration gradientCardDecoration({
    required LinearGradient gradient,
    double borderRadius = 16,
  }) {
    return BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: cardShadow,
    );
  }

  // ═══════════════════════════════════════════
  // ANIMATED GLOW (for widgets that pulse)
  // ═══════════════════════════════════════════
  static BoxDecoration pulseGlowDecoration(
    Color color,
    double animationValue, {
    double borderRadius = 16,
  }) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: color.withOpacity(0.1 + (animationValue * 0.15)),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: color.withOpacity(0.05 + (animationValue * 0.1)),
          blurRadius: 12 + (animationValue * 8),
          spreadRadius: animationValue * 2,
        ),
      ],
    );
  }
}
