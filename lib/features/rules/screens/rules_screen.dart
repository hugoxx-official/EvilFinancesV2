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

class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(rulesProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Reglas Automáticas'),
        actions: [IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddRule(context, ref, categoriesAsync))],
      ),
      body: rulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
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
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Categorización automática', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text('Las reglas categorizan automáticamente tus movimientos según condiciones que definas.', style: Theme.of(context).textTheme.bodySmall),
                  ])),
                ]),
              ),

              if (activeRules.isEmpty && inactiveRules.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: NeonEmptyState(icon: Icons.auto_awesome_rounded, title: 'Sin reglas', subtitle: 'Crea tu primera regla automática'),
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

  Widget _buildRuleTile(BuildContext context, WidgetRef ref, AutoRule r, AsyncValue categoriesAsync) {
    // Resolve category name from actionValue (category_id)
    String categoryName = r.actionValue;
    categoriesAsync.whenData((categories) {
      final cat = (categories as List<Category>).where((c) => c.id == r.actionValue).firstOrNull;
      if (cat != null) categoryName = cat.name;
    });

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.neonCyan.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.auto_awesome_rounded, color: AppColors.neonCyan, size: 20),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 2),
          Wrap(spacing: 4, children: [
            _chip('Si contiene "${r.conditionValue}"', AppColors.neonBlue),
            const Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textMuted),
            _chip(categoryName, AppColors.neonGreen),
          ]),
          const SizedBox(height: 4),
          Text('Aplicada ${r.timesApplied} veces', style: Theme.of(context).textTheme.labelSmall),
        ])),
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
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'delete', child: Text('Eliminar', style: TextStyle(color: AppColors.neonRed))),
          ],
        ),
      ]),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w500)),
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: AppSizes.xl),
              Text('Nueva Regla', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSizes.xl),
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre de la regla', prefixIcon: Icon(Icons.label_rounded))),
              const SizedBox(height: AppSizes.lg),
              Text('Condición', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: AppSizes.sm),
              TextField(controller: conditionController, decoration: const InputDecoration(labelText: 'Si la descripción contiene...', prefixIcon: Icon(Icons.search_rounded))),
              const SizedBox(height: AppSizes.lg),
              Text('Asignar a categoría', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: AppSizes.sm),
              categoriesAsync.when(
                loading: () => const CircularProgressIndicator(),
                error: (_, __) => const Text('Error'),
                data: (categories) {
                  return Wrap(
                    spacing: 8, runSpacing: 8,
                    children: (categories as List<Category>).where((c) => c.type == 'expense').map((cat) {
                      final isSelected = selectedCategoryId == cat.id;
                      final catColor = ColorMapper.getColor(cat.color, fallback: AppColors.neonCyan);
                      return GestureDetector(
                        onTap: () => setModalState(() {
                          selectedCategoryId = cat.id;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? catColor.withOpacity(0.15) : AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isSelected ? catColor : AppColors.borderSubtle),
                          ),
                          child: Text(cat.name, style: TextStyle(color: isSelected ? catColor : AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: AppSizes.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isEmpty || conditionController.text.isEmpty || selectedCategoryId == null) return;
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
                  },
                  child: const Text('Crear regla'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }
}
