import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_sizes.dart';
import 'app_theme_extension.dart';

/// All available app themes.
enum AppThemeId {
  redNeonDevil,
  blueCyber,
  emeraldPro,
  purpleNight,
  orangeSunset,
  minimalBW,
  iceWhite,
  tacticalDark,
  goldPremium,
  obsidianUltra, // 🔒 PREMIUM — requires password 0000
}

extension AppThemeIdExt on AppThemeId {
  String get key {
    switch (this) {
      case AppThemeId.redNeonDevil: return 'red_neon_devil';
      case AppThemeId.blueCyber: return 'blue_cyber';
      case AppThemeId.emeraldPro: return 'emerald_pro';
      case AppThemeId.purpleNight: return 'purple_night';
      case AppThemeId.orangeSunset: return 'orange_sunset';
      case AppThemeId.minimalBW: return 'minimal_bw';
      case AppThemeId.iceWhite: return 'ice_white';
      case AppThemeId.tacticalDark: return 'tactical_dark';
      case AppThemeId.goldPremium: return 'gold_premium';
      case AppThemeId.obsidianUltra: return 'obsidian_ultra';
    }
  }

  bool get isPremium => this == AppThemeId.obsidianUltra;

  static AppThemeId fromKey(String key) {
    for (final id in AppThemeId.values) {
      if (id.key == key) return id;
    }
    return AppThemeId.redNeonDevil;
  }
}

/// Central theme registry — all 9 themes with full ThemeData.
class AppThemes {
  AppThemes._();

  // ─────────────────────── Color palettes ────────────────────────

  static const NeonThemeColors redNeonDevil = NeonThemeColors(
    id: 'red_neon_devil',
    displayName: 'Red Neon Devil',
    accent: Color(0xFFFF1744),
    accentSecondary: Color(0xFFCC00FF),
    bgPrimary: Color(0xFF0A0A0A),
    bgSecondary: Color(0xFF111111),
    surfaceColor: Color(0xFF1A1A1A),
    surfaceElevatedColor: Color(0xFF222222),
    borderSubtle: Color(0x14FF1744),
    borderMedium: Color(0x26FF1744),
    textPrimary: Color(0xFFF5EEF0),
    textSecondary: Color(0xFFB0959A),
    textMuted: Color(0xFF6B4E53),
    incomeColor: Color(0xFF00E676),
    expenseColor: Color(0xFFFF4081),
    transferColor: Color(0xFF448AFF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFFF1744), Color(0xFFDD2C00)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors blueCyber = NeonThemeColors(
    id: 'blue_cyber',
    displayName: 'Blue Cyber',
    accent: Color(0xFF00B4FF),
    accentSecondary: Color(0xFF0044FF),
    bgPrimary: Color(0xFF05080F),
    bgSecondary: Color(0xFF0A0F1A),
    surfaceColor: Color(0xFF131D2E),
    surfaceElevatedColor: Color(0xFF1A2640),
    borderSubtle: Color(0x1400B4FF),
    borderMedium: Color(0x2600B4FF),
    textPrimary: Color(0xFFE8F4FF),
    textSecondary: Color(0xFF8AAAC4),
    textMuted: Color(0xFF4A6480),
    incomeColor: Color(0xFF00E5FF),
    expenseColor: Color(0xFFFF4081),
    transferColor: Color(0xFF7C4DFF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF00B4FF), Color(0xFF0044FF)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors emeraldPro = NeonThemeColors(
    id: 'emerald_pro',
    displayName: 'Emerald Pro',
    accent: Color(0xFF00E676),
    accentSecondary: Color(0xFF00BFA5),
    bgPrimary: Color(0xFF050F0A),
    bgSecondary: Color(0xFF091409),
    surfaceColor: Color(0xFF0F1F10),
    surfaceElevatedColor: Color(0xFF162815),
    borderSubtle: Color(0x1400E676),
    borderMedium: Color(0x2600E676),
    textPrimary: Color(0xFFEAFFF0),
    textSecondary: Color(0xFF7AB88A),
    textMuted: Color(0xFF3D6B47),
    incomeColor: Color(0xFF69FF47),
    expenseColor: Color(0xFFFF6B6B),
    transferColor: Color(0xFF40C4FF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF00E676), Color(0xFF00BFA5)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors purpleNight = NeonThemeColors(
    id: 'purple_night',
    displayName: 'Purple Night',
    accent: Color(0xFFD500F9),
    accentSecondary: Color(0xFF6200EA),
    bgPrimary: Color(0xFF0D0814),
    bgSecondary: Color(0xFF13101E),
    surfaceColor: Color(0xFF1D1428),
    surfaceElevatedColor: Color(0xFF261B35),
    borderSubtle: Color(0x14D500F9),
    borderMedium: Color(0x26D500F9),
    textPrimary: Color(0xFFF5EEFF),
    textSecondary: Color(0xFFAA90C4),
    textMuted: Color(0xFF634E7A),
    incomeColor: Color(0xFF00E676),
    expenseColor: Color(0xFFFF4081),
    transferColor: Color(0xFF40C4FF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFD500F9), Color(0xFF6200EA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors orangeSunset = NeonThemeColors(
    id: 'orange_sunset',
    displayName: 'Orange Sunset',
    accent: Color(0xFFFF6D00),
    accentSecondary: Color(0xFFFFAB00),
    bgPrimary: Color(0xFF0F0804),
    bgSecondary: Color(0xFF160C06),
    surfaceColor: Color(0xFF211309),
    surfaceElevatedColor: Color(0xFF2C1A0E),
    borderSubtle: Color(0x14FF6D00),
    borderMedium: Color(0x26FF6D00),
    textPrimary: Color(0xFFFFF3E8),
    textSecondary: Color(0xFFCCAA80),
    textMuted: Color(0xFF7A5A3A),
    incomeColor: Color(0xFF69FF47),
    expenseColor: Color(0xFFFF4081),
    transferColor: Color(0xFF40C4FF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFFF6D00), Color(0xFFFFAB00)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors minimalBW = NeonThemeColors(
    id: 'minimal_bw',
    displayName: 'Minimal B&W',
    accent: Color(0xFFFFFFFF),
    accentSecondary: Color(0xFFAAAAAA),
    bgPrimary: Color(0xFF000000),
    bgSecondary: Color(0xFF0D0D0D),
    surfaceColor: Color(0xFF1A1A1A),
    surfaceElevatedColor: Color(0xFF262626),
    borderSubtle: Color(0x1AFFFFFF),
    borderMedium: Color(0x2AFFFFFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFAAAAAA),
    textMuted: Color(0xFF555555),
    incomeColor: Color(0xFFDDFFDD),
    expenseColor: Color(0xFFFFDDDD),
    transferColor: Color(0xFFDDDDFF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFFFFFFF), Color(0xFFAAAAAA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors iceWhite = NeonThemeColors(
    id: 'ice_white',
    displayName: 'Ice White',
    accent: Color(0xFF0077B6),
    accentSecondary: Color(0xFF00B4D8),
    bgPrimary: Color(0xFFF5F7FA),
    bgSecondary: Color(0xFFEBEEF3),
    surfaceColor: Color(0xFFFFFFFF),
    surfaceElevatedColor: Color(0xFFF0F4F8),
    borderSubtle: Color(0x1A0077B6),
    borderMedium: Color(0x2A0077B6),
    textPrimary: Color(0xFF0D1B2A),
    textSecondary: Color(0xFF4A6580),
    textMuted: Color(0xFF8A9BAC),
    incomeColor: Color(0xFF00897B),
    expenseColor: Color(0xFFD32F2F),
    transferColor: Color(0xFF1565C0),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF0077B6), Color(0xFF00B4D8)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: false,
  );

  static const NeonThemeColors tacticalDark = NeonThemeColors(
    id: 'tactical_dark',
    displayName: 'Tactical Dark',
    accent: Color(0xFF98FF53),
    accentSecondary: Color(0xFF4CAF50),
    bgPrimary: Color(0xFF080B06),
    bgSecondary: Color(0xFF0D110A),
    surfaceColor: Color(0xFF141A10),
    surfaceElevatedColor: Color(0xFF1C2417),
    borderSubtle: Color(0x1498FF53),
    borderMedium: Color(0x2698FF53),
    textPrimary: Color(0xFFEEF5E8),
    textSecondary: Color(0xFF93AF7A),
    textMuted: Color(0xFF4A6040),
    incomeColor: Color(0xFF98FF53),
    expenseColor: Color(0xFFFF6B6B),
    transferColor: Color(0xFF40C4FF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF98FF53), Color(0xFF4CAF50)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  static const NeonThemeColors goldPremium = NeonThemeColors(
    id: 'gold_premium',
    displayName: 'Gold Premium',
    accent: Color(0xFFFFD600),
    accentSecondary: Color(0xFFFF8F00),
    bgPrimary: Color(0xFF0A0800),
    bgSecondary: Color(0xFF120F00),
    surfaceColor: Color(0xFF1E1800),
    surfaceElevatedColor: Color(0xFF2A2200),
    borderSubtle: Color(0x14FFD600),
    borderMedium: Color(0x26FFD600),
    textPrimary: Color(0xFFFFFDE8),
    textSecondary: Color(0xFFCCB840),
    textMuted: Color(0xFF7A6800),
    incomeColor: Color(0xFF69FF47),
    expenseColor: Color(0xFFFF4081),
    transferColor: Color(0xFF40C4FF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFFFD600), Color(0xFFFF8F00)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
  );

  /// 🔒 PREMIUM — Obsidian Ultra
  /// Deep obsidian black with violet plasma and diamond shimmer.
  /// Requires unlock code: 0000
  static const NeonThemeColors obsidianUltra = NeonThemeColors(
    id: 'obsidian_ultra',
    displayName: 'Obsidian Ultra ✦',
    accent: Color(0xFFBB86FC),
    accentSecondary: Color(0xFF7C4DFF),
    bgPrimary: Color(0xFF03000A),
    bgSecondary: Color(0xFF07000F),
    surfaceColor: Color(0xFF100820),
    surfaceElevatedColor: Color(0xFF180F2E),
    borderSubtle: Color(0x18BB86FC),
    borderMedium: Color(0x30BB86FC),
    textPrimary: Color(0xFFF0EAFF),
    textSecondary: Color(0xFFAA95D0),
    textMuted: Color(0xFF5A4875),
    incomeColor: Color(0xFF69FFCC),
    expenseColor: Color(0xFFFF5D8F),
    transferColor: Color(0xFF40E0FF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF7C4DFF), Color(0xFFBB86FC), Color(0xFF40E0FF)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    isDark: true,
    isPremium: true,
  );

  // ─────────────────────── Registry ───────────────────────────────

  static const Map<AppThemeId, NeonThemeColors> _palettes = {
    AppThemeId.redNeonDevil: redNeonDevil,
    AppThemeId.blueCyber: blueCyber,
    AppThemeId.emeraldPro: emeraldPro,
    AppThemeId.purpleNight: purpleNight,
    AppThemeId.orangeSunset: orangeSunset,
    AppThemeId.minimalBW: minimalBW,
    AppThemeId.iceWhite: iceWhite,
    AppThemeId.tacticalDark: tacticalDark,
    AppThemeId.goldPremium: goldPremium,
    AppThemeId.obsidianUltra: obsidianUltra,
  };

  static List<(AppThemeId, NeonThemeColors)> get all =>
      _palettes.entries.map((e) => (e.key, e.value)).toList();

  static NeonThemeColors colorsOf(AppThemeId id) =>
      _palettes[id] ?? redNeonDevil;

  static ThemeData getTheme(AppThemeId id) => _buildTheme(_palettes[id] ?? redNeonDevil);

  // ─────────────────────── Builder ────────────────────────────────

  static ThemeData _buildTheme(NeonThemeColors c) {
    final brightness = c.isDark ? Brightness.dark : Brightness.light;
    final onPrimary = c.isDark ? const Color(0xFF0A0A0A) : Colors.white;

    TextTheme textTheme() => TextTheme(
          displayLarge: GoogleFonts.inter(fontSize: 40, fontWeight: FontWeight.w700, color: c.textPrimary, letterSpacing: -1.5),
          displayMedium: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w700, color: c.textPrimary, letterSpacing: -1),
          displaySmall: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w600, color: c.textPrimary, letterSpacing: -0.5),
          headlineLarge: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w600, color: c.textPrimary),
          headlineMedium: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600, color: c.textPrimary),
          headlineSmall: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: c.textPrimary),
          titleLarge: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
          titleMedium: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: c.textPrimary),
          titleSmall: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: c.textPrimary),
          bodyLarge: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: c.textPrimary),
          bodyMedium: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: c.textPrimary),
          bodySmall: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: c.textSecondary),
          labelLarge: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
          labelMedium: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary),
          labelSmall: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: c.textMuted, letterSpacing: 0.5),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.bgPrimary,
      primaryColor: c.accent,
      extensions: [c],
      textTheme: textTheme(),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.accent,
        onPrimary: onPrimary,
        secondary: c.accentSecondary,
        onSecondary: c.textPrimary,
        error: const Color(0xFFFF5252),
        onError: Colors.white,
        surface: c.surfaceColor,
        onSurface: c.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(color: c.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
        iconTheme: IconThemeData(color: c.textPrimary, size: AppSizes.iconLg),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.bgSecondary,
        selectedItemColor: c.accent,
        unselectedItemColor: c.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: c.bgSecondary,
        surfaceTintColor: Colors.transparent,
        width: 300,
      ),
      cardTheme: CardThemeData(
        color: c.surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          side: BorderSide(color: c.borderSubtle, width: AppSizes.cardBorderWidth),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceElevatedColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusXl),
          side: BorderSide(color: c.borderMedium),
        ),
        titleTextStyle: GoogleFonts.inter(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceElevatedColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXxl)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: AppSizes.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          borderSide: BorderSide(color: c.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          borderSide: BorderSide(color: c.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          borderSide: BorderSide(color: c.accent, width: AppSizes.neonBorderWidth),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          borderSide: const BorderSide(color: Color(0xFFFF5252)),
        ),
        hintStyle: GoogleFonts.inter(color: c.textMuted, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: c.textSecondary, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(double.infinity, AppSizes.buttonHeight),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.accent,
          side: BorderSide(color: c.accent, width: 1.5),
          minimumSize: const Size(double.infinity, AppSizes.buttonHeight),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: onPrimary,
        elevation: 0,
        shape: const CircleBorder(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accent;
          return c.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accent.withOpacity(0.3);
          return c.bgSecondary;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return c.borderSubtle;
        }),
      ),
      dividerTheme: DividerThemeData(color: c.borderSubtle, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surfaceElevatedColor,
        contentTextStyle: GoogleFonts.inter(color: c.textPrimary, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          side: BorderSide(color: c.borderMedium),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceColor,
        selectedColor: c.accent.withOpacity(0.15),
        side: BorderSide(color: c.borderSubtle),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
        labelStyle: GoogleFonts.inter(color: c.textSecondary, fontSize: 13),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.accent,
        unselectedLabelColor: c.textMuted,
        indicatorColor: c.accent,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: AppSizes.xs),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
        titleTextStyle: GoogleFonts.inter(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w500),
        subtitleTextStyle: GoogleFonts.inter(color: c.textSecondary, fontSize: 13),
        iconColor: c.textSecondary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.bgSecondary,
      ),
    );
  }
}
