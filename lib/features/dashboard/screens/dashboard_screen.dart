import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme_extension.dart';
import '../../../core/theme/neon_effects.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
// SkeletonStatCard, SkeletonTransactionTile, SkeletonCard are exported from common_widgets.dart
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSizes.sm),
            _buildBalanceCard(context, ref),
            const SizedBox(height: AppSizes.lg),
            _buildQuickStats(context, ref),
            const SizedBox(height: AppSizes.xxl),
            _buildMonthlyChart(context, ref),
            const NeonSectionHeader(
              title: 'Acciones Rápidas',
              accentColor: AppColors.neonPurple,
            ),
            _buildQuickActions(context),
            NeonSectionHeader(
              title: 'Presupuestos',
              trailing: 'Ver todos',
              accentColor: AppColors.neonOrange,
              onTrailingTap: () => context.push('/budgets'),
            ),
            _buildBudgetOverview(context, ref),
            NeonSectionHeader(
              title: 'Movimientos Recientes',
              trailing: 'Ver todos',
              accentColor: AppColors.neonCyan,
              onTrailingTap: () => context.push('/transactions'),
            ),
            _buildRecentTransactions(context, ref),
            NeonSectionHeader(
              title: 'Objetivos de Ahorro',
              trailing: 'Ver todos',
              accentColor: AppColors.neonGreen,
              onTrailingTap: () => context.push('/savings'),
            ),
            _buildSavingsOverview(context, ref),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final neonColors = Theme.of(context).extension<NeonThemeColors>();
    final accent = neonColors?.accent ?? AppColors.neonCyan;
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded),
        onPressed: () => Scaffold.of(context).openDrawer(),
      ),
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: neonColors?.primaryGradient ?? AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(0.3),
                  blurRadius: 8,
                ),
              ],
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: AppColors.textOnNeon,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Text(
            AppStrings.appName,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Stack(
            children: [
              const Icon(Icons.notifications_none_rounded),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.neonPink,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.neonPink.withOpacity(0.5),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          onPressed: () => context.push('/notifications'),
        ),
      ],
    );
  }

  Widget _buildBalanceCard(BuildContext context, WidgetRef ref) {
    final balanceState = ref.watch(totalBalanceProvider);
    final statsAsync = ref.watch(totalStatsProvider);
    final neonColors = Theme.of(context).extension<NeonThemeColors>();
    final accent = neonColors?.accent ?? AppColors.neonCyan;
    final surfaceColor = neonColors?.surfaceColor ?? AppColors.surface;
    final surfaceElevatedColor = neonColors?.surfaceElevatedColor ?? AppColors.surfaceElevated;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.xxl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            surfaceColor,
            surfaceElevatedColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(
          color: accent.withOpacity(0.15),
          width: 1,
        ),
        boxShadow: NeonEffects.neonCardShadow(accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.totalBalance,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          // Main balance
          balanceState.when(
            data: (balance) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    balance.toStringAsFixed(2).split('.')[0],
                    style: NeonTextStyles.moneyLarge.copyWith(fontSize: 36),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      ',${balance.toStringAsFixed(2).split(".")[1]} €',
                      style: NeonTextStyles.moneyLarge.copyWith(
                        fontSize: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            loading: () => SizedBox(
              height: 48,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: accent)),
            ),
            error: (err, stack) => Text(
              'Error al cargar saldo',
              style: TextStyle(color: AppColors.neonRed, fontSize: 14),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          // Available & Savings rate from real monthly data
          statsAsync.when(
            data: (stats) {
              final net = stats.income - stats.expenses;
              final savingsRate = stats.income > 0 ? (net / stats.income * 100) : 0.0;
              return Row(
                children: [
                  _buildBalanceDetail(
                    context,
                    label: AppStrings.availableMoney,
                    value: '${net >= 0 ? '' : '-'}${net.abs().toStringAsFixed(2)} €',
                    color: accent,
                  ),
                  const SizedBox(width: AppSizes.lg),
                  _buildBalanceDetail(
                    context,
                    label: AppStrings.savingsRate,
                    value: '${savingsRate.toStringAsFixed(1)}%',
                    color: savingsRate >= 0 ? AppColors.neonGreen : AppColors.neonPink,
                  ),
                ],
              );
            },
            loading: () => const SizedBox(height: 44),
            error: (_, __) => const SizedBox(height: 44),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceDetail(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(
            color: color.withOpacity(0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(monthlyStatsProvider);
    return statsAsync.when(
      loading: () => Row(children: [
        const Expanded(child: SkeletonStatCard()),
        const SizedBox(width: AppSizes.md),
        const Expanded(child: SkeletonStatCard()),
      ]),
      error: (_, __) => const SizedBox(),
      data: (stats) => Row(
        children: [
          Expanded(
            child: NeonStatCard(
              label: AppStrings.monthlyIncome,
              value: '${stats.income.toStringAsFixed(2)} €',
              icon: Icons.arrow_downward_rounded,
              color: AppColors.neonGreen,
              subtitle: 'Este mes',
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: NeonStatCard(
              label: AppStrings.monthlyExpenses,
              value: '${stats.expenses.toStringAsFixed(2)} €',
              icon: Icons.arrow_upward_rounded,
              color: AppColors.neonPink,
              subtitle: 'Este mes',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart(BuildContext context, WidgetRef ref) {
    final chartAsync = ref.watch(last6MonthsStatsProvider);
    return NeonCard(
      glowColor: AppColors.neonPurple,
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppStrings.monthlyEvolution, style: Theme.of(context).textTheme.titleMedium),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm, vertical: AppSizes.xs),
                decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                child: Text('6 meses', style: Theme.of(context).textTheme.labelSmall),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.xl),
          chartAsync.when(
            loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const SizedBox(height: 160),
            data: (months) {
              final maxVal = months.fold(0.0, (m, e) => [m, e.income, e.expenses].reduce((a, b) => a > b ? a : b));
              return SizedBox(
                height: 160,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: months.map((m) {
                    final incomeRatio = maxVal > 0 ? (m.income / maxVal).clamp(0.02, 1.0) : 0.02;
                    final expenseRatio = maxVal > 0 ? (m.expenses / maxVal).clamp(0.02, 1.0) : 0.02;
                    return _buildChartBar(context, m.label, incomeRatio, expenseRatio);
                  }).toList(),
                ),
              );
            },
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem('Ingresos', AppColors.neonGreen),
              const SizedBox(width: AppSizes.xl),
              _buildLegendItem('Gastos', AppColors.neonPink),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartBar(
    BuildContext context,
    String label,
    double incomeRatio,
    double expenseRatio,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 130 * incomeRatio,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.neonGreen.withOpacity(0.8),
                          AppColors.neonGreen.withOpacity(0.4),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Container(
                    height: 130 * expenseRatio,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.neonPink.withOpacity(0.8),
                          AppColors.neonPink.withOpacity(0.4),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.add_rounded,
        label: 'Gasto',
        color: AppColors.neonPink,
        onTap: () => context.push('/transactions/add', extra: {'initialType': 'expense'}),
      ),
      _QuickAction(
        icon: Icons.arrow_downward_rounded,
        label: 'Ingreso',
        color: AppColors.neonGreen,
        onTap: () => context.push('/transactions/add', extra: {'initialType': 'income'}),
      ),
      _QuickAction(
        icon: Icons.swap_horiz_rounded,
        label: 'Transfer.',
        color: AppColors.neonBlue,
        onTap: () => context.push('/transactions/add', extra: {'initialType': 'transfer'}),
      ),
      _QuickAction(
        icon: Icons.download_rounded,
        label: 'Importar',
        color: AppColors.neonPurple,
        onTap: () => context.push('/imports'),
      ),
    ];

    return Row(
      children: actions.map((action) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: action.onTap,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
                  decoration: BoxDecoration(
                    color: action.color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    border: Border.all(
                      color: action.color.withOpacity(0.15),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSizes.sm),
                        decoration: BoxDecoration(
                          color: action.color.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          action.icon,
                          color: action.color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: AppSizes.xs),
                      Text(
                        action.label,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBudgetOverview(BuildContext context, WidgetRef ref) {
    final budgetsAsync = ref.watch(budgetsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return budgetsAsync.when(
      loading: () => const Column(children: [SkeletonCard(), SkeletonCard()]),
      error: (_, __) => const SizedBox(),
      data: (budgets) {
        final active = budgets.where((b) => b.isActive).take(3).toList();
        if (active.isEmpty) {
          return const NeonEmptyState(
            icon: Icons.pie_chart_rounded,
            title: 'Sin presupuestos',
            subtitle: 'Crea presupuestos para controlar tus gastos',
          );
        }
        final categories = categoriesAsync.valueOrNull ?? [];
        return Column(
          children: active.asMap().entries.map((entry) {
            final i = entry.key;
            final budget = entry.value;
            final _mbd = categories.where((c) => c.id == budget.categoryId).toList();
            final cat = _mbd.isNotEmpty ? _mbd.first : null;
            final color = ColorMapper.getColor(cat?.color, fallback: AppColors.neonOrange);
            final icon = IconMapper.getIcon(cat?.icon);
            final label = budget.name ?? cat?.name ?? 'Presupuesto';
            return Padding(
              padding: EdgeInsets.only(bottom: i < active.length - 1 ? AppSizes.sm : 0),
              child: _buildBudgetItem(context, category: label, icon: icon, color: color, spent: budget.spent, total: budget.amount),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildBudgetItem(
    BuildContext context, {
    required String category,
    required IconData icon,
    required Color color,
    required double spent,
    required double total,
  }) {
    final progress = spent / total;
    final isWarning = progress >= 0.8;

    return NeonCard(
      glowColor: color,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      '${spent.toStringAsFixed(0)} € / ${total.toStringAsFixed(0)} €',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (isWarning ? AppColors.warning : color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
                child: Text(
                  '${(progress * 100).toInt()}%',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isWarning ? AppColors.warning : color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          NeonProgressBar(
            progress: progress,
            color: isWarning ? AppColors.warning : color,
            height: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(BuildContext context, WidgetRef ref) {
    final txState = ref.watch(recentTransactionsProvider);

    return txState.when(
      data: (transactions) {
        if (transactions.isEmpty) {
          return const NeonEmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'No hay transacciones',
            subtitle: 'Importa tus datos para ver transacciones',
          );
        }

        return Column(
          children: transactions.take(5).map((tx) {
            Color txColor = AppColors.neonPurple;
            IconData txIcon = Icons.category_rounded;
            
            if (tx.type == 'income') {
              txColor = AppColors.neonGreen;
              txIcon = Icons.arrow_downward_rounded;
            } else if (tx.type == 'expense') {
              txColor = AppColors.neonPink;
              txIcon = Icons.arrow_upward_rounded;
            }

            // Quick auto-categorization for MVP visual prototype based on description
            final desc = (tx.description ?? '').toLowerCase();
            if (desc.contains('uber') || desc.contains('taxi') || desc.contains('renfe') || desc.contains('alsa')) {
              txIcon = Icons.directions_car_rounded;
              txColor = AppColors.neonBlue;
            } else if (desc.contains('amazon') || desc.contains('byl') || desc.contains('base') || desc.contains('zara')) {
              txIcon = Icons.shopping_bag_rounded;
              txColor = AppColors.neonPurple;
            } else if (desc.contains('bengala') || desc.contains('restaurante') || desc.contains('mcdonalds') || desc.contains('burger')) {
              txIcon = Icons.restaurant_rounded;
              txColor = AppColors.neonOrange;
            } else if (desc.contains('netflix') || desc.contains('spotify') || desc.contains('cine')) {
              txIcon = Icons.movie_rounded;
              txColor = AppColors.neonPink;
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.sm),
              child: NeonCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.md,
                  vertical: AppSizes.md,
                ),
                onTap: () => context.push('/transactions/add', extra: {'transaction': tx}),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: txColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(txIcon, color: txColor, size: 20),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.description ?? 'Sin descripción',
                            style: Theme.of(context).textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${tx.typeLabel} • ${tx.date.day}/${tx.date.month}/${tx.date.year}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AmountDisplay(
                      amount: tx.signedAmount,
                      showSign: true,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
      loading: () => const Column(children: [
        SkeletonTransactionTile(),
        SkeletonTransactionTile(),
        SkeletonTransactionTile(),
      ]),
      error: (e, s) => Center(
        child: Text('Error: $e',
            style: const TextStyle(color: AppColors.neonRed, fontSize: 12)),
      ),
    );
  }

  Widget _buildSavingsOverview(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(savingsGoalsProvider);
    return goalsAsync.when(
      loading: () => const Column(children: [SkeletonCard(), SkeletonCard()]),
      error: (_, __) => const SizedBox(),
      data: (goals) {
        final active = goals.where((g) => g.isActive && !g.isCompleted).take(3).toList();
        if (active.isEmpty) {
          return const NeonEmptyState(
            icon: Icons.savings_rounded,
            title: 'Sin objetivos',
            subtitle: 'Crea objetivos de ahorro para alcanzar tus metas',
          );
        }
        return Column(
          children: active.asMap().entries.map((entry) {
            final i = entry.key;
            final goal = entry.value;
            final color = ColorMapper.getColor(goal.color, fallback: AppColors.neonCyan);
            final icon = IconMapper.getIcon(goal.icon);
            return Padding(
              padding: EdgeInsets.only(bottom: i < active.length - 1 ? AppSizes.sm : 0),
              child: _buildSavingsGoalItem(context, name: goal.name, current: goal.currentAmount, target: goal.targetAmount, color: color, icon: icon),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSavingsGoalItem(
    BuildContext context, {
    required String name,
    required double current,
    required double target,
    required Color color,
    required IconData icon,
  }) {
    final progress = current / target;

    return NeonCard(
      glowColor: color,
      padding: const EdgeInsets.all(AppSizes.md),
      onTap: () => context.push('/savings'),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleSmall),
                    Text(
                      '${current.toStringAsFixed(0)} € de ${target.toStringAsFixed(0)} €',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          NeonProgressBar(
            progress: progress,
            color: color,
            height: 6,
          ),
        ],
      ),
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}
