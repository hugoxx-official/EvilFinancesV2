import 'package:flutter/material.dart';

/// Custom ThemeExtension that carries all NeonFinance-specific colors.
/// Access via: Theme.of(context).extension<NeonThemeColors>()!
@immutable
class NeonThemeColors extends ThemeExtension<NeonThemeColors> {
  final String id;
  final String displayName;
  final Color accent;
  final Color accentSecondary;
  final Color bgPrimary;
  final Color bgSecondary;
  final Color surfaceColor;
  final Color surfaceElevatedColor;
  final Color borderSubtle;
  final Color borderMedium;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color incomeColor;
  final Color expenseColor;
  final Color transferColor;
  final LinearGradient primaryGradient;
  final bool isDark;
  /// Whether this is the premium locked theme (requires password 0000 to unlock)
  final bool isPremium;

  const NeonThemeColors({
    required this.id,
    required this.displayName,
    required this.accent,
    required this.accentSecondary,
    required this.bgPrimary,
    required this.bgSecondary,
    required this.surfaceColor,
    required this.surfaceElevatedColor,
    required this.borderSubtle,
    required this.borderMedium,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.incomeColor,
    required this.expenseColor,
    required this.transferColor,
    required this.primaryGradient,
    required this.isDark,
    this.isPremium = false,
  });

  Color get glowAccent => accent.withOpacity(0.20);
  Color get glowSecondary => accentSecondary.withOpacity(0.15);
  Color get textOnAccent => isDark ? const Color(0xFF0A0A0A) : Colors.white;

  @override
  NeonThemeColors copyWith({
    String? id,
    String? displayName,
    Color? accent,
    Color? accentSecondary,
    Color? bgPrimary,
    Color? bgSecondary,
    Color? surfaceColor,
    Color? surfaceElevatedColor,
    Color? borderSubtle,
    Color? borderMedium,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? incomeColor,
    Color? expenseColor,
    Color? transferColor,
    LinearGradient? primaryGradient,
    bool? isDark,
    bool? isPremium,
  }) =>
      NeonThemeColors(
        id: id ?? this.id,
        displayName: displayName ?? this.displayName,
        accent: accent ?? this.accent,
        accentSecondary: accentSecondary ?? this.accentSecondary,
        bgPrimary: bgPrimary ?? this.bgPrimary,
        bgSecondary: bgSecondary ?? this.bgSecondary,
        surfaceColor: surfaceColor ?? this.surfaceColor,
        surfaceElevatedColor: surfaceElevatedColor ?? this.surfaceElevatedColor,
        borderSubtle: borderSubtle ?? this.borderSubtle,
        borderMedium: borderMedium ?? this.borderMedium,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        incomeColor: incomeColor ?? this.incomeColor,
        expenseColor: expenseColor ?? this.expenseColor,
        transferColor: transferColor ?? this.transferColor,
        primaryGradient: primaryGradient ?? this.primaryGradient,
        isDark: isDark ?? this.isDark,
        isPremium: isPremium ?? this.isPremium,
      );

  @override
  NeonThemeColors lerp(NeonThemeColors? other, double t) {
    if (other is! NeonThemeColors) return this;
    return NeonThemeColors(
      id: other.id,
      displayName: other.displayName,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      bgPrimary: Color.lerp(bgPrimary, other.bgPrimary, t)!,
      bgSecondary: Color.lerp(bgSecondary, other.bgSecondary, t)!,
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      surfaceElevatedColor:
          Color.lerp(surfaceElevatedColor, other.surfaceElevatedColor, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderMedium: Color.lerp(borderMedium, other.borderMedium, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      incomeColor: Color.lerp(incomeColor, other.incomeColor, t)!,
      expenseColor: Color.lerp(expenseColor, other.expenseColor, t)!,
      transferColor: Color.lerp(transferColor, other.transferColor, t)!,
      primaryGradient: t < 0.5 ? primaryGradient : other.primaryGradient,
      isDark: t < 0.5 ? isDark : other.isDark,
      isPremium: t < 0.5 ? isPremium : other.isPremium,
    );
  }
}
