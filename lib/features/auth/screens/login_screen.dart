import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/auth_providers.dart';
import '../../../core/widgets/evil_logo.dart';

/// Pantalla de login / registro local.
/// Se muestra solo cuando:
///   - La cuenta tiene contraseña configurada y la sesión no está activa.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isRegistering = false;
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() { _loading = true; _error = null; });

    final auth = ref.read(authProvider.notifier);

    if (_isRegistering) {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() { _error = 'Introduce tu nombre'; _loading = false; });
        return;
      }
      final ok = await auth.register(
        _nameCtrl.text,
        _emailCtrl.text,
        password: _passCtrl.text.isNotEmpty ? _passCtrl.text : null,
      );
      if (!ok && mounted) {
        setState(() { _error = 'Error al crear la cuenta. Inténtalo de nuevo.'; _loading = false; });
      }
    } else {
      final ok = await auth.login(_passCtrl.text);
      if (!ok && mounted) {
        setState(() { _error = 'Contraseña incorrecta'; _loading = false; });
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: AppSizes.xxl),

                  // Logo
                  const EvilLogo(size: 88, color: AppColors.neonCyan),
                  const SizedBox(height: AppSizes.lg),
                  Text(
                    'EvilFinance',
                    style: GoogleFonts.outfit(
                      fontSize: 30, fontWeight: FontWeight.w900,
                      color: Colors.white, letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    'Control financiero sin límites',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.neonCyan),
                  ),

                  const SizedBox(height: AppSizes.xxl * 1.5),

                  // Card
                  Container(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                      border: Border.all(color: AppColors.borderSubtle),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neonCyan.withOpacity(0.06),
                          blurRadius: 24, spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRegistering ? 'Crear cuenta' : 'Iniciar sesión',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: AppSizes.xs),
                        Text(
                          _isRegistering
                              ? 'Tus datos se guardan solo en este dispositivo'
                              : !authState.hasAccount
                                  ? 'Bienvenido de nuevo a EvilFinance'
                                  : 'Introduce tu contraseña para continuar',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: AppSizes.xl),

                        // Nombre (solo en registro)
                        if (_isRegistering) ...[
                          _field(
                            controller: _nameCtrl,
                            label: 'Nombre',
                            icon: Icons.person_rounded,
                            keyboardType: TextInputType.name,
                          ),
                          const SizedBox(height: AppSizes.md),
                          _field(
                            controller: _emailCtrl,
                            label: 'Email (opcional)',
                            icon: Icons.email_rounded,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: AppSizes.md),
                        ],

                        // Contraseña (siempre visible)
                        _field(
                          controller: _passCtrl,
                          label: _isRegistering ? 'Contraseña (opcional)' : 'Contraseña',
                          icon: Icons.lock_outline_rounded,
                          obscure: _obscure,
                          suffix: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20),
                            color: AppColors.textMuted,
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                          onSubmitted: (_) => _submit(),
                        ),

                        if (_isRegistering)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Deja la contraseña vacía para entrar sin protección',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
                            ),
                          ),

                        if (_error != null) ...[
                          const SizedBox(height: AppSizes.md),
                          Container(
                            padding: const EdgeInsets.all(AppSizes.sm),
                            decoration: BoxDecoration(
                              color: AppColors.neonPink.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                              border: Border.all(color: AppColors.neonPink.withOpacity(0.3)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.neonPink, size: 16),
                              const SizedBox(width: 8),
                              Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.neonPink, fontSize: 13))),
                            ]),
                          ),
                        ],

                        const SizedBox(height: AppSizes.xl),

                        // Botón principal
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(_isRegistering ? 'Crear cuenta y entrar' : 'Entrar'),
                          ),
                        ),

                        // Botón sin contraseña (login cuando no hay contraseña)
                        if (!_isRegistering && authState.hasAccount && !authState.hasPassword) ...[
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
                  ),

                  const SizedBox(height: AppSizes.lg),

                  // Switch registro/login
                  if (authState.hasAccount)
                    TextButton(
                      onPressed: () => setState(() { _isRegistering = !_isRegistering; _error = null; }),
                      child: Text(
                        _isRegistering ? '¿Ya tienes cuenta? Inicia sesión' : '¿Primera vez? Crear cuenta',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: AppSizes.sm),
                      child: Text(
                        'Primera vez en EvilFinance',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  const SizedBox(height: AppSizes.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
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
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      onSubmitted: onSubmitted,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffix,
      ),
    );
  }
}
