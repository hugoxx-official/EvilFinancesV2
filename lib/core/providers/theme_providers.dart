import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../theme/app_themes.dart';

// ─── Legacy hue shift (kept for backwards compat with settings slider) ──────
final themeHueProvider = StateNotifierProvider<ThemeHueNotifier, double>((ref) {
  return ThemeHueNotifier();
});

class ThemeHueNotifier extends StateNotifier<double> {
  static const _storage = FlutterSecureStorage();
  static const _key = 'theme_hue_shift';

  ThemeHueNotifier() : super(0.0) {
    _load();
  }

  Future<void> _load() async {
    final val = await _storage.read(key: _key);
    if (val != null) state = double.tryParse(val) ?? 0.0;
  }

  Future<void> setHue(double hue) async {
    state = hue;
    await _storage.write(key: _key, value: hue.toString());
  }
}

// ─── Selected theme (full multi-theme system) ────────────────────────────────
final selectedThemeIdProvider =
    StateNotifierProvider<SelectedThemeNotifier, AppThemeId>((ref) {
  return SelectedThemeNotifier();
});

class SelectedThemeNotifier extends StateNotifier<AppThemeId> {
  static const _storage = FlutterSecureStorage();
  static const _key = 'selected_theme_id';

  SelectedThemeNotifier() : super(AppThemeId.redNeonDevil) {
    _load();
  }

  Future<void> _load() async {
    final val = await _storage.read(key: _key);
    if (val != null) {
      state = AppThemeIdExt.fromKey(val);
    }
  }

  Future<void> setTheme(AppThemeId id) async {
    state = id;
    await _storage.write(key: _key, value: id.key);
  }
}

// ─── Premium theme unlock ────────────────────────────────────────────────────
/// Tracks whether the premium Obsidian Ultra theme has been unlocked.
/// Persisted in FlutterSecureStorage; password is "0000".
final premiumUnlockedProvider =
    StateNotifierProvider<PremiumUnlockNotifier, bool>((ref) {
  return PremiumUnlockNotifier();
});

class PremiumUnlockNotifier extends StateNotifier<bool> {
  static const _storage = FlutterSecureStorage();
  static const _key = 'premium_theme_unlocked';
  static const _unlockCode = '0000';

  PremiumUnlockNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final val = await _storage.read(key: _key);
    state = val == 'true';
  }

  /// Returns true if the code matches and saves the unlock state.
  Future<bool> tryUnlock(String code) async {
    if (code == _unlockCode) {
      state = true;
      await _storage.write(key: _key, value: 'true');
      return true;
    }
    return false;
  }

  Future<void> lock() async {
    state = false;
    await _storage.write(key: _key, value: 'false');
  }
}
