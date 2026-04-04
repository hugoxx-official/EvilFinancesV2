import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Estado del usuario local
class LocalUser {
  final String displayName;
  final String email;
  final DateTime registeredAt;
  final bool isOnlineAccount;   // true = registrado contra el backend
  final String? backendToken;   // token JWT / sesión del backend
  final String? backendUrl;     // URL del backend que usó para registrarse

  const LocalUser({
    required this.displayName,
    required this.email,
    required this.registeredAt,
    this.isOnlineAccount = false,
    this.backendToken,
    this.backendUrl,
  });

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'email': email,
        'registeredAt': registeredAt.toIso8601String(),
        'isOnlineAccount': isOnlineAccount,
        if (backendToken != null) 'backendToken': backendToken,
        if (backendUrl != null) 'backendUrl': backendUrl,
      };

  factory LocalUser.fromJson(Map<String, dynamic> json) => LocalUser(
        displayName: json['displayName'] as String? ?? 'Usuario',
        email: json['email'] as String? ?? '',
        registeredAt: DateTime.tryParse(json['registeredAt'] as String? ?? '') ?? DateTime.now(),
        isOnlineAccount: json['isOnlineAccount'] as bool? ?? false,
        backendToken: json['backendToken'] as String?,
        backendUrl: json['backendUrl'] as String?,
      );

  LocalUser copyWith({
    String? displayName,
    String? email,
    bool? isOnlineAccount,
    String? backendToken,
    String? backendUrl,
  }) =>
      LocalUser(
        displayName: displayName ?? this.displayName,
        email: email ?? this.email,
        registeredAt: registeredAt,
        isOnlineAccount: isOnlineAccount ?? this.isOnlineAccount,
        backendToken: backendToken ?? this.backendToken,
        backendUrl: backendUrl ?? this.backendUrl,
      );
}

/// Estado completo de autenticación
class AuthState {
  final bool isLoggedIn;
  final bool hasAccount;
  final bool isInitialized;
  final LocalUser? user;
  final bool hasPassword;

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
        // Primera vez: no hay cuenta registrada — redirigir a registro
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

  // ─── Registro local (solo en este dispositivo) ──────────────────────────────
  Future<bool> register(String displayName, String email, {String? password}) async {
    try {
      final user = LocalUser(
        displayName: displayName.trim(),
        email: email.trim().toLowerCase(),
        registeredAt: DateTime.now(),
        isOnlineAccount: false,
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

  // ─── Registro online (contra el backend) ────────────────────────────────────
  /// Registra la cuenta en el backend y la guarda localmente.
  /// Devuelve null si OK, o un mensaje de error.
  Future<String?> registerOnline({
    required String displayName,
    required String email,
    required String password,
    required String backendUrl,
  }) async {
    try {
      final url = _normalizeUrl(backendUrl);
      final resp = await http.post(
        Uri.parse('$url/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'display_name': displayName.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final token = data['token'] as String?;
        if (token == null) return 'El servidor no devolvió token';

        final user = LocalUser(
          displayName: displayName.trim(),
          email: email.trim().toLowerCase(),
          registeredAt: DateTime.now(),
          isOnlineAccount: true,
          backendToken: token,
          backendUrl: url,
        );
        await _storage.write(key: _keyUser, value: jsonEncode(user.toJson()));
        await _storage.write(key: _keySession, value: 'true');
        await _storage.write(key: _keyPassword, value: _hash(password));

        state = state.copyWith(
          hasAccount: true,
          isLoggedIn: true,
          user: user,
          hasPassword: true,
        );
        return null; // éxito
      } else {
        final body = jsonDecode(resp.body) as Map<String, dynamic>? ?? {};
        return body['error'] as String? ?? 'Error ${resp.statusCode}';
      }
    } on Exception catch (e) {
      return 'No se pudo conectar al servidor: $e';
    }
  }

  // ─── Login online ────────────────────────────────────────────────────────────
  /// Inicia sesión contra el backend. Devuelve null si OK, o un mensaje de error.
  Future<String?> loginOnline({
    required String email,
    required String password,
    required String backendUrl,
  }) async {
    try {
      final url = _normalizeUrl(backendUrl);
      final resp = await http.post(
        Uri.parse('$url/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final token = data['token'] as String?;
        final displayName = data['display_name'] as String? ?? email;
        if (token == null) return 'El servidor no devolvió token';

        final user = LocalUser(
          displayName: displayName,
          email: email.trim().toLowerCase(),
          registeredAt: DateTime.now(),
          isOnlineAccount: true,
          backendToken: token,
          backendUrl: url,
        );
        await _storage.write(key: _keyUser, value: jsonEncode(user.toJson()));
        await _storage.write(key: _keySession, value: 'true');
        await _storage.write(key: _keyPassword, value: _hash(password));

        state = state.copyWith(
          hasAccount: true,
          isLoggedIn: true,
          user: user,
          hasPassword: true,
        );
        return null; // éxito
      } else {
        final body = jsonDecode(resp.body) as Map<String, dynamic>? ?? {};
        return body['error'] as String? ?? 'Error ${resp.statusCode}';
      }
    } on Exception catch (e) {
      return 'No se pudo conectar al servidor: $e';
    }
  }

  // ─── Login local con contraseña ──────────────────────────────────────────────
  Future<bool> login(String password) async {
    try {
      final storedHash = await _storage.read(key: _keyPassword);
      if (storedHash == null || storedHash.isEmpty) {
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
    final updated = state.user!.copyWith(displayName: newName.trim());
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

  Future<void> removePassword() async {
    await _storage.delete(key: _keyPassword);
    state = state.copyWith(hasPassword: false);
  }

  Future<bool> verifyPassword(String password) async {
    final stored = await _storage.read(key: _keyPassword);
    if (stored == null || stored.isEmpty) return true;
    return _hash(password) == stored;
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  String _normalizeUrl(String url) {
    var u = url.trim();
    if (!u.startsWith('http')) u = 'http://$u';
    if (u.endsWith('/')) u = u.substring(0, u.length - 1);
    return u;
  }

  String _hash(String input) {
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
