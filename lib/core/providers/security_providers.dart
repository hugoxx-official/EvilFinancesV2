import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../data/database/database_helper.dart';
import '../../data/repositories/settings_repository.dart';

class SecurityState {
  final bool isLocked;
  final bool isPinConfigured;
  final bool hasSeenOnboarding;
  final bool isInitialized;

  const SecurityState({
    this.isLocked = false,
    this.isPinConfigured = false,
    this.hasSeenOnboarding = false,
    this.isInitialized = false,
  });

  SecurityState copyWith({
    bool? isLocked,
    bool? isPinConfigured,
    bool? hasSeenOnboarding,
    bool? isInitialized,
  }) {
    return SecurityState(
      isLocked: isLocked ?? this.isLocked,
      isPinConfigured: isPinConfigured ?? this.isPinConfigured,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

class SecurityNotifier extends StateNotifier<SecurityState> {
  final SettingsRepository _settingsRepo;
  final FlutterSecureStorage _storage;
  String _storedPin = '';

  SecurityNotifier(this._settingsRepo, this._storage)
      // Arranque en estado no-inicializado para evitar redirects prematuros
      // hasta que _checkSetup() confirme el estado real.
      : super(const SecurityState(
          isLocked: false,
          isPinConfigured: false,
          hasSeenOnboarding: true, // true = no mostrar onboarding hasta confirmar
          isInitialized: false,
        )) {
    _checkSetup();
  }

  Future<void> _checkSetup() async {
    try {
      // Leemos solo de secure storage primero (rápido, sin BD)
      final hasSeen = await _storage.read(key: 'hasSeenOnboarding').timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );
      final storedPin = await _storage.read(key: 'app_pin').timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );

      if (storedPin != null && storedPin.isNotEmpty) {
        _storedPin = storedPin;
      }

      // PIN enabled viene de la BD — con timeout para no bloquear
      String pinEnabled = 'false';
      try {
        pinEnabled = await _settingsRepo.getSetting('pin_enabled').timeout(
              const Duration(seconds: 10),
              onTimeout: () => 'false',
            ) ?? 'false';
      } catch (_) {
        pinEnabled = 'false';
      }

      final isPinEnabled = pinEnabled == 'true' && _storedPin.isNotEmpty;

      state = state.copyWith(
        hasSeenOnboarding: hasSeen == 'true',
        isPinConfigured: isPinEnabled,
        isLocked: isPinEnabled,
        isInitialized: true,
      );
    } catch (_) {
      // Si algo falla, dejar la app accesible sin bloqueo
      state = state.copyWith(
        hasSeenOnboarding: true,
        isPinConfigured: false,
        isLocked: false,
        isInitialized: true,
      );
    }
  }

  Future<void> completeOnboarding() async {
    await _storage.write(key: 'hasSeenOnboarding', value: 'true');
    state = state.copyWith(
      hasSeenOnboarding: true,
      isLocked: state.isPinConfigured,
    );
  }

  bool unlock(String pin) {
    if (_storedPin.isNotEmpty && pin == _storedPin) {
      state = state.copyWith(isLocked: false);
      return true;
    }
    return false;
  }

  void lock() {
    if (state.isPinConfigured) {
      state = state.copyWith(isLocked: true);
    }
  }

  void unlockBiometric() {
    state = state.copyWith(isLocked: false);
  }

  Future<void> changePin(String newPin) async {
    await _storage.write(key: 'app_pin', value: newPin);
    _storedPin = newPin;
    try {
      await _settingsRepo.saveSetting('pin_enabled', 'true');
    } catch (_) {}
    state = state.copyWith(isPinConfigured: true, isLocked: false);
  }

  Future<void> disablePin() async {
    try {
      await _settingsRepo.saveSetting('pin_enabled', 'false');
    } catch (_) {}
    await _storage.delete(key: 'app_pin');
    _storedPin = '';
    state = state.copyWith(isPinConfigured: false, isLocked: false);
  }
}

final securityProvider = StateNotifierProvider<SecurityNotifier, SecurityState>((ref) {
  return SecurityNotifier(
    SettingsRepository(DatabaseHelper()),
    const FlutterSecureStorage(),
  );
});
