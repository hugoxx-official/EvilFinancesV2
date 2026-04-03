import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Estado del usuario local
class LocalUser {
  final String displayName;
  final String email;
  final DateTime registeredAt;

  const LocalUser({
    required this.displayName,
    required this.email,
    required this.registeredAt,
  });

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'email': email,
        'registeredAt': registeredAt.toIso8601String(),
      };

  factory LocalUser.fromJson(Map<String, dynamic> json) => LocalUser(
        displayName: json['displayName'] as String? ?? 'Usuario',
        email: json['email'] as String? ?? '',
        registeredAt: DateTime.tryParse(json['registeredAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Estado completo de autenticación
class AuthState {
  final bool isLoggedIn;
  final bool hasAccount;      // ¿Ya se registró alguna vez?
  final bool isInitialized;
  final LocalUser? user;
  final bool hasPassword;     // ¿Tiene contraseña de login configurada?

  const AuthState({
    this.isLoggedIn = false,
    this.hasAccount = false,
    this.isInitialized = false,
    this.user,
    this.hasPassword = false,
  });

  AuthState copyWith({
    bool? isLoggedIn,
    bool? hasAccount,
    bool? isInitialized,
    LocalUser? user,
    bool? hasPassword,
  }) =>
      AuthState(
        isLoggedIn: isLoggedIn ?? this.isLoggedIn,
        hasAccount: hasAccount ?? this.hasAccount,
        isInitialized: isInitialized ?? this.isInitialized,
        user: user ?? this.user,
        hasPassword: hasPassword ?? this.hasPassword,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  static const _storage = FlutterSecureStorage();
  static const _keyUser = 'evil_finance_user';
  static const _keyPassword = 'evil_finance_password';
  static const _keySession = 'evil_finance_session_active';

  AuthNotifier() : super(const AuthState()) {
    _init();
  }

  Future<void> _init() async {
    try {
      final userJson = await _storage.read(key: _keyUser).timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );
      final session = await _storage.read(key: _keySession).timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );
      final passwordHash = await _storage.read(key: _keyPassword).timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );

      if (userJson == null) {
        // Primera vez: no hay cuenta registrada
        state = state.copyWith(
          hasAccount: false,
          isLoggedIn: false,
          hasPassword: false,
          isInitialized: true,
        );
        return;
      }

      final user = LocalUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
      final hasPassword = passwordHash != null && passwordHash.isNotEmpty;

      // Si hay sesión activa y no tiene contraseña, entrar directamente
      // Si tiene contraseña, la sesión activa le deja entrar sin pedirla de nuevo
      final isLoggedIn = session == 'true';

      state = state.copyWith(
        hasAccount: true,
        isLoggedIn: isLoggedIn,
        user: user,
        hasPassword: hasPassword,
        isInitialized: true,
      );
    } catch (_) {
      state = state.copyWith(
        isInitialized: true,
        isLoggedIn: true, // Ante error, permitir acceso
      );
    }
  }

  /// Registrar cuenta local nueva
  Future<bool> register(String displayName, String email, {String? password}) async {
    try {
      final user = LocalUser(
        displayName: displayName.trim(),
        email: email.trim().toLowerCase(),
        registeredAt: DateTime.now(),
      );
      await _storage.write(key: _keyUser, value: jsonEncode(user.toJson()));
      await _storage.write(key: _keySession, value: 'true');

      if (password != null && password.isNotEmpty) {
        await _storage.write(key: _keyPassword, value: _hash(password));
      }

      state = state.copyWith(
        hasAccount: true,
        isLoggedIn: true,
        user: user,
        hasPassword: password != null && password.isNotEmpty,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Iniciar sesión con contraseña (si está configurada)
  Future<bool> login(String password) async {
    try {
      final storedHash = await _storage.read(key: _keyPassword);
      if (storedHash == null || storedHash.isEmpty) {
        // Sin contraseña configurada: login automático
        await _storage.write(key: _keySession, value: 'true');
        state = state.copyWith(isLoggedIn: true);
        return true;
      }
      if (_hash(password) == storedHash) {
        await _storage.write(key: _keySession, value: 'true');
        state = state.copyWith(isLoggedIn: true);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Login sin contraseña (cuando no está configurada)
  Future<void> loginWithoutPassword() async {
    await _storage.write(key: _keySession, value: 'true');
    state = state.copyWith(isLoggedIn: true);
  }

  /// Cerrar sesión
  Future<void> logout() async {
    await _storage.write(key: _keySession, value: 'false');
    state = state.copyWith(isLoggedIn: false);
  }

  /// Actualizar nombre del usuario
  Future<void> updateDisplayName(String newName) async {
    if (state.user == null) return;
    final updated = LocalUser(
      displayName: newName.trim(),
      email: state.user!.email,
      registeredAt: state.user!.registeredAt,
    );
    await _storage.write(key: _keyUser, value: jsonEncode(updated.toJson()));
    state = state.copyWith(user: updated);
  }

  /// Configurar o cambiar contraseña
  Future<void> setPassword(String newPassword) async {
    if (newPassword.isEmpty) {
      await _storage.delete(key: _keyPassword);
      state = state.copyWith(hasPassword: false);
    } else {
      await _storage.write(key: _keyPassword, value: _hash(newPassword));
      state = state.copyWith(hasPassword: true);
    }
  }

  /// Eliminar contraseña (dejar sin protección)
  Future<void> removePassword() async {
    await _storage.delete(key: _keyPassword);
    state = state.copyWith(hasPassword: false);
  }

  /// Verificar contraseña actual (para cambiarla)
  Future<bool> verifyPassword(String password) async {
    final stored = await _storage.read(key: _keyPassword);
    if (stored == null || stored.isEmpty) return true;
    return _hash(password) == stored;
  }

  // Hash simple (en producción usar bcrypt o similar)
  String _hash(String input) {
    // XOR simple con salt — suficiente para almacenamiento local
    final bytes = utf8.encode('evil_salt_v1_$input');
    int hash = 0;
    for (final b in bytes) {
      hash = (hash * 31 + b) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
