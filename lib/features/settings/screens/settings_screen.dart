import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/providers/security_providers.dart';
import '../../../core/providers/sync_providers.dart';
import '../../../core/providers/theme_providers.dart';
import '../../../core/providers/auth_providers.dart';
import '../../../core/theme/app_themes.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final accountsAsync = ref.watch(accountsProvider);
    final rulesAsync = ref.watch(rulesProvider);
    final settingsAsync = ref.watch(settingsProvider);
    final currentHue = ref.watch(themeHueProvider);
    final currentThemeId = ref.watch(selectedThemeIdProvider);
    final currentThemeColors = AppThemes.colorsOf(currentThemeId);
    final authState = ref.watch(authProvider);

    // Dynamic counts
    int catCount = 0;
    int accCount = 0;
    int ruleCount = 0;
    categoriesAsync.whenData((c) => catCount = c.length);
    accountsAsync.whenData((a) => accCount = a.length);
    rulesAsync.whenData((r) => ruleCount = r.length);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Ajustes'),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (settings) {
          bool getBool(String key, bool defaultVal) => settings[key] == 'true' || (settings[key] == null && defaultVal);
          double getDouble(String key, double defaultVal) => double.tryParse(settings[key] ?? '') ?? defaultVal;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              _sectionLabel(context, 'GENERAL'),
              _settingsTile(context, Icons.euro_rounded, 'Moneda', settings['currency'] ?? 'EUR (€)', AppColors.neonGreen, () {
                _showPickerDialog(context, ref, 'Moneda', 'currency', settings['currency'] ?? 'EUR (€)', const [
                  'EUR (€)', 'USD (\$)', 'GBP (£)', 'JPY (¥)', 'CHF (Fr)', 'CAD (\$)', 'AUD (\$)', 'CNY (¥)', 'MXN (\$)', 'BRL (R\$)',
                ]);
              }),
              _settingsTile(context, Icons.calendar_today_rounded, 'Formato de fecha', settings['date_format'] ?? 'dd/MM/yyyy', AppColors.neonBlue, () {
                _showPickerDialog(context, ref, 'Formato de fecha', 'date_format', settings['date_format'] ?? 'dd/MM/yyyy', const [
                  'dd/MM/yyyy', 'MM/dd/yyyy', 'yyyy-MM-dd', 'dd-MM-yyyy', 'd MMM yyyy',
                ]);
              }),
              _settingsTile(context, Icons.language_rounded, 'Idioma', settings['language'] ?? 'Español', AppColors.neonCyan, () {
                _showPickerDialog(context, ref, 'Idioma', 'language', settings['language'] ?? 'Español', const [
                  'Español', 'English', 'Français', 'Deutsch', 'Italiano', 'Português',
                ]);
              }),
              _settingsTile(context, Icons.home_rounded, 'Pantalla inicial', settings['home_screen'] ?? 'Dashboard', AppColors.neonPurple, () {
                _showPickerDialog(context, ref, 'Pantalla inicial', 'home_screen', settings['home_screen'] ?? 'Dashboard', const [
                  'Dashboard', 'Movimientos', 'Informes', 'Ahorro',
                ]);
              }),
              _divider(),

              _sectionLabel(context, 'APARIENCIA'),
              // Theme selector
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: currentThemeColors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.palette_rounded, color: currentThemeColors.accent, size: 20),
                ),
                title: const Text('Tema Visual'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: currentThemeColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderMedium),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(currentThemeColors.displayName,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
                  ],
                ),
                onTap: () => _showThemePicker(context, ref, currentThemeId),
              ),
              _settingsSlider(context, Icons.auto_awesome_rounded, 'Intensidad neón', getDouble('neon_intensity', 0.7), AppColors.neonCyan, (v) async {
                await ref.read(settingsRepositoryProvider).saveSetting('neon_intensity', v.toString());
                ref.invalidate(settingsProvider);
              }),
              _settingsSwitch(context, Icons.view_compact_rounded, 'Modo compacto', getBool('compact_mode', false), AppColors.neonOrange, (v) async {
                await ref.read(settingsRepositoryProvider).saveSetting('compact_mode', v.toString());
                ref.invalidate(settingsProvider);
              }),
              _divider(),

              _sectionLabel(context, 'DATOS'),
              _settingsTile(context, Icons.category_rounded, 'Categorías', '$catCount categorías', AppColors.neonOrange, () {
                context.push('/categories');
              }),
              _settingsTile(context, Icons.account_balance_rounded, 'Cuentas', '$accCount cuentas', AppColors.neonBlue, () {
                context.push('/accounts');
              }),
              _settingsTile(context, Icons.auto_awesome_rounded, 'Reglas automáticas', '$ruleCount reglas', AppColors.neonPurple, () {
                context.push('/rules');
              }),
              _divider(),

              _sectionLabel(context, 'CUENTA'),
              _settingsTile(
                context,
                authState.user?.isOnlineAccount == true ? Icons.cloud_circle_rounded : Icons.person_rounded,
                'Perfil',
                authState.user != null
                    ? '${authState.user!.displayName}${authState.user!.isOnlineAccount ? ' · Nube' : ' · Local'}'
                    : 'Sin cuenta',
                authState.user?.isOnlineAccount == true ? AppColors.neonCyan : AppColors.neonPurple,
                () => _showProfileDialog(context, ref, authState),
              ),
              _settingsTile(
                context,
                Icons.password_rounded,
                'Contraseña de inicio de sesión',
                authState.hasPassword ? 'Activada' : 'Sin contraseña',
                AppColors.neonPurple,
                () => _showPasswordDialog(context, ref, authState),
              ),
              if (authState.isLoggedIn)
                _settingsTile(
                  context,
                  Icons.logout_rounded,
                  'Cerrar sesión',
                  '',
                  AppColors.neonOrange,
                  () async {
                    await ref.read(authProvider.notifier).logout();
                  },
                ),
              _divider(),

              _sectionLabel(context, 'SEGURIDAD'),
              _settingsSwitch(
                context, Icons.lock_rounded, 'PIN de acceso (bloqueo de pantalla)',
                getBool('pin_enabled', false), AppColors.neonPink,
                (v) async {
                  if (v) {
                    _showChangePinDialog(context, ref, isSetup: true);
                  } else {
                    await ref.read(securityProvider.notifier).disablePin();
                    ref.invalidate(settingsProvider);
                  }
                },
              ),
              if (getBool('pin_enabled', false))
                _settingsTile(context, Icons.pin_rounded, 'Cambiar PIN', '****', AppColors.neonPink, () {
                  _showChangePinDialog(context, ref, isSetup: false);
                }),
              _settingsSwitch(context, Icons.visibility_off_rounded, 'Ocultar importes totales', getBool('hide_amounts', false), AppColors.neonOrange, (v) async {
                await ref.read(settingsRepositoryProvider).saveSetting('hide_amounts', v.toString());
                ref.invalidate(settingsProvider);
              }),
              _divider(),

              _sectionLabel(context, 'NOTIFICACIONES'),
              _settingsSwitch(context, Icons.notifications_rounded, 'Alertas de presupuesto', getBool('budget_alerts', true), AppColors.neonOrange, (v) async {
                await ref.read(settingsRepositoryProvider).saveSetting('budget_alerts', v.toString());
                ref.invalidate(settingsProvider);
              }),
              _settingsSwitch(context, Icons.event_rounded, 'Recordatorios de pagos', getBool('payment_reminders', true), AppColors.neonPink, (v) async {
                await ref.read(settingsRepositoryProvider).saveSetting('payment_reminders', v.toString());
                ref.invalidate(settingsProvider);
              }),
              _settingsSwitch(context, Icons.lightbulb_rounded, 'Consejos financieros', getBool('financial_tips', false), AppColors.neonGreen, (v) async {
                await ref.read(settingsRepositoryProvider).saveSetting('financial_tips', v.toString());
                ref.invalidate(settingsProvider);
              }),
              _divider(),

              _sectionLabel(context, 'NUBE & SINCRONIZACIÓN'),
              _settingsTile(
                context, 
                Icons.link_rounded, 
                'URL del Servidor Backend', 
                settingsAsync.when(
                  data: (s) => s['backend_url'] ?? 'http://127.0.0.1:8080/api/sync',
                  loading: () => 'Cargando...',
                  error: (_, __) => 'Error',
                ), 
                AppColors.neonBlue, 
                () => _showBackendUrlDialog(context, ref, settingsAsync.value?['backend_url']),
              ),
              _settingsTile(
                context, 
                Icons.cloud_sync_rounded, 
                'Sincronizar ahora con la nube', 
                'Sincronización Manual', 
                AppColors.neonCyan, 
                () async {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Iniciando sincronización con la nube...')));
                  try {
                    await ref.read(executeSyncProvider.future);
                    // Refresh all providers
                    ref.invalidate(recentTransactionsProvider);
                    ref.invalidate(totalBalanceProvider);
                    ref.invalidate(categoriesProvider);
                    ref.invalidate(budgetsProvider);
                    ref.invalidate(savingsGoalsProvider);
                    ref.invalidate(investmentsProvider);
                    ref.invalidate(investmentOperationsProvider);
                    ref.invalidate(rulesProvider);
                    
                    if(context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sincronización completada con éxito', style: TextStyle(color: Colors.white)), backgroundColor: AppColors.neonGreen));
                    }
                  } catch (e) {
                    if(context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e', style: const TextStyle(color: Colors.white)), backgroundColor: AppColors.neonRed));
                    }
                  }
                }
              ),
              _divider(),

              _sectionLabel(context, 'PERSONALIZACIÓN NEÓN'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
                child: Row(
                  children: [
                    const Icon(Icons.color_lens_rounded, color: AppColors.textSecondary),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tono de Inversión', style: TextStyle(color: AppColors.textPrimary)),
                          Slider(
                            value: currentHue,
                            min: 0,
                            max: 360,
                            activeColor: AppColors.neonPurple,
                            inactiveColor: AppColors.surfaceHover,
                            onChanged: (val) {
                              ref.read(themeHueProvider.notifier).setHue(val);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _divider(),

              _sectionLabel(context, 'SEGURIDAD Y AVANZADO'),
              _settingsTile(context, Icons.lock_outline_rounded, 'Seguridad y Modo Dev', 'Cambiar PIN y Extras', AppColors.neonPink, () {
                _showAuthPinDialog(context, ref);
              }),
              _divider(),

              _sectionLabel(context, 'PELIGROSO'),
              _settingsTile(context, Icons.delete_forever_rounded, 'Borrar todos los datos locales', 'Irreversible', AppColors.neonRed, () {
                _showDeleteConfirmation(context, ref);
              }),
              const SizedBox(height: 100),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, AppSizes.lg, 4, AppSizes.sm),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
    );
  }

  Widget _settingsTile(BuildContext context, IconData icon, String title, String value, Color color, VoidCallback? onTap) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
      title: Text(title),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (value.isNotEmpty) Text(value, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
      ]),
      onTap: onTap,
    );
  }

  Widget _settingsSwitch(BuildContext context, IconData icon, String title, bool value, Color color, ValueChanged<bool> onChanged) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
      title: Text(title),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }

  Widget _settingsSlider(BuildContext context, IconData icon, String title, double value, Color color, ValueChanged<double> onChanged) {
    return Column(children: [
      ListTile(
        leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
        title: Text(title),
        trailing: Text('${(value * 100).toInt()}%', style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
        child: SliderTheme(
          data: SliderThemeData(activeTrackColor: color, thumbColor: color, inactiveTrackColor: color.withOpacity(0.2), overlayColor: color.withOpacity(0.1)),
          child: Slider(value: value, onChanged: onChanged),
        ),
      ),
    ]);
  }

  Widget _divider() {
    return const Padding(padding: EdgeInsets.symmetric(vertical: AppSizes.sm), child: Divider(color: AppColors.borderSubtle));
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Row(children: [
          const Icon(Icons.warning_rounded, color: AppColors.neonRed),
          const SizedBox(width: 12),
          const Text('Borrar todos los datos'),
        ]),
        content: const Text('Esta acción eliminará TODOS tus movimientos, categorías, presupuestos y datos. Es irreversible.\n\n¿Estás seguro?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonRed),
            onPressed: () async {
              final dbHelper = ref.read(databaseHelperProvider);
              final db = await dbHelper.database;
              
              await db.delete('transactions');
              await db.delete('budgets');
              await db.delete('savings_contributions');
              await db.delete('savings_goals');
              await db.delete('investment_operations');
              await db.delete('investments');
              await db.delete('rules');
              
              ref.invalidate(recentTransactionsProvider);
              ref.invalidate(totalBalanceProvider);
              ref.invalidate(categoriesProvider);
              ref.invalidate(budgetsProvider);
              ref.invalidate(savingsGoalsProvider);
              ref.invalidate(investmentsProvider);
              ref.invalidate(investmentOperationsProvider);
              ref.invalidate(rulesProvider);
              
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Todos los datos han sido eliminados', style: TextStyle(color: Colors.white)),
                  backgroundColor: AppColors.neonRed,
                ));
              }
            },
            child: const Text('Borrar todo', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showChangePinDialog(BuildContext context, WidgetRef ref, {required bool isSetup}) {
    final pin1Ctrl = TextEditingController();
    final pin2Ctrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(isSetup ? 'Configurar PIN' : 'Cambiar PIN', style: const TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pin1Ctrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Nuevo PIN (4-6 dígitos)', counterText: ''),
            ),
            const SizedBox(height: AppSizes.md),
            TextField(
              controller: pin2Ctrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Confirmar PIN', counterText: ''),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPink.withOpacity(0.2)),
            onPressed: () async {
              final pin1 = pin1Ctrl.text.trim();
              final pin2 = pin2Ctrl.text.trim();
              if (pin1.length < 4) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('El PIN debe tener al menos 4 dígitos')));
                return;
              }
              if (pin1 != pin2) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Los PINs no coinciden')));
                return;
              }
              await ref.read(securityProvider.notifier).changePin(pin1);
              ref.invalidate(settingsProvider);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('PIN configurado correctamente', style: TextStyle(color: Colors.white)),
                  backgroundColor: AppColors.neonGreen,
                ));
              }
            },
            child: const Text('Guardar PIN', style: TextStyle(color: AppColors.neonPink)),
          ),
        ],
      ),
    );
  }

  void _showAuthPinDialog(BuildContext context, WidgetRef ref) {
    final TextEditingController pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Autenticación', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Introduce tu PIN',
            hintStyle: TextStyle(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyan.withOpacity(0.2)),
            onPressed: () {
              Navigator.pop(ctx);
              if (pinCtrl.text == '2019') {
                context.push('/dev'); // Abre el menú de desarrollador
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN Incorrecto')));
              }
            },
            child: const Text('Acceder', style: TextStyle(color: AppColors.neonCyan)),
          ),
        ],
      ),
    );
  }

  void _showProfileDialog(BuildContext context, WidgetRef ref, AuthState authState) {
    final nameCtrl = TextEditingController(text: authState.user?.displayName ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Perfil', style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (authState.user != null) ...[
              Text('Email: ${authState.user!.email.isEmpty ? 'No configurado' : authState.user!.email}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 6),
              Row(children: [
                Icon(
                  authState.user!.isOnlineAccount ? Icons.cloud_done_rounded : Icons.phone_android_rounded,
                  size: 14,
                  color: authState.user!.isOnlineAccount ? AppColors.neonCyan : AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  authState.user!.isOnlineAccount
                      ? 'Cuenta en servidor (${authState.user!.backendUrl ?? ''})'
                      : 'Cuenta local (solo en este dispositivo)',
                  style: TextStyle(
                    color: authState.user!.isOnlineAccount ? AppColors.neonCyan : AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ]),
              const SizedBox(height: AppSizes.md),
            ],
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Nombre visible'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isNotEmpty) {
                await ref.read(authProvider.notifier).updateDisplayName(nameCtrl.text);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _showPasswordDialog(BuildContext context, WidgetRef ref, AuthState authState) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          title: Text(
            authState.hasPassword ? 'Cambiar contraseña' : 'Añadir contraseña de inicio',
            style: const TextStyle(color: AppColors.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (authState.hasPassword)
                TextField(
                  controller: currentCtrl,
                  obscureText: true,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(labelText: 'Contraseña actual'),
                ),
              if (authState.hasPassword) const SizedBox(height: AppSizes.md),
              TextField(
                controller: newCtrl,
                obscureText: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Nueva contraseña (vacío para quitar)'),
              ),
              const SizedBox(height: AppSizes.md),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Confirmar contraseña'),
              ),
              if (error != null) ...[
                const SizedBox(height: AppSizes.sm),
                Text(error!, style: const TextStyle(color: AppColors.neonPink, fontSize: 13)),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted))),
            ElevatedButton(
              onPressed: () async {
                if (authState.hasPassword) {
                  final ok = await ref.read(authProvider.notifier).verifyPassword(currentCtrl.text);
                  if (!ok) {
                    setDialogState(() => error = 'Contraseña actual incorrecta');
                    return;
                  }
                }
                if (newCtrl.text.isNotEmpty && newCtrl.text != confirmCtrl.text) {
                  setDialogState(() => error = 'Las contraseñas no coinciden');
                  return;
                }
                await ref.read(authProvider.notifier).setPassword(newCtrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(newCtrl.text.isEmpty ? 'Contraseña eliminada' : 'Contraseña actualizada'),
                    backgroundColor: AppColors.neonGreen,
                  ));
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPickerDialog(
    BuildContext context,
    WidgetRef ref,
    String title,
    String settingKey,
    String current,
    List<String> options,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(title,
            style: const TextStyle(color: AppColors.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (_, i) {
              final opt = options[i];
              final isSelected = opt == current;
              return ListTile(
                title: Text(
                  opt,
                  style: TextStyle(
                    color: isSelected
                        ? AppColors.neonCyan
                        : AppColors.textPrimary,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
                trailing: isSelected
                    ? Icon(Icons.check_rounded,
                        color: AppColors.neonCyan, size: 20)
                    : null,
                onTap: () async {
                  await ref
                      .read(settingsRepositoryProvider)
                      .saveSetting(settingKey, opt);
                  ref.invalidate(settingsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$title: $opt'),
                        backgroundColor: AppColors.neonGreen,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  void _showThemePicker(BuildContext context, WidgetRef ref, AppThemeId currentId) {
    final premiumUnlocked = ref.read(premiumUnlockedProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXxl)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.9,
        builder: (_, sc) => Column(
          children: [
            const SizedBox(height: AppSizes.md),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderMedium,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSizes.md),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSizes.lg),
              child: Row(children: [
                Icon(Icons.palette_rounded, color: AppColors.textSecondary, size: 20),
                SizedBox(width: AppSizes.sm),
                Text('Seleccionar Tema',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: AppSizes.md),
            Expanded(
              child: ListView(
                controller: sc,
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                children: AppThemes.all.map((pair) {
                  final (id, colors) = pair;
                  final isSelected = id == currentId;
                  final isPremium = id.isPremium;
                  final isLocked = isPremium && !premiumUnlocked;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.sm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                      onTap: () async {
                        if (isLocked) {
                          Navigator.pop(ctx);
                          _showPremiumUnlockDialog(context, ref, id);
                          return;
                        }
                        await ref.read(selectedThemeIdProvider.notifier).setTheme(id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.accent.withOpacity(0.1)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                          border: Border.all(
                            color: isSelected
                                ? colors.accent
                                : isPremium
                                    ? colors.accent.withOpacity(0.35)
                                    : AppColors.borderSubtle,
                            width: isSelected || isPremium ? 2 : 1,
                          ),
                        ),
                        child: Row(children: [
                          Container(
                            width: 48, height: 48,
                            decoration: BoxDecoration(
                              gradient: colors.primaryGradient,
                              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                            ),
                            child: isLocked
                                ? const Icon(Icons.lock_rounded, color: Colors.white, size: 20)
                                : isSelected
                                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
                                    : null,
                          ),
                          const SizedBox(width: AppSizes.md),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Text(colors.displayName,
                                    style: TextStyle(
                                      color: isSelected ? colors.accent : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    )),
                                if (isPremium) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      gradient: colors.primaryGradient,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      isLocked ? '🔒 PREMIUM' : '✦ PREMIUM',
                                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ]),
                              const SizedBox(height: 4),
                              if (isLocked)
                                const Text('Introduce código para desbloquear',
                                    style: TextStyle(color: AppColors.textMuted, fontSize: 11))
                              else
                                Row(children: [
                                  _colorChip(colors.accent),
                                  const SizedBox(width: 4),
                                  _colorChip(colors.accentSecondary),
                                  const SizedBox(width: 4),
                                  _colorChip(colors.bgPrimary, border: true),
                                  const SizedBox(width: 4),
                                  _colorChip(colors.incomeColor),
                                  const SizedBox(width: 4),
                                  _colorChip(colors.expenseColor),
                                ]),
                            ]),
                          ),
                          if (isSelected)
                            Icon(Icons.radio_button_checked_rounded, color: colors.accent, size: 20)
                          else if (isLocked)
                            const Icon(Icons.lock_rounded, color: AppColors.textMuted, size: 20)
                          else
                            const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.textMuted, size: 20),
                        ]),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPremiumUnlockDialog(BuildContext context, WidgetRef ref, AppThemeId themeId) {
    final codeController = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.diamond_rounded, color: Color(0xFFBB86FC)),
            SizedBox(width: 8),
            Text('Desbloquear Obsidian Ultra'),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Este tema premium requiere un código de acceso especial.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: 'Código de acceso',
                  prefixIcon: const Icon(Icons.lock_open_rounded),
                  errorText: errorText,
                ),
                onChanged: (_) => setS(() => errorText = null),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final unlocked = await ref
                    .read(premiumUnlockedProvider.notifier)
                    .tryUnlock(codeController.text.trim());
                if (unlocked) {
                  await ref.read(selectedThemeIdProvider.notifier).setTheme(themeId);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✦ Tema Obsidian Ultra desbloqueado'),
                        backgroundColor: Color(0xFF7C4DFF),
                      ),
                    );
                  }
                } else {
                  setS(() => errorText = 'Código incorrecto');
                }
              },
              child: const Text('Desbloquear'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorChip(Color color, {bool border = false}) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: border ? Border.all(color: AppColors.borderMedium) : null,
        ),
      );

  void _showBackendUrlDialog(BuildContext context, WidgetRef ref, String? currentUrl) {
    final TextEditingController urlCtrl = TextEditingController(text: currentUrl ?? 'http://127.0.0.1:8080/api/sync');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Servidor de Sincronización', style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Introduce la IP o dominio de tu servidor Dart.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: AppSizes.md),
            TextField(
              controller: urlCtrl,
              keyboardType: TextInputType.url,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Ej. http://192.168.1.55:8080/api/sync',
                hintStyle: TextStyle(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonBlue.withOpacity(0.2)),
            onPressed: () async {
              Navigator.pop(ctx);
              final newUrl = urlCtrl.text.trim();
              if (newUrl.isNotEmpty) {
                await ref.read(settingsRepositoryProvider).saveSetting('backend_url', newUrl);
                ref.invalidate(settingsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('URL Actualizada')));
                }
              }
            },
            child: const Text('Guardar', style: TextStyle(color: AppColors.neonBlue)),
          ),
        ],
      ),
    );
  }
}
