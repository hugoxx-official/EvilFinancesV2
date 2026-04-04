import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/models/transaction.dart' as db;

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  // NOTE: _selectedPeriod is kept as local UI mirror; canonical state is selectedReportPeriodProvider
  String _selectedPeriod = 'Este mes';
  int _touchedPieIndex = -1;

  static const _kMonthNames = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  // ─── Real income/expense helpers (must match database_providers.dart) ──────
  static bool _isIncome(String type) =>
      type == 'income' || type == 'deposit' || type == 'dividend';
  static bool _isExpense(String type) => type == 'expense';

  @override
  Widget build(BuildContext context) {
    final reportDate = ref.watch(selectedReportDateProvider);
    // Use unified period provider — respects 'Este mes', '3 meses', '6 meses', 'Año'
    final asyncMonthTxs = ref.watch(reportPeriodTransactionsProvider);
    // Sync local mirror with the canonical provider value
    final canonicalPeriod = ref.watch(selectedReportPeriodProvider);
    if (_selectedPeriod != canonicalPeriod) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedPeriod = canonicalPeriod);
      });
    }
    // For multi-month evolution chart we still use last6MonthsStatsProvider
    final async6Months = ref.watch(last6MonthsStatsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Informes'),
        actions: [
          IconButton(icon: const Icon(Icons.tune_rounded), onPressed: () => _showFilterSheet(context)),
        ],
      ),
      body: asyncMonthTxs.when(
        data: (transactions) {
          // Apply period filter on top of the properly fetched month transactions
          List<db.Transaction> filtered = transactions;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              _buildMonthNavigator(reportDate),
              const SizedBox(height: AppSizes.sm),
              _buildPeriodSelector(),
              const SizedBox(height: AppSizes.lg),
              _buildSummaryCards(filtered),
              const NeonSectionHeader(title: 'Gastos por Categoría', accentColor: AppColors.neonPink),
              _buildCategoryPieChart(filtered),
              const NeonSectionHeader(title: 'Evolución 6 meses', accentColor: AppColors.neonCyan),
              async6Months.when(
                data: (stats) => _buildEvolution6MonthsChart(stats),
                loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: AppColors.neonCyan))),
                error: (_, __) => const SizedBox.shrink(),
              ),
              if (filtered.where((tx) => _isExpense(tx.type)).isNotEmpty) ...[
                const NeonSectionHeader(title: 'Top Gastos', accentColor: AppColors.neonOrange),
                _buildTopExpenses(filtered),
              ],
              const NeonSectionHeader(title: 'Informes Disponibles', accentColor: AppColors.neonPurple),
              _buildReportLinks(),
              const SizedBox(height: 100),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
        error: (e, s) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bar_chart_rounded, color: AppColors.neonPink, size: 48),
              const SizedBox(height: 16),
              Text('No se pudieron cargar los datos', style: const TextStyle(color: AppColors.textPrimary, fontSize: 16)),
              const SizedBox(height: 8),
              Text('$e', style: const TextStyle(color: AppColors.textMuted, fontSize: 12), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => ref.invalidate(reportMonthTransactionsProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Month navigator ─────────────────────────────────────────────
  Widget _buildMonthNavigator(DateTime reportDate) {
    final now = DateTime.now();
    final canGoForward = reportDate.year < now.year ||
        (reportDate.year == now.year && reportDate.month < now.month);

    return NeonCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () {
            final prev = DateTime(reportDate.year, reportDate.month - 1);
            ref.read(selectedReportDateProvider.notifier).state = prev;
          },
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => _showMonthYearPicker(reportDate),
            child: Column(children: [
              Text(
                _kMonthNames[reportDate.month - 1],
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16),
              ),
              Text(
                '${reportDate.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ]),
          ),
        ),
        IconButton(
          icon: Icon(Icons.chevron_right_rounded,
              color: canGoForward ? null : AppColors.textMuted),
          onPressed: canGoForward
              ? () {
                  final next = DateTime(reportDate.year, reportDate.month + 1);
                  ref.read(selectedReportDateProvider.notifier).state = next;
                }
              : null,
        ),
      ]),
    );
  }

  void _showMonthYearPicker(DateTime current) {
    int tempYear = current.year;
    int tempMonth = current.month;
    final now = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          title: const Text('Seleccionar Mes', style: TextStyle(color: AppColors.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Year picker
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => setSt(() => tempYear--),
                  ),
                  Text('$tempYear',
                      style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded,
                        color: tempYear < now.year ? null : AppColors.textMuted),
                    onPressed: tempYear < now.year ? () => setSt(() => tempYear++) : null,
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.sm),
              // Month grid
              GridView.builder(
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4, childAspectRatio: 2.2),
                itemCount: 12,
                itemBuilder: (_, i) {
                  final m = i + 1;
                  final isSelected = m == tempMonth;
                  final isFuture = tempYear == now.year && m > now.month;
                  return GestureDetector(
                    onTap: isFuture ? null : () => setSt(() => tempMonth = m),
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary.withOpacity(0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : AppColors.borderSubtle,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _kMonthNames[i].substring(0, 3),
                          style: TextStyle(
                            color: isFuture
                                ? AppColors.textMuted
                                : isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                ref.read(selectedReportDateProvider.notifier).state =
                    DateTime(tempYear, tempMonth);
                Navigator.pop(ctx);
              },
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMd), border: Border.all(color: AppColors.borderSubtle)),
      child: Row(children: ['Este mes', '3 meses', '6 meses', 'Año'].map((p) {
        final selected = p == _selectedPeriod;
        return Expanded(child: GestureDetector(
          onTap: () {
            setState(() => _selectedPeriod = p);
            ref.read(selectedReportPeriodProvider.notifier).state = p;
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.neonCyan.withOpacity(0.15) : Colors.transparent,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Text(p, textAlign: TextAlign.center, style: TextStyle(color: selected ? AppColors.neonCyan : AppColors.textMuted, fontSize: 12, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
          ),
        ));
      }).toList()),
    );
  }

  Widget _buildSummaryCards(List<db.Transaction> txs) {
    double income = 0;
    double expense = 0;
    for (var tx in txs) {
      if (_isIncome(tx.type)) income += tx.amount;
      if (_isExpense(tx.type)) expense += tx.amount;
    }
    final net = income - expense;
    final isPositive = net >= 0;

    return Column(
      children: [
        Row(children: [
          Expanded(child: NeonStatCard(label: 'Ingresos', value: '${income.toStringAsFixed(0)} €', icon: Icons.arrow_downward_rounded, color: AppColors.neonGreen, subtitle: 'Total')),
          const SizedBox(width: AppSizes.sm),
          Expanded(child: NeonStatCard(label: 'Gastos', value: '${expense.toStringAsFixed(0)} €', icon: Icons.arrow_upward_rounded, color: AppColors.neonPink, subtitle: 'Total')),
        ]),
        const SizedBox(height: AppSizes.sm),
        NeonStatCard(
          label: 'Balance neto',
          value: '${isPositive ? '+' : ''}${net.toStringAsFixed(2)} €',
          icon: isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          color: isPositive ? AppColors.neonGreen : AppColors.neonPink,
          subtitle: txs.isEmpty ? 'Sin datos' : '${txs.length} movimientos',
        ),
      ],
    );
  }

  Widget _buildCategoryPieChart(List<db.Transaction> txs) {
    final expenses = txs.where((tx) => tx.type == 'expense').toList();
    if (expenses.isEmpty) {
      return const NeonCard(padding: EdgeInsets.all(AppSizes.lg), child: Center(child: Text('Sin gastos en este periodo')));
    }

    // Agrupar gastos por categoryId (usando el nombre de la categoría si está disponible)
    final categoriesAsync = ref.watch(categoriesProvider);
    final categoriesMap = categoriesAsync.whenOrNull(data: (cats) {
      return {for (final c in cats) c.id: c.name};
    }) ?? {};

    final categoryTotals = <String, double>{};
    final paletteColors = [
      AppColors.neonBlue, AppColors.neonPurple, AppColors.neonOrange,
      AppColors.neonPink, AppColors.neonGreen, AppColors.neonCyan,
      AppColors.neonRed, AppColors.textMuted,
    ];

    for (var tx in expenses) {
      final catName = (tx.categoryId != null && categoriesMap.containsKey(tx.categoryId))
          ? categoriesMap[tx.categoryId]!
          : 'Sin categoría';
      categoryTotals[catName] = (categoryTotals[catName] ?? 0) + tx.amount;
    }

    // Generar colores dinámicamente por índice
    int colorIdx = 0;
    final categoryColors = <String, Color>{};
    for (final key in categoryTotals.keys) {
      categoryColors[key] = paletteColors[colorIdx % paletteColors.length];
      colorIdx++;
    }

    final activeCategories = categoryTotals.entries.where((e) => e.value > 0).toList();
    activeCategories.sort((a, b) => b.value.compareTo(a.value));

    final totalExpense = activeCategories.fold<double>(0, (sum, item) => sum + item.value);

    int idx = 0;
    final pieSections = activeCategories.map((e) {
      final isTouched = idx == _touchedPieIndex;
      final fontSize = isTouched ? 16.0 : 12.0;
      final radius = isTouched ? 35.0 : 30.0;
      final val = e.value;
      idx++;

      return PieChartSectionData(
        color: categoryColors[e.key],
        value: val,
        title: '${(val / totalExpense * 100).toStringAsFixed(0)}%',
        radius: radius,
        titleStyle: GoogleFonts.jetBrainsMono(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (FlTouchEvent event, pieTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions || pieTouchResponse == null || pieTouchResponse.touchedSection == null) {
                        _touchedPieIndex = -1;
                        return;
                      }
                      _touchedPieIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
                borderData: FlBorderData(show: false),
                sectionsSpace: 3,
                centerSpaceRadius: 50,
                sections: pieSections,
              ),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: activeCategories.map((e) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: categoryColors[e.key], shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text('${e.key} (${e.value.toStringAsFixed(0)} €)', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                ],
              );
            }).toList(),
          )
        ],
      ),
    );
  }

  /// Uses `last6MonthsStatsProvider` data (proper full-month queries, no 50-limit bug)
  Widget _buildEvolution6MonthsChart(List<({String label, double income, double expenses})> stats) {
    if (stats.isEmpty) {
      return const NeonCard(padding: EdgeInsets.all(AppSizes.lg), child: Center(child: Text('Sin datos')));
    }

    final barGroups = <BarChartGroupData>[];
    int xIndex = 0;
    double maxY = 100;
    final monthLabels = stats.map((s) => s.label).toList();

    for (var s in stats) {
      final inc = s.income;
      final exp = s.expenses;
      if (inc > maxY) maxY = inc;
      if (exp > maxY) maxY = exp;

      barGroups.add(
        BarChartGroupData(
          x: xIndex,
          barRods: [
            BarChartRodData(toY: inc, color: AppColors.neonGreen, width: 8, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
            BarChartRodData(toY: exp, color: AppColors.neonPink, width: 8, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
          ],
        ),
      );
      xIndex++;
    }

    return NeonCard(
      glowColor: AppColors.neonCyan,
      padding: const EdgeInsets.only(top: AppSizes.xl, right: AppSizes.xl, left: AppSizes.md, bottom: AppSizes.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12.0, bottom: 20.0),
            child: Row(children: [
              Text('Ingresos vs Gastos', style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              const _ChartLegend(color: AppColors.neonGreen, label: 'Ingresos'),
              const SizedBox(width: 12),
              const _ChartLegend(color: AppColors.neonPink, label: 'Gastos'),
            ]),
          ),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surfaceElevated,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${rod.toY.toStringAsFixed(0)} €',
                        TextStyle(color: rod.color, fontWeight: FontWeight.bold, fontSize: 12),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= monthLabels.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(monthLabels[i], style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => const FlLine(color: AppColors.borderSubtle, strokeWidth: 1, dashArray: [4, 4]),
                ),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopExpenses(List<db.Transaction> txs) {
    final expenses = txs.where((tx) => tx.type == 'expense').toList();
    expenses.sort((a, b) => b.amount.compareTo(a.amount));
    
    final top = expenses.take(3).toList();
    
    return Column(
      children: top.asMap().entries.map((entry) {
        int idx = entry.key;
        var e = entry.value;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: NeonCard(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Row(children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: AppColors.neonPink.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                child: Center(child: Text('#${idx + 1}', style: GoogleFonts.jetBrainsMono(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.neonPink))),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.description ?? '?', style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis,),
                Text('${e.date.day}/${e.date.month}/${e.date.year}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ])),
              Text('${e.amount.toStringAsFixed(2)} €', style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.neonPink)),
            ]),
          ),
        );
      }).toList(),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Expanded(child: Text('Filtrar informes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
              ]),
              const SizedBox(height: AppSizes.md),
              const Text('Período', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: AppSizes.sm),
              Wrap(
                spacing: AppSizes.sm,
                children: ['Este mes', '3 meses', '6 meses', 'Año'].map((p) {
                  final isSelected = p == _selectedPeriod;
                  return ChoiceChip(
                    label: Text(p),
                    selected: isSelected,
                    selectedColor: AppColors.neonCyan.withOpacity(0.2),
                    labelStyle: TextStyle(color: isSelected ? AppColors.neonCyan : AppColors.textSecondary),
                    side: BorderSide(color: isSelected ? AppColors.neonCyan.withOpacity(0.4) : AppColors.borderSubtle),
                    onSelected: (_) {
                      setState(() => _selectedPeriod = p);
                      ref.read(selectedReportPeriodProvider.notifier).state = p;
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSizes.xl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonCyan.withOpacity(0.15)),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Aplicar', style: TextStyle(color: AppColors.neonCyan)),
                ),
              ),
              const SizedBox(height: AppSizes.md),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportLinks() {
    final reports = [
      (
        'Resumen anual',
        Icons.calendar_view_month_rounded,
        AppColors.neonCyan,
        'Año',
        'Ver ingresos y gastos del año completo',
      ),
      (
        'Comparativa últimos 3 meses',
        Icons.compare_arrows_rounded,
        AppColors.neonPurple,
        '3 meses',
        'Comparar ingresos y gastos trimestrales',
      ),
      (
        'Evolución semestral',
        Icons.show_chart_rounded,
        AppColors.neonGreen,
        '6 meses',
        'Evolución de saldo en los últimos 6 meses',
      ),
      (
        'Mes actual',
        Icons.account_balance_rounded,
        AppColors.neonBlue,
        'Este mes',
        'Desglose completo de este mes',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: Text(
            'Selecciona un periodo para ver el informe:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ),
        ...reports.map((r) => Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: NeonCard(
            onTap: () {
              setState(() => _selectedPeriod = r.$4);
              ref.read(selectedReportPeriodProvider.notifier).state = r.$4;
              // Scroll hacia arriba para mostrar los gráficos actualizados
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Mostrando: ${r.$1}'),
                  duration: const Duration(seconds: 1),
                  backgroundColor: r.$3.withOpacity(0.8),
                ),
              );
            },
            padding: const EdgeInsets.all(AppSizes.md),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: r.$3.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(r.$2, color: r.$3, size: 20),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.$1, style: Theme.of(context).textTheme.titleSmall),
                Text(r.$5, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: r.$3.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
                child: Text(
                  r.$4 == _selectedPeriod ? 'Activo' : 'Ver',
                  style: TextStyle(
                    color: r.$3,
                    fontSize: 11,
                    fontWeight: r.$4 == _selectedPeriod ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ]),
          ),
        )),
      ],
    );
  }
}

// ─── Small chart legend chip ──────────────────────────────────────────────────
class _ChartLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _ChartLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w500)),
    ]);
  }
}
