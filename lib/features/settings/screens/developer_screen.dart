import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show debugPaintSizeEnabled;
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/transaction.dart';

// ─── Dev-only in-memory providers ────────────────────────────────────────────
final _devVerboseProvider = StateProvider<bool>((ref) => false);
final _devAnimationsProvider = StateProvider<bool>((ref) => true);
final _devUiOverlayProvider = StateProvider<bool>((ref) => false);
final _devLogsProvider = StateProvider<List<String>>((ref) => []);
final _devFlagsProvider = StateProvider<Map<String, bool>>(
  (ref) => {'experimental_ai': false, 'beta_charts': false, 'debug_routes': false},
);

final _dbVersionProvider = FutureProvider<String>((ref) async {
  if (kIsWeb) return 'Web (IndexedDB)';
  final db = await ref.read(databaseHelperProvider).database;
  final r = await db.rawQuery('PRAGMA user_version');
  final v = r.first['user_version'] ?? '?';
  return 'v$v';
});

void _log(WidgetRef ref, String msg) {
  final now = DateTime.now();
  final ts = '[${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}:'
      '${now.second.toString().padLeft(2, '0')}]';
  ref.read(_devLogsProvider.notifier).update((list) {
    final next = ['$ts $msg', ...list];
    return next.length > 500 ? next.sublist(0, 500) : next;
  });
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class DeveloperScreen extends ConsumerWidget {
  const DeveloperScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Modo Desarrollador'),
          actions: [
            IconButton(
              icon: const Icon(Icons.clear_all_rounded),
              tooltip: 'Limpiar logs',
              onPressed: () => ref.read(_devLogsProvider.notifier).state = [],
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Estado'),
              Tab(text: 'Datos'),
              Tab(text: 'Tests'),
              Tab(text: 'Notif.'),
              Tab(text: 'Flags'),
              Tab(text: 'Logs'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _StatusTab(),
            _DataTab(),
            _TestsTab(),
            _NotificationsAdminTab(),
            _FlagsTab(),
            _LogsTab(),
          ],
        ),
      ),
    );
  }
}

// ─── Status Tab ───────────────────────────────────────────────────────────────
class _StatusTab extends ConsumerWidget {
  const _StatusTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verbose = ref.watch(_devVerboseProvider);
    final animations = ref.watch(_devAnimationsProvider);
    final uiOverlay = ref.watch(_devUiOverlayProvider);

    int accCount = 0, catCount = 0, txCount = 0, ruleCount = 0;
    ref.watch(accountsProvider).whenData((a) => accCount = a.length);
    ref.watch(categoriesProvider).whenData((c) => catCount = c.length);
    ref.watch(recentTransactionsProvider).whenData((t) => txCount = t.length);
    ref.watch(rulesProvider).whenData((r) => ruleCount = r.length);

    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const NeonSectionHeader(title: 'ENTORNO', accentColor: AppColors.neonBlue),
        const SizedBox(height: AppSizes.sm),
        NeonCard(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kv('Versión App', '1.0.0+1'),
              _kv('Versión DB', ref.watch(_dbVersionProvider).whenOrNull(data: (v) => v) ?? '...'),
              _kv('Esquema', 'neon_finance_${ref.watch(_dbVersionProvider).whenOrNull(data: (v) => v) ?? '?'}'),
              _kv('Plataforma', kIsWeb ? 'Web (IndexedDB)' : Platform.operatingSystem),
              _kv('Build', kReleaseMode ? 'RELEASE' : kProfileMode ? 'PROFILE' : 'DEBUG'),
              _kv('Framework', 'Flutter + Material3 + Riverpod'),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const NeonSectionHeader(title: 'CONTADORES', accentColor: AppColors.neonPurple),
        const SizedBox(height: AppSizes.sm),
        NeonCard(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Column(children: [
            _kv('Cuentas', '$accCount'),
            _kv('Categorías', '$catCount'),
            _kv('Movimientos cargados', '$txCount'),
            _kv('Reglas automáticas', '$ruleCount'),
          ]),
        ),
        const SizedBox(height: AppSizes.md),
        const NeonSectionHeader(title: 'MODOS', accentColor: AppColors.neonCyan),
        const SizedBox(height: AppSizes.sm),
        _switch(context, Icons.volume_up_rounded, 'Modo Verbose', 'Logging detallado en consola',
            verbose, AppColors.neonCyan, (v) {
          ref.read(_devVerboseProvider.notifier).state = v;
          if (v) {
            debugPrint = (String? msg, {int? wrapWidth}) {
              if (msg != null) print('[VERBOSE] $msg');
            };
          } else {
            debugPrint = debugPrintSynchronously;
          }
          _log(ref, 'Verbose: ${v ? 'ON' : 'OFF'}');
        }),
        _switch(context, Icons.animation_rounded, 'Animar lento (x5)', 'Enlentece animaciones para depuración',
            !animations, AppColors.neonOrange, (v) {
          ref.read(_devAnimationsProvider.notifier).state = !v;
          timeDilation = v ? 5.0 : 1.0;
          _log(ref, 'timeDilation: ${v ? '5.0 (lento)' : '1.0 (normal)'}');
        }),
        _switch(context, Icons.grid_on_rounded, 'UI Debug Overlay', 'Muestra límites de widgets',
            uiOverlay, AppColors.neonPink, (v) {
          ref.read(_devUiOverlayProvider.notifier).state = v;
          debugPaintSizeEnabled = v;
          WidgetsBinding.instance.reassembleApplication();
          _log(ref, 'debugPaintSizeEnabled: $v');
        }),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text(v, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

// ─── Data Tab ─────────────────────────────────────────────────────────────────
class _DataTab extends ConsumerWidget {
  const _DataTab();

  static Transaction _tx(String type, double amount, String desc, String accountId,
      {String? merchant, String? importId}) {
    final now = DateTime.now();
    return Transaction(
      id: const Uuid().v4(),
      type: type,
      amount: amount,
      description: desc,
      merchant: merchant,
      accountId: accountId,
      date: now,
      importId: importId ?? 'dev_${now.millisecondsSinceEpoch}',
      importSource: 'DEV_TEST',
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const NeonSectionHeader(title: 'BASE DE DATOS', accentColor: AppColors.neonRed),
        const SizedBox(height: AppSizes.sm),
        _action(context, Icons.refresh_rounded, 'Invalidar Caché',
            'Recarga todos los providers', AppColors.neonBlue, () {
          for (final p in [
            recentTransactionsProvider, accountsProvider, categoriesProvider,
            budgetsProvider, savingsGoalsProvider, investmentsProvider,
            rulesProvider, settingsProvider,
          ]) {
            ref.invalidate(p);
          }
          _log(ref, 'Caché invalidada');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Caché invalidada')));
        }),
        _action(context, Icons.sync_rounded, 'Recalcular Presupuestos',
            'Recalcula el gasto real de los presupuestos del mes actual', AppColors.neonCyan, () async {
          final now = DateTime.now();
          await ref.read(budgetRepositoryProvider).recalculateBudgetsForMonth(now.month, now.year);
          ref.invalidate(budgetsProvider);
          _log(ref, 'Presupuestos recalculados: ${now.month}/${now.year}');
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Presupuestos recalculados ✓')));
        }),
        _action(context, Icons.settings_backup_restore_rounded, 'Reiniciar Preferencias',
            'Borra todas las configuraciones', AppColors.neonOrange,
            () => _confirm(context, 'Reiniciar Preferencias', '¿Borrar toda la configuración?',
                () async {
              final db = await ref.read(databaseHelperProvider).database;
              await db.delete('settings');
              ref.invalidate(settingsProvider);
              _log(ref, 'Preferencias reiniciadas');
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Preferencias eliminadas')));
            })),
        _action(context, Icons.rule_rounded, 'Borrar Reglas Automáticas',
            'Elimina todas las reglas de categorización', AppColors.neonPurple,
            () => _confirm(context, 'Borrar Reglas', '¿Eliminar todas las reglas?', () async {
              final db = await ref.read(databaseHelperProvider).database;
              await db.delete('rules');
              ref.invalidate(rulesProvider);
              _log(ref, 'Reglas eliminadas');
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reglas eliminadas')));
            })),
        const SizedBox(height: AppSizes.md),
        const NeonSectionHeader(title: 'DATOS DE PRUEBA', accentColor: AppColors.neonGreen),
        const SizedBox(height: AppSizes.sm),
        _action(context, Icons.science_rounded, 'Generar Datos de Prueba',
            'Inserta 12 movimientos ficticios', AppColors.neonGreen,
            () => _generateTestData(context, ref)),
        _action(context, Icons.delete_sweep_rounded, 'Borrar Datos de Prueba',
            'Elimina movimientos DEV_TEST', AppColors.neonPink,
            () => _deleteTestData(context, ref)),
        _action(context, Icons.trending_up_rounded, 'Simular Inversión',
            'Genera aportación y dividendo de broker', AppColors.neonGold,
            () => _simulateInvestment(context, ref)),
        const SizedBox(height: 80),
      ],
    );
  }

  Future<void> _generateTestData(BuildContext context, WidgetRef ref) async {
    final accounts = await ref.read(accountRepositoryProvider).getAllAccounts();
    if (accounts.isEmpty) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crea una cuenta primero')));
      return;
    }
    final aid = accounts.first.id;
    final importId = 'test_${DateTime.now().millisecondsSinceEpoch}';
    final txs = [
      _tx('income', 2800, 'Nómina TEST', aid, importId: importId),
      _tx('income', 150, 'Freelance TEST', aid, importId: importId),
      _tx('expense', 45, 'Supermercado TEST', aid, merchant: 'Mercadona', importId: importId),
      _tx('expense', 12.5, 'Gasolina TEST', aid, importId: importId),
      _tx('expense', 80, 'Electricidad TEST', aid, importId: importId),
      _tx('expense', 200, 'Alquiler TEST', aid, importId: importId),
      _tx('expense', 35, 'Restaurante TEST', aid, merchant: 'La Tagliatella', importId: importId),
      _tx('expense', 9.99, 'Netflix TEST', aid, importId: importId),
      _tx('expense', 55, 'Farmacia TEST', aid, importId: importId),
      _tx('expense', 120, 'Amazon TEST', aid, merchant: 'Amazon', importId: importId),
      _tx('income', 2800, 'Nómina Mes anterior TEST', aid, importId: importId),
      _tx('expense', 400, 'Gasto grande TEST', aid, importId: importId),
    ];
    await ref.read(transactionRepositoryProvider).insertMultipleTransactions(txs);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(monthlyStatsProvider);
    _log(ref, 'TEST: ${txs.length} movimientos generados ($importId)');
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${txs.length} movimientos TEST insertados')));
  }

  Future<void> _deleteTestData(BuildContext context, WidgetRef ref) async {
    final db = await ref.read(databaseHelperProvider).database;
    final n = await db.delete('transactions', where: "import_source = 'DEV_TEST'");
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(monthlyStatsProvider);
    _log(ref, 'TEST: $n movimientos de prueba eliminados');
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$n movimientos TEST eliminados')));
  }

  Future<void> _simulateInvestment(BuildContext context, WidgetRef ref) async {
    final accounts = await ref.read(accountRepositoryProvider).getAllAccounts();
    if (accounts.isEmpty) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crea una cuenta primero')));
      return;
    }
    final aid = accounts.first.id;
    final txs = [
      _tx('investment_buy', 500, 'Aportación MSCI World TEST', aid),
      _tx('dividend', 12.50, 'Dividendo VWCE TEST', aid),
    ];
    await ref.read(transactionRepositoryProvider).insertMultipleTransactions(txs);
    ref.invalidate(recentTransactionsProvider);
    _log(ref, 'INV SIM: ${txs.length} operaciones simuladas');
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Inversión simulada insertada')));
  }

  void _confirm(BuildContext context, String title, String msg, Future<void> Function() action) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(title, style: const TextStyle(color: AppColors.textPrimary)),
        content: Text(msg, style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonRed),
            onPressed: () { Navigator.pop(ctx); action(); },
            child: const Text('Confirmar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ─── Tests Tab ────────────────────────────────────────────────────────────────
class _TestsTab extends ConsumerWidget {
  const _TestsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [

        const NeonSectionHeader(title: 'ALMACENAMIENTO', accentColor: AppColors.neonGreen),
        const SizedBox(height: AppSizes.sm),
        _action(context, Icons.storage_rounded, 'Test Base de Datos',
            'Verifica que la BD responde', AppColors.neonGreen, () async {
          try {
            final db = await ref.read(databaseHelperProvider).database;
            final r = await db.rawQuery('SELECT COUNT(*) as c FROM transactions WHERE is_deleted=0');
            final n = r.first['c'];
            _log(ref, 'DB OK: $n transacciones activas');
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('BD OK: $n transacciones')));
          } catch (e) {
            _log(ref, 'DB ERROR: $e');
          }
        }),
        _action(context, Icons.folder_open_rounded, 'Ver Path BD',
            'Ruta del archivo de base de datos', AppColors.neonBlue, () async {
          if (kIsWeb) {
            _log(ref, 'DB PATH: IndexedDB (Web)');
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Web: IndexedDB')));
            return;
          }
          try {
            final dir = await getDatabasesPath();
            final path = '$dir/neon_finance.db';
            _log(ref, 'DB PATH: $path');
            if (context.mounted) showDialog(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: AppColors.surfaceElevated,
                title: const Text('Ruta BD', style: TextStyle(color: AppColors.textPrimary)),
                content: SelectableText(path, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
              ),
            );
          } catch (e) {
            _log(ref, 'DB PATH ERROR: $e');
          }
        }),
        const SizedBox(height: AppSizes.md),
        const NeonSectionHeader(title: 'CATEGORIZACIÓN', accentColor: AppColors.neonOrange),
        const SizedBox(height: AppSizes.sm),
        _action(context, Icons.category_rounded, 'Test Motor de Reglas',
            'Analiza últimas 20 transacciones', AppColors.neonOrange, () async {
          final rules = await ref.read(ruleRepositoryProvider).getAllRules();
          final txs = await ref.read(transactionRepositoryProvider).getAllTransactions(limit: 20);
          final uncategorized = txs.where((t) => t.categoryId == null).length;
          _log(ref, 'CAT: ${rules.length} reglas — $uncategorized/${txs.length} sin categoría');
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${rules.length} reglas / $uncategorized sin categoría')));
        }),
        const SizedBox(height: AppSizes.md),
        const NeonSectionHeader(title: 'DASHBOARD', accentColor: AppColors.neonCyan),
        const SizedBox(height: AppSizes.sm),
        _action(context, Icons.dashboard_rounded, 'Validar Stats del Mes',
            'Comprueba consistencia ingresos/gastos', AppColors.neonCyan, () async {
          final stats = await ref.read(monthlyStatsProvider.future);
          _log(ref, 'STATS: ingresos=${stats.income.toStringAsFixed(2)} gastos=${stats.expenses.toStringAsFixed(2)}');
          if (context.mounted) showDialog(
            context: context,
            builder: (_) => AlertDialog(
              backgroundColor: AppColors.surfaceElevated,
              title: const Text('Stats del Mes', style: TextStyle(color: AppColors.textPrimary)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _kv2('Ingresos', '${stats.income.toStringAsFixed(2)} €', AppColors.neonGreen),
                  _kv2('Gastos', '${stats.expenses.toStringAsFixed(2)} €', AppColors.neonPink),
                  _kv2('Balance', '${(stats.income - stats.expenses).toStringAsFixed(2)} €',
                      stats.income >= stats.expenses ? AppColors.neonGreen : AppColors.neonPink),
                ],
              ),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
            ),
          );
        }),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _kv2(String k, String v, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(color: AppColors.textSecondary)),
          Text(v, style: TextStyle(color: c, fontWeight: FontWeight.w700)),
        ]),
      );
}

// ─── Notifications Admin Tab ─────────────────────────────────────────────────
class _NotificationsAdminTab extends ConsumerStatefulWidget {
  const _NotificationsAdminTab();

  @override
  ConsumerState<_NotificationsAdminTab> createState() =>
      _NotificationsAdminTabState();
}

class _NotificationsAdminTabState
    extends ConsumerState<_NotificationsAdminTab> {
  final _titleCtrl = TextEditingController(text: 'Aviso EvilFinance');
  final _bodyCtrl = TextEditingController(text: 'Mensaje de prueba desde el panel Admin');
  final _payloadCtrl = TextEditingController();
  String _backendUrl = 'http://127.0.0.1:8080';
  bool _sending = false;
  String? _lastResult;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _payloadCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendBroadcast() async {
    if (_sending) return;
    setState(() { _sending = true; _lastResult = null; });
    try {
      final resp = await http.post(
        Uri.parse('$_backendUrl/api/admin/broadcast'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': _titleCtrl.text,
          'body': _bodyCtrl.text,
          if (_payloadCtrl.text.isNotEmpty) 'payload': _payloadCtrl.text,
        }),
      ).timeout(const Duration(seconds: 5));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        setState(() => _lastResult = '✅ Enviado al backend (id: ${data['id'] ?? '?'})');
        _log(ref, 'Admin broadcast enviado: "${_titleCtrl.text}"');
      } else {
        setState(() => _lastResult = '❌ HTTP ${resp.statusCode}: ${resp.body}');
      }
    } catch (e) {
      setState(() => _lastResult = '❌ Error: $e');
    } finally {
      setState(() => _sending = false);
    }
  }

  Future<void> _sendLocal() async {
    await LocalNotificationService.showNotification(
      id: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
      title: _titleCtrl.text,
      body: _bodyCtrl.text,
      payload: _payloadCtrl.text.isNotEmpty ? _payloadCtrl.text : null,
    );
    setState(() => _lastResult = '✅ Notificación local enviada');
    _log(ref, 'Notificación local: "${_titleCtrl.text}"');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const NeonSectionHeader(
            title: 'NOTIFICACIONES ADMIN', accentColor: AppColors.neonPink),
        const SizedBox(height: AppSizes.sm),
        NeonCard(
          glowColor: AppColors.neonPink,
          padding: const EdgeInsets.all(AppSizes.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Backend URL',
                  style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              TextField(
                controller: TextEditingController(text: _backendUrl),
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration: const InputDecoration(
                  isDense: true,
                  prefixIcon: Icon(Icons.link_rounded, size: 16),
                ),
                onChanged: (v) => _backendUrl = v,
              ),
              const SizedBox(height: AppSizes.md),
              Text('Título', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              TextField(
                controller: _titleCtrl,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration:
                    const InputDecoration(isDense: true, hintText: 'Título'),
              ),
              const SizedBox(height: AppSizes.md),
              Text('Cuerpo', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              TextField(
                controller: _bodyCtrl,
                minLines: 2,
                maxLines: 4,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration:
                    const InputDecoration(isDense: true, hintText: 'Mensaje'),
              ),
              const SizedBox(height: AppSizes.md),
              Text('Payload (opcional)',
                  style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              TextField(
                controller: _payloadCtrl,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration: const InputDecoration(
                    isDense: true, hintText: '{"screen": "/reports"}'),
              ),
              const SizedBox(height: AppSizes.xl),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: _sending
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Broadcast → Backend'),
                    onPressed: _sending ? null : _sendBroadcast,
                  ),
                ),
                const SizedBox(width: AppSizes.sm),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.notifications_active_rounded,
                        size: 16),
                    label: const Text('Local ahora'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonPink.withOpacity(0.2)),
                    onPressed: _sendLocal,
                  ),
                ),
              ]),
              if (_lastResult != null) ...[
                const SizedBox(height: AppSizes.sm),
                Container(
                  padding: const EdgeInsets.all(AppSizes.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius:
                        BorderRadius.circular(AppSizes.radiusSm),
                  ),
                  child: Text(_lastResult!,
                      style: TextStyle(
                          color: _lastResult!.startsWith('✅')
                              ? AppColors.neonGreen
                              : AppColors.neonPink,
                          fontSize: 12)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        const NeonSectionHeader(
            title: 'NOTIFICACIONES RÁPIDAS', accentColor: AppColors.neonCyan),
        const SizedBox(height: AppSizes.sm),
        _notifButton(
          context,
          'Test básico',
          Icons.check_circle_outline_rounded,
          AppColors.neonGreen,
          () async {
            await LocalNotificationService.showTestNotification();
            _log(ref, 'Test notification sent');
          },
        ),
        const SizedBox(height: AppSizes.sm),
        _notifButton(
          context,
          'Solicitar permiso',
          Icons.notifications_active_rounded,
          AppColors.neonCyan,
          () async {
            final granted = await LocalNotificationService.requestPermissions();
            _log(ref, 'Permiso notificaciones: ${granted ? 'CONCEDIDO' : 'DENEGADO'}');
          },
        ),
        const SizedBox(height: AppSizes.sm),
        _notifButton(
          context,
          'Alerta presupuesto',
          Icons.warning_amber_rounded,
          AppColors.neonOrange,
          () async {
            await LocalNotificationService.showBudgetAlert(
              budgetName: 'Alimentación',
              spent: 180,
              limit: 200,
              thresholdPct: 0.8,
            );
            _log(ref, 'Budget alert sent');
          },
        ),
        const SizedBox(height: AppSizes.sm),
        _notifButton(
          context,
          'Alerta objetivo ahorro',
          Icons.savings_rounded,
          AppColors.neonPurple,
          () async {
            await LocalNotificationService.showSavingsAlert(
              goalName: 'Vacaciones',
              current: 750,
              target: 1000,
            );
            _log(ref, 'Savings alert sent');
          },
        ),
        const SizedBox(height: AppSizes.sm),
        _notifButton(
          context,
          'Resumen mensual',
          Icons.bar_chart_rounded,
          AppColors.neonBlue,
          () async {
            await LocalNotificationService.showMonthlySummary(
              income: 2500,
              expenses: 1800,
            );
            _log(ref, 'Monthly summary sent');
          },
        ),
      ],
    );
  }

  Widget _notifButton(BuildContext context, String label, IconData icon,
      Color color, VoidCallback onPressed) {
    return NeonCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
      onTap: onPressed,
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: AppSizes.md),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const Spacer(),
        const Icon(Icons.play_arrow_rounded, color: AppColors.textMuted, size: 18),
      ]),
    );
  }
}


// ─── Flags Tab ────────────────────────────────────────────────────────────────
class _FlagsTab extends ConsumerWidget {
  const _FlagsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(_devFlagsProvider);
    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const NeonSectionHeader(title: 'FLAGS EXPERIMENTALES', accentColor: AppColors.neonPurple),
        const SizedBox(height: AppSizes.sm),
        const Padding(
          padding: EdgeInsets.only(bottom: AppSizes.md),
          child: Text(
            'Activan funciones en desarrollo. Pueden ser inestables.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
        _flagTile(ref, flags, 'experimental_ai', Icons.psychology_rounded,
            'Motor IA Categorización', 'Motor híbrido local para sugerir categorías', AppColors.neonCyan),
        _flagTile(ref, flags, 'beta_charts', Icons.bar_chart_rounded,
            'Gráficas Beta', 'Gráficas adicionales en informes', AppColors.neonBlue),
        _flagTile(ref, flags, 'debug_routes', Icons.route_rounded,
            'Debug de Rutas', 'Información de navegación en consola', AppColors.neonOrange),
        const SizedBox(height: AppSizes.md),
        const NeonSectionHeader(title: 'ONBOARDING', accentColor: AppColors.neonGreen),
        const SizedBox(height: AppSizes.sm),
        _action(context, Icons.restart_alt_rounded, 'Resetear Onboarding',
            'Marca el onboarding como no completado', AppColors.neonGreen, () async {
          final db = await ref.read(databaseHelperProvider).database;
          await db.delete('settings', where: "key = 'onboarding_complete'");
          ref.invalidate(settingsProvider);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Onboarding reseteado — reinicia la app')));
        }),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _flagTile(WidgetRef ref, Map<String, bool> flags, String key, IconData icon,
      String title, String subtitle, Color color) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: Switch(
        value: flags[key] ?? false,
        onChanged: (v) => ref.read(_devFlagsProvider.notifier).update((m) => {...m, key: v}),
      ),
    );
  }
}

// ─── Logs Tab ─────────────────────────────────────────────────────────────────
class _LogsTab extends ConsumerWidget {
  const _LogsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(_devLogsProvider);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
          color: AppColors.backgroundSecondary,
          child: Row(children: [
            Text('${logs.length} entradas', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const Spacer(),
            TextButton.icon(
              onPressed: () => ref.read(_devLogsProvider.notifier).state = [],
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('Limpiar', style: TextStyle(fontSize: 12)),
            ),
            if (!kIsWeb)
              TextButton.icon(
                onPressed: () => _export(context, logs),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Exportar', style: TextStyle(fontSize: 12)),
              ),
          ]),
        ),
        Expanded(
          child: logs.isEmpty
              ? const Center(child: Text('Sin logs', style: TextStyle(color: AppColors.textMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSizes.sm),
                  itemCount: logs.length,
                  itemBuilder: (_, i) {
                    final e = logs[i];
                    Color c = AppColors.textSecondary;
                    if (e.contains('ERROR')) c = AppColors.neonPink;
                    if (e.contains('TEST') || e.contains('SIM') || e.contains('INV')) c = AppColors.neonGreen;
                    if (e.contains('PUSH')) c = AppColors.neonPurple;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(e, style: TextStyle(color: c, fontSize: 11, fontFamily: 'monospace')),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, List<String> logs) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/ef_logs_${DateTime.now().millisecondsSinceEpoch}.txt');
      await f.writeAsString(logs.reversed.join('\n'));
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exportado: ${f.path}')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')));
    }
  }
}

// ─── Shared widget helpers ────────────────────────────────────────────────────
Widget _action(BuildContext context, IconData icon, String title, String subtitle,
    Color color, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(bottom: AppSizes.sm),
    child: NeonCard(
      glowColor: color,
      padding: const EdgeInsets.all(AppSizes.md),
      onTap: onTap,
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
            Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 18),
      ]),
    ),
  );
}

Widget _switch(BuildContext context, IconData icon, String title, String subtitle,
    bool value, Color color, ValueChanged<bool> onChanged) {
  return ListTile(
    leading: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: color, size: 20),
    ),
    title: Text(title),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    trailing: Switch(value: value, onChanged: onChanged),
  );
}
