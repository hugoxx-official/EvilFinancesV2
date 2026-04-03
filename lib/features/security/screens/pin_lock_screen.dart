import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/security_providers.dart';
import '../../../core/widgets/evil_logo.dart';

class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({super.key});

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _hasError = false;
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _onKeypadPressed(String val) {
    if (_pin.length >= 4) return;
    setState(() {
      _hasError = false;
      _pin += val;
    });

    if (_pin.length == 4) {
      _verifyPin();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _hasError = false;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  void _verifyPin() async {
    await Future.delayed(const Duration(milliseconds: 200));
    final success = ref.read(securityProvider.notifier).unlock(_pin);
    if (!success) {
      _shakeController.forward(from: 0.0);
      setState(() {
        _hasError = true;
        _pin = '';
      });
    }
  }

  Future<void> _onBiometricPressed() async {
    final auth = LocalAuthentication();
    try {
      final canCheck = await auth.canCheckBiometrics;
      if (!canCheck) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biometría no disponible en este dispositivo')),
          );
        }
        return;
      }
      final authenticated = await auth.authenticate(
        localizedReason: 'Autentícate para acceder a EvilFinance',
        options: const AuthenticationOptions(biometricOnly: false),
      );
      if (authenticated) {
        ref.read(securityProvider.notifier).unlockBiometric();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo completar la autenticación biométrica')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 60),
            const EvilLogo(size: 72, color: AppColors.neonCyan),
            const SizedBox(height: AppSizes.md),
            Text(
              'EvilFinance',
              style: GoogleFonts.outfit(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Introduce tu código PIN',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const Spacer(),
            
            // PIN Dots
            AnimatedBuilder(
              animation: _shakeController,
              builder: (context, child) {
                final pulse = _shakeController.value * 6 * 3.14159;
                final shakeOffset = _hasError ? 
                    (1 - _shakeController.value) * 10 * math.sin(pulse) : 0.0;
                return Transform.translate(
                  offset: Offset(shakeOffset, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      final isFilled = index < _pin.length;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _hasError
                              ? AppColors.neonPink
                              : isFilled
                                  ? AppColors.neonCyan
                                  : Colors.transparent,
                          border: Border.all(
                            color: _hasError
                                ? AppColors.neonPink
                                : isFilled
                                    ? AppColors.neonCyan
                                    : AppColors.borderSubtle,
                            width: 2,
                          ),
                          boxShadow: isFilled && !_hasError
                              ? [BoxShadow(color: AppColors.neonCyan.withOpacity(0.5), blurRadius: 10, spreadRadius: 2)]
                              : null,
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
            if (_hasError) ...[
              const SizedBox(height: AppSizes.md),
              const Text('Código incorrecto', style: TextStyle(color: AppColors.neonPink, fontSize: 13, fontWeight: FontWeight.normal)),
            ],
            
            const Spacer(),
            
            // Numpad
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  _buildNumpadRow(['1', '2', '3']),
                  const SizedBox(height: 24),
                  _buildNumpadRow(['4', '5', '6']),
                  const SizedBox(height: 24),
                  _buildNumpadRow(['7', '8', '9']),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildNumpadButton('', icon: Icons.fingerprint_rounded, onTap: _onBiometricPressed),
                      _buildNumpadButton('0'),
                      _buildNumpadButton('', icon: Icons.backspace_outlined, onTap: _onBackspace),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildNumpadRow(List<String> numbers) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: numbers.map((n) => _buildNumpadButton(n)).toList(),
    );
  }

  Widget _buildNumpadButton(String number, {IconData? icon, VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () => _onKeypadPressed(number),
        splashColor: AppColors.neonCyan.withOpacity(0.2),
        highlightColor: AppColors.neonCyan.withOpacity(0.1),
        customBorder: const CircleBorder(),
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceElevated.withOpacity(0.5),
            border: Border.all(color: AppColors.borderSubtle.withOpacity(0.3)),
          ),
          child: icon != null
              ? Icon(icon, color: AppColors.textPrimary, size: 28)
              : Text(
                  number,
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}
