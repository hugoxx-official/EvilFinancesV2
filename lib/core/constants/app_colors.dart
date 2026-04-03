import 'package:flutter/material.dart';

/// EvilFinance V2 Color System — Red Neon Devil Theme
class AppColors {
  AppColors._();

  // ═══════════════════════════════════════════
  // BACKGROUNDS — Pure dark for maximum neon contrast
  // ═══════════════════════════════════════════
  static const Color backgroundPrimary   = Color(0xFF0A0A0A);
  static const Color backgroundSecondary = Color(0xFF111111);
  static const Color surface             = Color(0xFF1A1A1A);
  static const Color surfaceElevated     = Color(0xFF222222);
  static const Color surfaceHover        = Color(0xFF2A2A2A);

  // ═══════════════════════════════════════════
  // NEON ACCENTS — V2 Red Neon Devil
  // ═══════════════════════════════════════════
  static const Color neonCyan   = Color(0xFFFF1744); // V2: Electric Red (primary accent)
  static const Color neonPurple = Color(0xFFCC00FF); // Electric Violet
  static const Color neonPink   = Color(0xFFFF4081); // Hot Pink (expenses)
  static const Color neonGreen  = Color(0xFF00E676); // Neon Green (income)
  static const Color neonOrange = Color(0xFFFF6D00); // Neon Ember
  static const Color neonBlue   = Color(0xFF448AFF); // Electric Blue
  static const Color neonRed    = Color(0xFFFF5252); // Error Red (softer)

  // V2 Additional devil palette
  static const Color neonBlood  = Color(0xFF8B0000); // Deep Blood Red
  static const Color neonEmber  = Color(0xFFDD2C00); // Ember / Dark Red
  static const Color neonGold   = Color(0xFFFFD740); // Neon Gold (premium)

  // ═══════════════════════════════════════════
  // TEXT
  // ═══════════════════════════════════════════
  static const Color textPrimary   = Color(0xFFF5EEF0); // Warm white
  static const Color textSecondary = Color(0xFFB0959A); // Warm gray
  static const Color textMuted     = Color(0xFF6B4E53); // Muted warm
  static const Color textOnNeon    = Color(0xFF0A0A0A); // Dark on bright red

  // ═══════════════════════════════════════════
  // SEMANTIC
  // ═══════════════════════════════════════════
  static const Color income   = neonGreen;
  static const Color expense  = neonPink;
  static const Color transfer = neonBlue;
  static const Color warning  = neonOrange;
  static const Color error    = neonRed;
  static const Color success  = neonGreen;
  static const Color info     = neonCyan;

  // ═══════════════════════════════════════════
  // BORDERS & DIVIDERS
  // ═══════════════════════════════════════════
  static const Color borderSubtle = Color(0x14FF1744); // 8% red
  static const Color borderMedium = Color(0x26FF1744); // 15% red
  static const Color borderNeon   = Color(0x4DFF1744); // 30% red

  // ═══════════════════════════════════════════
  // GLOWS
  // ═══════════════════════════════════════════
  static Color glowCyan   = neonCyan.withOpacity(0.20);
  static Color glowPurple = neonPurple.withOpacity(0.15);
  static Color glowPink   = neonPink.withOpacity(0.15);
  static Color glowGreen  = neonGreen.withOpacity(0.15);
  static Color glowOrange = neonOrange.withOpacity(0.15);
  static Color glowBlue   = neonBlue.withOpacity(0.15);

  // ═══════════════════════════════════════════
  // GRADIENTS
  // ═══════════════════════════════════════════
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [neonCyan, neonEmber],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient devilGradient = LinearGradient(
    colors: [Color(0xFFFF1744), Color(0xFF8B0000)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient incomeGradient = LinearGradient(
    colors: [neonGreen, Color(0xFF00C853)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient expenseGradient = LinearGradient(
    colors: [neonPink, Color(0xFFFF6090)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [surface, surfaceElevated],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [backgroundPrimary, Color(0xFF0F0808)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ═══════════════════════════════════════════
  // CATEGORY COLORS (user selection palette)
  // ═══════════════════════════════════════════
  static const List<Color> categoryColors = [
    neonCyan,
    neonPurple,
    neonPink,
    neonGreen,
    neonOrange,
    neonBlue,
    neonRed,
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFFF97316),
    Color(0xFF14B8A6),
    Color(0xFFE879F9),
    Color(0xFF6366F1),
    Color(0xFF22D3EE),
    Color(0xFFFBBF24),
    Color(0xFF4ADE80),
  ];
}
