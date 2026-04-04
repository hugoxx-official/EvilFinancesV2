import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/models/category.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  static const _monthNames = ['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedBudgetMonthProvider);
    final budgetsAsync = ref.watch(budgetsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Presupuestos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            tooltip: 'Copiar mes anterior',
            onPressed: () => _copyPreviousMonth(context, ref, selectedMonth),
          ),
          IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddBudget(context, ref, selectedMonth, categoriesAsync)),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          _buildMonthSelector(context, ref, selectedMonth),
          const SizedBox(height: AppSizes.lg),
          budgetsAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.neonCyan))),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (budgets) {
              if (budgets.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: NeonEmptyState(
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'Sin presupuestos',
                    subtitle: 'Crea tu primer presupuesto para ${_monthNames[selectedMonth.month - 1]}',
                  ),
                );
              }
              final totalBudget = budgets.fold(0.0, (s, b) => s + b.amount);
              final totalSpent = budgets.fold(0.0, (s, b) => s + b.spent);
              return Column(children: [
                _buildGlobalBudget(context, totalBudget, totalSpent),
                const NeonSectionHeader(title: 'Por Categoría', accentColor: AppColors.neonOrange),
                ...budgets.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildBudgetItem(context, ref, b, categoriesAsync),
                )),
              ]);
            },
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(BuildContext context, WidgetRef ref, DateTime selected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMd), border: Border.all(color: AppColors.borderSubtle)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
          onPressed: () {
            final prev = DateTime(selected.year, selected.month - 1);
            ref.read(selectedBudgetMonthProvider.notifier).state = prev;
          },
        ),
        Text('${_monthNames[selected.month - 1]} ${selected.year}', style: Theme.of(context).textTheme.titleMedium),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          onPressed: () {
            final next = DateTime(selected.year, selected.month + 1);
            ref.read(selectedBudgetMonthProvider.notifier).state = next;
          },
        ),
      ]),
    );
  }

  Widget _buildGlobalBudget(BuildContext context, double totalBudget, double totalSpent) {
    final progress = totalBudget > 0 ? (totalSpent / totalBudget).clamp(0.0, 1.5) : 0.0;
    final remaining = totalBudget - totalSpent;
    final progressColor = progress >= 0.9 ? AppColors.neonRed : progress >= 0.7 ? AppColors.neonOrange : AppColors.neonCyan;

    return NeonCard(
      glowColor: progressColor,
      showAccentBar: true,
      padding: const EdgeInsets.all(AppSizes.xxl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Presupuesto Global', style: Theme.of(context).textTheme.titleMedium),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: progressColor.withOpacity(0.1), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
            child: Text('${(progress * 100).toInt()}%', style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w600, color: progressColor)),
          ),
        ]),
        const SizedBox(height: AppSizes.md),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _budgetStat(context, 'Gastado', '${totalSpent.toStringAsFixed(0)} €', AppColors.neonPink),
          _budgetStat(context, 'Presupuesto', '${totalBudget.toStringAsFixed(0)} €', AppColors.textSecondary),
          _budgetStat(context, 'Restante', '${remaining.toStringAsFixed(0)} €', remaining >= 0 ? AppColors.neonGreen : AppColors.neonRed),
        ]),
        const SizedBox(height: AppSizes.md),
        NeonProgressBar(progress: progress, color: progressColor, height: 8),
      ]),
    );
  }

  Widget _budgetStat(BuildContext context, String label, String value, Color color) {
    return Column(children: [
      Text(value, style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
      const SizedBox(height: 2),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ]);
  }

  Widget _buildBudgetItem(BuildContext context, WidgetRef ref, Budget b, AsyncValue categoriesAsync) {
    // Try to find category info for icon/color
    IconData icon = Icons.account_balance_wallet_rounded;
    Color color = AppColors.neonCyan;

    categoriesAsync.whenData((categories) {
      if (b.categoryId != null) {
        final _m = (categories as List<Category>).where((c) => c.id == b.categoryId).toList();
        final cat = _m.isNotEmpty ? _m.first : null;
        if (cat != null) {
          icon = IconMapper.getIcon(cat.icon);
          color = ColorMapper.getColor(cat.color, fallback: AppColors.neonCyan);
        }
      }
    });

    final progress = b.progress;
    final barColor = progress >= 0.9 ? AppColors.warning : color;

    return NeonCard(
      glowColor: color,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Column(children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: AppSizes.md),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.name ?? 'Presupuesto', style: Theme.of(context).textTheme.titleSmall),
            Text('${b.spent.toStringAsFixed(0)} € / ${b.amount.toStringAsFixed(0)} €', style: Theme.of(context).textTheme.bodySmall),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (b.isRecurring)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Tooltip(
                    message: 'Presupuesto mensual recurrente',
                    child: Icon(Icons.repeat_rounded, size: 13, color: AppColors.neonCyan.withOpacity(0.8)),
                  ),
                ),
              Text('${(progress * 100).toInt()}%', style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w600, color: barColor)),
            ]),
            Text('${b.remaining.toStringAsFixed(0)} € libre', style: Theme.of(context).textTheme.labelSmall),
          ]),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted, size: 20),
            onSelected: (val) async {
              if (val == 'delete') {
                await ref.read(budgetRepositoryProvider).deleteBudget(b.id);
                ref.invalidate(budgetsProvider);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'delete', child: Text('Eliminar', style: TextStyle(color: AppColors.neonRed))),
            ],
          ),
        ]),
        const SizedBox(height: AppSizes.sm),
        NeonProgressBar(progress: progress, color: barColor, height: 5),
      ]),
    );
  }

  void _showAddBudget(BuildContext context, WidgetRef ref, DateTime selectedMonth, AsyncValue categoriesAsync) {
    final amountController = TextEditingController();
    String? selectedCategoryId;
    String budgetName = '';
    bool isRecurring = false;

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
              Text('Nuevo Presupuesto', style: Theme.of(context).textTheme.headlineSmall),
              Text(isRecurring ? 'Se repetirá cada mes' : '${_monthNames[selectedMonth.month - 1]} ${selectedMonth.year}', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: AppSizes.xl),

              // Category selector
              Text('Categoría', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: AppSizes.sm),
              categoriesAsync.when(
                loading: () => const CircularProgressIndicator(),
                error: (_, __) => const Text('Error cargando categorías'),
                data: (categories) {
                  final expenseCats = (categories as List<Category>).where((c) => c.type == 'expense').toList();
                  return Wrap(
                    spacing: 8, runSpacing: 8,
                    children: expenseCats.map((cat) {
                      final isSelected = selectedCategoryId == cat.id;
                      final catColor = ColorMapper.getColor(cat.color, fallback: AppColors.neonCyan);
                      return GestureDetector(
                        onTap: () => setModalState(() {
                          selectedCategoryId = cat.id;
                          budgetName = cat.name;
                        }),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? catColor.withOpacity(0.15) : AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? catColor : AppColors.borderSubtle),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(IconMapper.getIcon(cat.icon), size: 16, color: isSelected ? catColor : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  cat.name,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(color: isSelected ? catColor : AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: AppSizes.lg),

              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Importe máximo (€)', prefixIcon: Icon(Icons.euro_rounded)),
              ),
              const SizedBox(height: AppSizes.md),

              // Recurring toggle
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isRecurring ? AppColors.neonCyan.withOpacity(0.5) : AppColors.borderSubtle),
                ),
                child: Row(children: [
                  Icon(Icons.repeat_rounded, size: 18, color: isRecurring ? AppColors.neonCyan : AppColors.textMuted),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Repetir mensualmente', style: TextStyle(fontSize: 13, color: isRecurring ? AppColors.neonCyan : AppColors.textPrimary, fontWeight: FontWeight.w500)),
                    Text('Se aplica a todos los meses automáticamente', style: Theme.of(context).textTheme.labelSmall),
                  ])),
                  Switch(
                    value: isRecurring,
                    activeColor: AppColors.neonCyan,
                    onChanged: (v) => setModalState(() => isRecurring = v),
                  ),
                ]),
              ),

              const SizedBox(height: AppSizes.xl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text.replaceAll(',', '.'));
                    if (amount == null || amount <= 0) return;

                    final budget = Budget(
                      id: const Uuid().v4(),
                      name: budgetName.isNotEmpty ? budgetName : 'Presupuesto',
                      categoryId: selectedCategoryId,
                      amount: amount,
                      period: 'monthly',
                      // Recurring templates have month=NULL so they apply to all months
                      month: isRecurring ? null : selectedMonth.month,
                      year: selectedMonth.year,
                      isRecurring: isRecurring,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(budgetRepositoryProvider).insertBudget(budget);
                    ref.invalidate(budgetsProvider);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Crear presupuesto'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }

  void _copyPreviousMonth(BuildContext context, WidgetRef ref, DateTime current) async {
    final prevMonth = current.month == 1 ? 12 : current.month - 1;
    final prevYear = current.month == 1 ? current.year - 1 : current.year;
    await ref.read(budgetRepositoryProvider).copyFromPreviousMonth(prevMonth, prevYear, current.month, current.year);
    ref.invalidate(budgetsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Presupuestos copiados de ${_monthNames[prevMonth - 1]}', style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.neonGreen,
      ));
    }
  }
}
