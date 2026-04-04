import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/providers/theme_providers.dart';
import '../../../core/theme/app_theme_extension.dart';
import '../../../core/theme/app_themes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';

/// AI-powered financial projection screen.
/// Uses 6 months of historical data to project income, expenses, and savings.
class ProjectionScreen extends ConsumerWidget {
  const ProjectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projAsync = ref.watch(projectionDataProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final neon = Theme.of(context).extension<NeonThemeColors>();
    final accent = neon?.accent ?? AppColors.neonCyan;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: const Text('Proyección IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(projectionDataProvider),
          ),
        ],
      ),
      body: projAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.neonPink, size: 48),
              const SizedBox(height: 12),
              Text('Error al calcular proyección: $e',
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
                onPressed: () => ref.invalidate(projectionDataProvider),
              ),
            ],
          ),
        ),
        data: (proj) {
          if (!proj.hasEnoughData) {
            return _buildInsufficientDataView(context, accent);
          }

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              _buildHeaderCard(context, proj, accent),
              const SizedBox(height: AppSizes.lg),
              _buildTrendIndicator(context, proj, accent),
              const SizedBox(height: AppSizes.lg),
              _buildChart(context, proj, accent),
              const SizedBox(height: AppSizes.lg),
              _buildProjectionCards(context, proj, accent),
              const SizedBox(height: AppSizes.lg),
              _buildCategoryBreakdown(context, proj, categoriesAsync, accent),
              const SizedBox(height: AppSizes.lg),
              _buildInsights(context, proj, accent),
              const SizedBox(height: 100),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInsufficientDataView(BuildContext context, Color accent) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_graph_rounded, size: 72, color: accent.withOpacity(0.5)),
            const SizedBox(height: AppSizes.lg),
            Text('Datos insuficientes',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Necesitas al menos 2 meses de movimientos para generar una proyección. '
              'Importa o añade movimientos y vuelve a intentarlo.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, ProjectionData proj, Color accent) {
    final savingsColor = proj.avgSavings >= 0 ? AppColors.neonGreen : AppColors.neonPink;
    return NeonCard(
      glowColor: accent,
      padding: const EdgeInsets.all(AppSizes.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.auto_awesome_rounded, color: accent, size: 18),
            const SizedBox(width: 6),
            Text('Proyección basada en ${proj.dataPointCount} meses',
                style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: AppSizes.md),
          Row(children: [
            Expanded(child: _statCell(context, 'Ingresos medios/mes',
                '${proj.avgIncome.toStringAsFixed(2)} €', AppColors.neonGreen)),
            Expanded(child: _statCell(context, 'Gastos medios/mes',
                '${proj.avgExpenses.toStringAsFixed(2)} €', AppColors.neonPink)),
          ]),
          const SizedBox(height: AppSizes.md),
          Row(children: [
            Expanded(
              child: _statCell(
                context,
                'Ahorro medio/mes',
                '${proj.avgSavings >= 0 ? '+' : ''}${proj.avgSavings.toStringAsFixed(2)} €',
                savingsColor,
              ),
            ),
            Expanded(
              child: _statCell(
                context,
                'Tasa de ahorro',
                '${(proj.savingsRate * 100).toStringAsFixed(1)}%',
                savingsColor,
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _statCell(BuildContext context, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 15, fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }

  Widget _buildTrendIndicator(BuildContext context, ProjectionData proj, Color accent) {
    final IconData icon;
    final Color color;
    final String label;

    if (proj.isExpenseIncreasing) {
      icon = Icons.trending_up_rounded;
      color = AppColors.neonPink;
      label =
          'Tendencia: gastos en aumento (+${proj.expenseTrend.abs().toStringAsFixed(1)}€/mes). Ojo con los gastos.';
    } else if (proj.isExpenseDecreasing) {
      icon = Icons.trending_down_rounded;
      color = AppColors.neonGreen;
      label =
          'Tendencia: gastos en descenso (${proj.expenseTrend.toStringAsFixed(1)}€/mes). ¡Vas bien!';
    } else {
      icon = Icons.trending_flat_rounded;
      color = AppColors.neonBlue;
      label = 'Tendencia: gastos estables. Evolución predecible.';
    }

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          child: Text(label,
              style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500)),
        ),
      ]),
    );
  }

  Widget _buildChart(BuildContext context, ProjectionData proj, Color accent) {
    final allMonths = [...proj.history, ...proj.projections];
    if (allMonths.isEmpty) return const SizedBox.shrink();

    final maxVal = allMonths.fold(
        0.0,
        (m, e) => [m, e.income, e.expenses]
            .reduce((a, b) => a > b ? a : b));

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Evolución + Proyección', style: Theme.of(context).textTheme.titleMedium),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.neonPurple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('IA',
                    style: TextStyle(
                        color: AppColors.neonPurple,
                        fontSize: 10,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: allMonths.asMap().entries.map((entry) {
                final i = entry.key;
                final m = entry.value;
                final isProjection = i >= proj.history.length;
                final incomeH = maxVal > 0 ? (m.income / maxVal).clamp(0.02, 1.0) : 0.02;
                final expH = maxVal > 0 ? (m.expenses / maxVal).clamp(0.02, 1.0) : 0.02;
                return _chartBar(context, m.label, incomeH, expH, isProjection, accent);
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(AppColors.neonGreen, 'Ingresos hist.'),
              const SizedBox(width: 12),
              _legendDot(AppColors.neonPink, 'Gastos hist.'),
              const SizedBox(width: 12),
              _legendDot(accent.withOpacity(0.5), 'Proyección'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chartBar(
    BuildContext context,
    String label,
    double incomeRatio,
    double expRatio,
    bool isProjection,
    Color accent,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    height: 160 * incomeRatio,
                    decoration: BoxDecoration(
                      color: isProjection
                          ? AppColors.neonGreen.withOpacity(0.35)
                          : AppColors.neonGreen.withOpacity(0.8),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(3)),
                      border: isProjection
                          ? Border.all(
                              color: AppColors.neonGreen.withOpacity(0.5),
                              width: 1)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Container(
                    height: 160 * expRatio,
                    decoration: BoxDecoration(
                      color: isProjection
                          ? AppColors.neonPink.withOpacity(0.35)
                          : AppColors.neonPink.withOpacity(0.8),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(3)),
                      border: isProjection
                          ? Border.all(
                              color: AppColors.neonPink.withOpacity(0.5), width: 1)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                  fontSize: 9,
                  color: isProjection ? accent.withOpacity(0.7) : AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ],
    );
  }

  Widget _buildProjectionCards(BuildContext context, ProjectionData proj, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NeonSectionHeader(title: 'PRÓXIMOS 3 MESES', accentColor: AppColors.neonPurple),
        const SizedBox(height: AppSizes.sm),
        ...proj.projections.map((m) {
          final savings = m.income - m.expenses;
          final savingsColor = savings >= 0 ? AppColors.neonGreen : AppColors.neonPink;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.sm),
            child: NeonCard(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.auto_graph_rounded, color: accent, size: 20),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Text(m.label,
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Ingresos: ${m.income.toStringAsFixed(0)}€',
                        style: const TextStyle(
                            color: AppColors.neonGreen, fontSize: 11)),
                    Text('Gastos: ${m.expenses.toStringAsFixed(0)}€',
                        style: const TextStyle(
                            color: AppColors.neonPink, fontSize: 11)),
                    Text(
                      'Ahorro: ${savings >= 0 ? '+' : ''}${savings.toStringAsFixed(0)}€',
                      style: TextStyle(
                          color: savingsColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ]),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCategoryBreakdown(
    BuildContext context,
    ProjectionData proj,
    AsyncValue categoriesAsync,
    Color accent,
  ) {
    if (proj.topCategoryIds.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NeonSectionHeader(
            title: 'CATEGORÍAS QUE MÁS IMPACTAN', accentColor: AppColors.neonOrange),
        const SizedBox(height: AppSizes.sm),
        NeonCard(
          padding: const EdgeInsets.all(AppSizes.md),
          child: categoriesAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
            data: (categories) {
              final total = proj.topCategoryAmounts.fold(0.0, (s, v) => s + v);
              return Column(
                children: List.generate(proj.topCategoryIds.length, (i) {
                  final catId = proj.topCategoryIds[i];
                  final amount = proj.topCategoryAmounts[i];
                  final _mcat = categories.where((c) => c.id == catId).toList();
                  final cat = _mcat.isNotEmpty ? _mcat.first : null;
                  final name = cat?.name ?? catId;
                  final pct = total > 0 ? amount / total : 0.0;
                  final barColor = [
                    AppColors.neonPink,
                    AppColors.neonOrange,
                    AppColors.neonPurple,
                    AppColors.neonBlue,
                    AppColors.neonCyan,
                  ][i % 5];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(name,
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                            Text('${amount.toStringAsFixed(2)}€',
                                style: TextStyle(
                                    color: barColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 6,
                            color: barColor,
                            backgroundColor: barColor.withOpacity(0.12),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInsights(BuildContext context, ProjectionData proj, Color accent) {
    final insights = <String>[];

    if (proj.savingsRate >= 0.20) {
      insights.add('🎯 Excelente: ahorras más del 20% de tus ingresos.');
    } else if (proj.savingsRate >= 0.10) {
      insights.add('👍 Bien: ahorras entre el 10% y 20% de tus ingresos.');
    } else if (proj.savingsRate > 0) {
      insights.add('⚠️ Atención: tu tasa de ahorro está por debajo del 10%.');
    } else {
      insights.add('🚨 Alerta: tus gastos superan tus ingresos. Revisa tu situación.');
    }

    if (proj.isExpenseIncreasing) {
      insights.add('📈 Tendencia de gastos al alza: si sigue así, ahorrarás menos cada mes.');
    }
    if (proj.avgIncome > 0 && proj.avgExpenses / proj.avgIncome > 0.8) {
      insights.add('💡 Sugerencia: los gastos consumen más del 80% de tus ingresos. '
          'Considera revisar gastos variables.');
    }
    if (proj.topCategoryIds.isNotEmpty) {
      insights.add('🔍 Categoría principal de gasto este mes: revísala en el desglose.');
    }

    insights.add('ℹ️ Proyección estimada. La IA usa promedios históricos; los resultados reales pueden variar.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NeonSectionHeader(title: 'ANÁLISIS IA', accentColor: AppColors.neonPurple),
        const SizedBox(height: AppSizes.sm),
        NeonCard(
          glowColor: AppColors.neonPurple,
          padding: const EdgeInsets.all(AppSizes.md),
          child: Column(
            children: insights.map((ins) => Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(ins,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13, height: 1.4)),
                  ),
                ],
              ),
            )).toList(),
          ),
        ),
      ],
    );
  }
}
