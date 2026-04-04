import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/auth_providers.dart';
import '../../../core/widgets/brand_logo.dart';

/// Pantalla de login / registro.
/// Se muestra cuando:
///   - El usuario no tiene cuenta (primera vez) → modo registro
///   - El usuario tiene cuenta pero no está en sesión → modo login
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

// Modos de la pantalla
enum _AuthMode { login, registerLocal, registerOnline }

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  _AuthMode _mode = _AuthMode.login;
  bool _obscurePass = true;
  bool _loading = false;
  String? _error;
  bool _initialized = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _urlCtrl = TextEditingController(text: 'http://192.168.1.100:8080');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  // ─── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final auth = ref.read(authProvider.notifier);
    setState(() { _loading = true; _error = null; });

    try {
      switch (_mode) {
        case _AuthMode.login:
          await _doLogin(auth);

        case _AuthMode.registerLocal:
          await _doRegisterLocal(auth);

        case _AuthMode.registerOnline:
          await _doRegisterOnline(auth);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _doLogin(AuthNotifier auth) async {
    final authState = ref.read(authProvider);
    if (!authState.hasPassword) {
      await auth.loginWithoutPassword();
      return;
    }
    if (_passCtrl.text.isEmpty) {
      setState(() => _error = 'Introduce tu contraseña');
      return;
    }
    // Online account: try backend first, fallback to local hash
    if (authState.user?.isOnlineAccount == true) {
      final url = authState.user!.backendUrl;
      if (url != null && url.isNotEmpty) {
        final err = await auth.loginOnline(
          email: authState.user!.email,
          password: _passCtrl.text,
          backendUrl: url,
        );
        if (err == null) return; // success
        // Backend failed → fall back to local hash
      }
    }
    final ok = await auth.login(_passCtrl.text);
    if (!ok && mounted) setState(() => _error = 'Contraseña incorrecta');
  }

  Future<void> _doRegisterLocal(AuthNotifier auth) async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Introduce tu nombre');
      return;
    }
    final ok = await auth.register(
      _nameCtrl.text,
      _emailCtrl.text,
      password: _passCtrl.text.isNotEmpty ? _passCtrl.text : null,
    );
    if (!ok && mounted) {
      setState(() => _error = 'Error al crear la cuenta. Inténtalo de nuevo.');
    }
  }

  Future<void> _doRegisterOnline(AuthNotifier auth) async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Introduce tu nombre');
      return;
    }
    if (_emailCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Introduce tu email');
      return;
    }
    if (_passCtrl.text.isEmpty) {
      setState(() => _error = 'La contraseña es obligatoria para cuenta en servidor');
      return;
    }
    if (_urlCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Introduce la URL de tu servidor');
      return;
    }
    final err = await auth.registerOnline(
      displayName: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
      backendUrl: _urlCtrl.text,
    );
    if (err != null && mounted) setState(() => _error = err);
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    // Set initial mode based on account state
    if (!_initialized && authState.isInitialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!authState.hasAccount) {
          setState(() => _mode = _AuthMode.registerLocal);
        } else {
          setState(() => _mode = _AuthMode.login);
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: AppSizes.xxl),

                  // Logo + nombre
                  const BrandLogo(size: 80),
                  const SizedBox(height: AppSizes.md),
                  Text(
                    'EvilFinance',
                    style: GoogleFonts.outfit(
                      fontSize: 28, fontWeight: FontWeight.w900,
                      color: Colors.white, letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Control financiero sin límites',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.neonCyan,
                    ),
                  ),

                  const SizedBox(height: AppSizes.xxl),

                  // Modo selector (solo cuando no tiene cuenta)
                  if (!authState.hasAccount) _buildModeSelector(),

                  const SizedBox(height: AppSizes.lg),

                  // Card principal
                  _buildCard(context, authState),

                  const SizedBox(height: AppSizes.md),

                  // Toggle login/register
                  if (authState.hasAccount)
                    _buildToggleButton(authState),

                  const SizedBox(height: AppSizes.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Modo selector (local / online) ──────────────────────────────────────

  Widget _buildModeSelector() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          _modeTab(
            label: 'Solo en este dispositivo',
            icon: Icons.phone_android_rounded,
            selected: _mode == _AuthMode.registerLocal,
            onTap: () => setState(() { _mode = _AuthMode.registerLocal; _error = null; }),
          ),
          _modeTab(
            label: 'Con servidor propio',
            icon: Icons.cloud_rounded,
            selected: _mode == _AuthMode.registerOnline,
            onTap: () => setState(() { _mode = _AuthMode.registerOnline; _error = null; }),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? AppColors.neonCyan : AppColors.textMuted;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.neonCyan.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(
              color: selected ? AppColors.neonCyan.withOpacity(0.4) : Colors.transparent,
            ),
          ),
          child: Column(children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
          ]),
        ),
      ),
    );
  }

  // ─── Card principal ───────────────────────────────────────────────────────

  Widget _buildCard(BuildContext context, AuthState authState) {
    final isLogin = _mode == _AuthMode.login;
    final isOnline = _mode == _AuthMode.registerOnline;
    final title = isLogin
        ? 'Iniciar sesión'
        : isOnline
            ? 'Crear cuenta en servidor'
            : 'Crear cuenta local';

    return Container(
      padding: const EdgeInsets.all(AppSizes.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.neonCyan.withOpacity(0.05),
            blurRadius: 30, spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            _subtitle(authState),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSizes.xl),

          // Campos de formulario
          ..._buildFields(authState),

          // Error
          if (_error != null) ...[
            const SizedBox(height: AppSizes.md),
            _errorBox(_error!),
          ],

          const SizedBox(height: AppSizes.xl),

          // Botón principal
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_buttonLabel(authState)),
            ),
          ),

          // Entrar sin contraseña (login local sin password)
          if (isLogin && authState.hasAccount && !authState.hasPassword) ...[
            const SizedBox(height: AppSizes.sm),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => ref.read(authProvider.notifier).loginWithoutPassword(),
                child: const Text('Entrar sin contraseña'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildFields(AuthState authState) {
    final isLogin = _mode == _AuthMode.login;
    final isOnline = _mode == _AuthMode.registerOnline;
    final fields = <Widget>[];

    // Nombre (solo en registro)
    if (!isLogin) {
      fields.addAll([
        _field(controller: _nameCtrl, label: 'Tu nombre', icon: Icons.person_rounded, keyboardType: TextInputType.name),
        const SizedBox(height: AppSizes.md),
      ]);
    }

    // Email (en registro + en login de online)
    if (!isLogin || (isLogin && authState.user?.isOnlineAccount == true)) {
      fields.addAll([
        _field(
          controller: isLogin ? (TextEditingController(text: authState.user?.email ?? '')) : _emailCtrl,
          label: isLogin ? 'Email' : (isOnline ? 'Email' : 'Email (opcional)'),
          icon: Icons.email_rounded,
          keyboardType: TextInputType.emailAddress,
          readOnly: isLogin,
        ),
        const SizedBox(height: AppSizes.md),
      ]);
    }

    // Contraseña
    final showPass = !isLogin || authState.hasPassword;
    if (showPass) {
      fields.add(_field(
        controller: _passCtrl,
        label: (!isLogin && !isOnline) ? 'Contraseña (opcional)' : 'Contraseña',
        icon: Icons.lock_outline_rounded,
        obscure: _obscurePass,
        suffix: IconButton(
          icon: Icon(_obscurePass ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20),
          color: AppColors.textMuted,
          onPressed: () => setState(() => _obscurePass = !_obscurePass),
        ),
        onSubmitted: (_) => _submit(),
      ));
    }

    // Nota sobre contraseña vacía
    if (_mode == _AuthMode.registerLocal) {
      fields.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          'Deja la contraseña vacía para entrar sin protección',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
      ));
    }

    // URL del servidor (solo modo online)
    if (isOnline || (isLogin && authState.user?.isOnlineAccount == true && authState.user?.backendUrl == null)) {
      fields.addAll([
        const SizedBox(height: AppSizes.md),
        _field(
          controller: isLogin
              ? TextEditingController(text: authState.user?.backendUrl ?? '')
              : _urlCtrl,
          label: 'URL del servidor (ej: http://192.168.1.100:8080)',
          icon: Icons.link_rounded,
          keyboardType: TextInputType.url,
          readOnly: isLogin && authState.user?.backendUrl != null,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Ejecuta el servidor backend en tu PC y pon aquí su dirección IP',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ),
      ]);
    }

    return fields;
  }

  String _subtitle(AuthState authState) {
    switch (_mode) {
      case _AuthMode.login:
        if (!authState.hasPassword) return 'Toca "Entrar sin contraseña" para continuar';
        if (authState.user?.isOnlineAccount == true) return 'Sesión sincronizada con tu servidor';
        return 'Introduce tu contraseña para continuar';
      case _AuthMode.registerLocal:
        return 'Tus datos se guardan solo en este dispositivo';
      case _AuthMode.registerOnline:
        return 'Los datos se sincronizan con tu servidor personal';
    }
  }

  String _buttonLabel(AuthState authState) {
    switch (_mode) {
      case _AuthMode.login:
        return 'Entrar';
      case _AuthMode.registerLocal:
        return 'Crear cuenta y entrar';
      case _AuthMode.registerOnline:
        return 'Registrar y sincronizar';
    }
  }

  Widget _buildToggleButton(AuthState authState) {
    final isLogin = _mode == _AuthMode.login;
    return TextButton(
      onPressed: () => setState(() {
        _mode = isLogin ? _AuthMode.registerLocal : _AuthMode.login;
        _error = null;
      }),
      child: Text(
        isLogin ? '¿Sin cuenta? Crear cuenta nueva' : '¿Ya tienes cuenta? Inicia sesión',
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      ),
    );
  }

  Widget _errorBox(String msg) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.sm),
      decoration: BoxDecoration(
        color: AppColors.neonPink.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        border: Border.all(color: AppColors.neonPink.withOpacity(0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded, color: AppColors.neonPink, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(msg, style: const TextStyle(color: AppColors.neonPink, fontSize: 13))),
      ]),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    ValueChanged<String>? onSubmitted,
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      onSubmitted: onSubmitted,
      readOnly: readOnly,
      style: TextStyle(
        color: readOnly ? AppColors.textSecondary : AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffix,
        filled: readOnly,
        fillColor: readOnly ? AppColors.backgroundSecondary : null,
      ),
    );
  }
}
