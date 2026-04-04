import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/repositories/rule_repository.dart';
import '../../../data/models/category.dart';
import '../../../data/models/transaction.dart' as txmodel;

class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(rulesProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: const Text('Reglas Automáticas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.playlist_play_rounded),
            tooltip: 'Aplicar todas las reglas a movimientos existentes',
            onPressed: () => _applyAllRules(context, ref, null),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddRule(context, ref, categoriesAsync),
          ),
        ],
      ),
      body: rulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (rules) {
          final activeRules = rules.where((r) => r.isActive).toList();
          final inactiveRules = rules.where((r) => !r.isActive).toList();

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              // Info card
              NeonCard(
                glowColor: AppColors.neonPurple,
                padding: const EdgeInsets.all(AppSizes.lg),
                child: Row(children: [
                  Icon(Icons.auto_awesome_rounded, color: AppColors.neonPurple, size: 24),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Categorización automática', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        'Las reglas categorizan automáticamente tus movimientos. '
                        'Pulsa ▶ para aplicar todas las reglas activas a movimientos existentes.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: AppSizes.md),

              // Bulk apply button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.playlist_play_rounded, size: 18),
                  label: const Text('Aplicar todas las reglas a movimientos existentes'),
                  onPressed: () => _applyAllRules(context, ref, null),
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.all_inclusive_rounded, size: 18),
                  label: const Text('Re-categorizar TODOS (incluso ya categorizados)'),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.neonOrange),
                  onPressed: () => _applyAllRules(context, ref, null, onlyUncategorized: false),
                ),
              ),

              if (activeRules.isEmpty && inactiveRules.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: NeonEmptyState(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Sin reglas',
                    subtitle: 'Crea tu primera regla automática',
                  ),
                ),

              if (activeRules.isNotEmpty) ...[
                const NeonSectionHeader(title: 'Reglas Activas', accentColor: AppColors.neonCyan),
                ...activeRules.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildRuleTile(context, ref, r, categoriesAsync),
                )),
              ],

              if (inactiveRules.isNotEmpty) ...[
                const NeonSectionHeader(title: 'Desactivadas', accentColor: AppColors.textMuted),
                ...inactiveRules.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildRuleTile(context, ref, r, categoriesAsync),
                )),
              ],

              const SizedBox(height: 100),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRuleTile(
    BuildContext context,
    WidgetRef ref,
    AutoRule r,
    AsyncValue categoriesAsync,
  ) {
    String categoryName = r.actionValue;
    categoriesAsync.whenData((categories) {
      final _mc = (categories as List<Category>).where((c) => c.id == r.actionValue).toList();
      final cat = _mc.isNotEmpty ? _mc.first : null;
      if (cat != null) categoryName = cat.name;
    });

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.neonCyan.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.auto_awesome_rounded, color: AppColors.neonCyan, size: 20),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 2),
            Wrap(spacing: 4, children: [
              _chip('"${r.conditionValue}"', AppColors.neonBlue),
              const Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textMuted),
              _chip(categoryName, AppColors.neonGreen),
            ]),
            const SizedBox(height: 4),
            Text('Aplicada ${r.timesApplied} veces',
                style: Theme.of(context).textTheme.labelSmall),
          ]),
        ),
        Switch(
          value: r.isActive,
          onChanged: (val) async {
            final updated = r.copyWith(isActive: val);
            await ref.read(ruleRepositoryProvider).updateRule(updated);
            ref.invalidate(rulesProvider);
          },
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted, size: 20),
          onSelected: (val) async {
            if (val == 'delete') {
              await ref.read(ruleRepositoryProvider).deleteRule(r.id);
              ref.invalidate(rulesProvider);
            } else if (val == 'apply_one') {
              _applyAllRules(context, ref, r.id);
            } else if (val == 'apply_one_all') {
              _applyAllRules(context, ref, r.id, onlyUncategorized: false);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'apply_one',
              child: Row(children: [
                Icon(Icons.playlist_play_rounded, size: 16),
                SizedBox(width: 8),
                Text('Aplicar a sin categoría'),
              ]),
            ),
            const PopupMenuItem(
              value: 'apply_one_all',
              child: Row(children: [
                Icon(Icons.all_inclusive_rounded, size: 16),
                SizedBox(width: 8),
                Text('Aplicar a todos'),
              ]),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Eliminar', style: TextStyle(color: AppColors.neonRed)),
            ),
          ],
        ),
      ]),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w500)),
    );
  }

  Future<void> _applyAllRules(
    BuildContext context,
    WidgetRef ref,
    String? specificRuleId, {
    bool onlyUncategorized = true,
  }) async {
    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        title: Row(children: [
          Icon(Icons.playlist_play_rounded, color: AppColors.neonCyan),
          SizedBox(width: 8),
          Text('Aplicando reglas...'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Procesando movimientos...', style: TextStyle(color: AppColors.textSecondary)),
            SizedBox(height: 16),
            LinearProgressIndicator(color: AppColors.neonCyan),
          ],
        ),
      ),
    );

    try {
      final ruleRepo = ref.read(ruleRepositoryProvider);
      final txRepo = ref.read(transactionRepositoryProvider);

      // Load active rules
      final allRules = await ruleRepo.getAllRules();
      final rulesToApply = specificRuleId != null
          ? allRules.where((r) => r.id == specificRuleId && r.isActive).toList()
          : allRules.where((r) => r.isActive).toList();

      if (rulesToApply.isEmpty) {
        if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No hay reglas activas para aplicar')),
          );
        }
        return;
      }

      // Load transactions via the repository — works correctly on web (in-memory) and native (SQLite)
      final List<txmodel.Transaction> allTxs = await txRepo.getAllTransactions();
      final txsToProcess = onlyUncategorized
          ? allTxs.where((tx) => tx.categoryId == null || tx.categoryId!.isEmpty).toList()
          : List<txmodel.Transaction>.from(allTxs);

      int updated = 0;
      int skipped = 0;
      final Map<String, int> rulesApplied = {};

      for (final tx in txsToProcess) {
        String? matchedCategoryId;
        String? matchedRuleId;

        for (final rule in rulesToApply) {
          if (rule.matches(tx.description ?? '')) {
            matchedCategoryId = rule.actionValue;
            matchedRuleId = rule.id;
            break; // first matching rule wins
          }
        }

        if (matchedCategoryId != null && matchedRuleId != null) {
          // Update via repository — handles web in-memory + native SQLite
          await txRepo.updateTransaction(tx.copyWith(categoryId: matchedCategoryId));
          await ruleRepo.incrementApplied(matchedRuleId);
          rulesApplied[matchedRuleId] = (rulesApplied[matchedRuleId] ?? 0) + 1;
          updated++;
        } else {
          skipped++;
        }
      }

      // Refresh UI
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(allTransactionsProvider);
      ref.invalidate(rulesProvider);
      ref.invalidate(monthlyStatsProvider);

      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) {
        _showResultDialog(
          context,
          ApplyRulesResult(updated: updated, skipped: skipped, rulesApplied: rulesApplied),
          specificRuleId != null,
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.neonRed),
        );
      }
    }
  }

  void _showResultDialog(BuildContext context, ApplyRulesResult result, bool isSingleRule) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(
            result.updated > 0 ? Icons.check_circle_rounded : Icons.info_rounded,
            color: result.updated > 0 ? AppColors.neonGreen : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          const Text('Resultado'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _resultRow('Movimientos actualizados', result.updated.toString(), AppColors.neonGreen),
            _resultRow('Sin coincidencia (omitidos)', result.skipped.toString(), AppColors.textMuted),
            _resultRow('Total procesados', result.total.toString(), AppColors.textSecondary),
            if (result.rulesApplied.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Reglas aplicadas:', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ...result.rulesApplied.entries.map((e) =>
                  Text('  • Regla: ${e.value} movimientos',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11))),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value,
              style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  void _showAddRule(BuildContext context, WidgetRef ref, AsyncValue categoriesAsync) {
    final nameController = TextEditingController();
    final conditionController = TextEditingController();
    String? selectedCategoryId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.xl),
                Text('Nueva Regla', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: AppSizes.xl),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la regla',
                    prefixIcon: Icon(Icons.label_rounded),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Text('Condición', style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: AppSizes.sm),
                TextField(
                  controller: conditionController,
                  decoration: const InputDecoration(
                    labelText: 'Si la descripción contiene...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Text('Asignar a categoría', style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: AppSizes.sm),
                categoriesAsync.when(
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const Text('Error'),
                  data: (categories) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: (categories as List<Category>).map((cat) {
                      final isSelected = selectedCategoryId == cat.id;
                      final catColor = ColorMapper.getColor(cat.color,
                          fallback: AppColors.neonCyan);
                      return GestureDetector(
                        onTap: () => setModalState(() => selectedCategoryId = cat.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? catColor.withOpacity(0.15)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? catColor : AppColors.borderSubtle,
                            ),
                          ),
                          child: Text(
                            cat.name,
                            style: TextStyle(
                              color: isSelected ? catColor : AppColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSizes.xxl),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameController.text.isEmpty ||
                          conditionController.text.isEmpty ||
                          selectedCategoryId == null) return;
                      final rule = AutoRule(
                        id: const Uuid().v4(),
                        name: nameController.text.trim(),
                        conditionValue: conditionController.text.trim().toLowerCase(),
                        actionValue: selectedCategoryId!,
                        createdAt: DateTime.now(),
                        updatedAt: DateTime.now(),
                      );
                      await ref.read(ruleRepositoryProvider).insertRule(rule);
                      ref.invalidate(rulesProvider);
                      if (context.mounted) Navigator.pop(context);

                      // Offer to apply immediately
                      if (context.mounted) {
                        final apply = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('¿Aplicar ahora?'),
                            content: Text(
                              '¿Quieres aplicar la regla "${rule.name}" a los movimientos existentes sin categoría?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('No'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Sí, aplicar'),
                              ),
                            ],
                          ),
                        );
                        if (apply == true && context.mounted) {
                          _applyAllRules(context, ref, rule.id);
                        }
                      }
                    },
                    child: const Text('Crear regla'),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
