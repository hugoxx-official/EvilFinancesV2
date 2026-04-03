import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
    if (val != null) {
      state = double.tryParse(val) ?? 0.0;
    }
  }

  Future<void> setHue(double hue) async {
    state = hue;
    await _storage.write(key: _key, value: hue.toString());
  }
}
