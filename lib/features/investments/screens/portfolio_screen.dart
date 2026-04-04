import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/repositories/investment_repository.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final investmentsAsync = ref.watch(investmentsProvider);
    final operationsAsync = ref.watch(investmentOperationsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Inversiones'),
        actions: [IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddInvestment(context, ref))],
      ),
      body: investmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (investments) {
          if (investments.isEmpty) {
            return const NeonEmptyState(icon: Icons.trending_up_rounded, title: 'Sin inversiones', subtitle: 'Añade tu primer activo al portfolio');
          }
          final totalValue = investments.fold(0.0, (s, i) => s + i.currentValue);
          final totalInvested = investments.fold(0.0, (s, i) => s + i.totalInvested);
          final profitLoss = totalValue - totalInvested;
          final profitPercent = totalInvested > 0 ? (profitLoss / totalInvested) * 100 : 0.0;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              _buildPortfolioSummary(context, totalValue, profitLoss, profitPercent),
              const SizedBox(height: AppSizes.md),
              _buildStatsRow(context, totalInvested),
              const NeonSectionHeader(title: 'Activos', accentColor: AppColors.neonPurple),
              ...investments.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.sm),
                child: _buildAssetTile(context, ref, a),
              )),
              const NeonSectionHeader(title: 'Últimas Operaciones', accentColor: AppColors.neonBlue),
              operationsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
                error: (_, __) => const SizedBox(),
                data: (ops) {
                  if (ops.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text('Sin operaciones', style: TextStyle(color: AppColors.textMuted)));
                  return Column(children: ops.take(10).map((o) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.sm),
                    child: _buildOperationTile(context, o, investments),
                  )).toList());
                },
              ),
              const SizedBox(height: 100),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPortfolioSummary(BuildContext context, double totalValue, double profitLoss, double profitPercent) {
    final isPositive = profitLoss >= 0;
    return NeonCard(
      glowColor: AppColors.neonPurple,
      showAccentBar: true,
      padding: const EdgeInsets.all(AppSizes.xxl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Valor del Portfolio', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSizes.sm),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(totalValue.toStringAsFixed(0), style: GoogleFonts.jetBrainsMono(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(',${(totalValue % 1 * 100).toInt().toString().padLeft(2, '0')} €', style: GoogleFonts.jetBrainsMono(fontSize: 18, color: AppColors.textSecondary))),
        ]),
        const SizedBox(height: AppSizes.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: (isPositive ? AppColors.neonGreen : AppColors.neonPink).withOpacity(0.1), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: isPositive ? AppColors.neonGreen : AppColors.neonPink, size: 14),
            const SizedBox(width: 4),
            Text('${isPositive ? '+' : ''}${profitLoss.toStringAsFixed(2)} € (${profitPercent.toStringAsFixed(1)}%)', style: TextStyle(color: isPositive ? AppColors.neonGreen : AppColors.neonPink, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildStatsRow(BuildContext context, double totalInvested) {
    return Row(children: [
      Expanded(child: NeonStatCard(label: 'Total invertido', value: '${totalInvested.toStringAsFixed(0)} €', icon: Icons.account_balance_wallet_rounded, color: AppColors.neonBlue)),
      const SizedBox(width: AppSizes.sm),
      Expanded(child: NeonStatCard(label: 'Activos', value: 'Portfolio', icon: Icons.pie_chart_rounded, color: AppColors.neonGreen)),
    ]);
  }

  Widget _buildAssetTile(BuildContext context, WidgetRef ref, Investment a) {
    final isPositive = a.profitLoss >= 0;
    final color = _typeColor(a.type);
    return NeonCard(
      onTap: () => _showAddOperation(context, ref, a),
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(a.ticker ?? a.name.substring(0, 2).toUpperCase(), style: GoogleFonts.jetBrainsMono(fontSize: 11, fontWeight: FontWeight.w700, color: color))),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.name, style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${a.units.toStringAsFixed(a.units < 1 ? 6 : 1)} uds · ${a.avgPrice.toStringAsFixed(2)} €/ud', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${a.currentValue.toStringAsFixed(2)} €', style: GoogleFonts.jetBrainsMono(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          Text('${isPositive ? '+' : ''}${a.profitLossPercent.toStringAsFixed(1)}%', style: TextStyle(color: isPositive ? AppColors.neonGreen : AppColors.neonPink, fontSize: 12, fontWeight: FontWeight.w500)),
        ]),
        const SizedBox(width: 4),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted, size: 20),
          onSelected: (val) async {
            if (val == 'operation') {
              _showAddOperation(context, ref, a);
            } else if (val == 'delete') {
              await ref.read(investmentRepositoryProvider).deleteInvestment(a.id);
              ref.invalidate(investmentsProvider);
              ref.invalidate(investmentOperationsProvider);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'operation', child: Text('Nueva operación')),
            const PopupMenuItem(value: 'delete', child: Text('Eliminar', style: TextStyle(color: AppColors.neonRed))),
          ],
        ),
      ]),
    );
  }

  Widget _buildOperationTile(BuildContext context, InvestmentOperation o, List<Investment> investments) {
    final _mi = investments.where((i) => i.id == o.investmentId).toList();
    final inv = _mi.isNotEmpty ? _mi.first : null;
    final isGreen = o.type == 'buy' || o.type == 'dividend';
    final color = isGreen ? AppColors.neonGreen : AppColors.neonPink;
    final icon = o.type == 'buy' ? Icons.add_circle_rounded : o.type == 'sell' ? Icons.remove_circle_rounded : Icons.monetization_on_rounded;

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${o.type == 'buy' ? 'Compra' : o.type == 'sell' ? 'Venta' : 'Dividendo'} ${inv?.ticker ?? ''}', style: Theme.of(context).textTheme.titleSmall),
          Text('${o.date.day}/${o.date.month}/${o.date.year}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
        ])),
        Text('${isGreen ? '+' : '-'}${o.amount.toStringAsFixed(2)} €', style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'etf': return AppColors.neonCyan;
      case 'stock': return AppColors.neonBlue;
      case 'crypto': return AppColors.neonOrange;
      case 'bond': return AppColors.neonGreen;
      default: return AppColors.neonPurple;
    }
  }

  void _showAddInvestment(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final tickerController = TextEditingController();
    String selectedType = 'etf';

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
              Text('Nuevo Activo', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSizes.xl),
              // Type
              Wrap(spacing: 8, children: ['etf', 'stock', 'crypto', 'bond', 'fund'].map((t) {
                final isSelected = selectedType == t;
                final color = _typeColor(t);
                return GestureDetector(
                  onTap: () => setModalState(() => selectedType = t),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.15) : AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? color : AppColors.borderSubtle),
                    ),
                    child: Text(t.toUpperCase(), style: TextStyle(color: isSelected ? color : AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                );
              }).toList()),
              const SizedBox(height: AppSizes.lg),
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre del activo', prefixIcon: Icon(Icons.trending_up_rounded))),
              const SizedBox(height: AppSizes.lg),
              TextField(controller: tickerController, decoration: const InputDecoration(labelText: 'Ticker (ej: VWCE)', prefixIcon: Icon(Icons.label_rounded))),
              const SizedBox(height: AppSizes.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isEmpty) return;
                    final inv = Investment(
                      id: const Uuid().v4(),
                      name: nameController.text.trim(),
                      ticker: tickerController.text.trim().isNotEmpty ? tickerController.text.trim().toUpperCase() : null,
                      type: selectedType,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(investmentRepositoryProvider).insertInvestment(inv);
                    ref.invalidate(investmentsProvider);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Añadir activo'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }

  void _showAddOperation(BuildContext context, WidgetRef ref, Investment inv) {
    final amountController = TextEditingController();
    final unitsController = TextEditingController();
    final priceController = TextEditingController();
    String opType = 'buy';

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
              Text('Operación: ${inv.name}', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSizes.xl),
              Row(children: [
                _opChip('Compra', 'buy', opType, AppColors.neonGreen, () => setModalState(() => opType = 'buy')),
                const SizedBox(width: 8),
                _opChip('Venta', 'sell', opType, AppColors.neonPink, () => setModalState(() => opType = 'sell')),
                const SizedBox(width: 8),
                _opChip('Dividendo', 'dividend', opType, AppColors.neonCyan, () => setModalState(() => opType = 'dividend')),
              ]),
              const SizedBox(height: AppSizes.lg),
              TextField(controller: amountController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Importe total (€)', prefixIcon: Icon(Icons.euro_rounded))),
              if (opType != 'dividend') ...[
                const SizedBox(height: AppSizes.lg),
                TextField(controller: unitsController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Unidades', prefixIcon: Icon(Icons.numbers_rounded))),
                const SizedBox(height: AppSizes.lg),
                TextField(controller: priceController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Precio por unidad (€)', prefixIcon: Icon(Icons.price_change_rounded))),
              ],
              const SizedBox(height: AppSizes.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text.replaceAll(',', '.'));
                    if (amount == null || amount <= 0) return;
                    final units = double.tryParse(unitsController.text.replaceAll(',', '.'));
                    final price = double.tryParse(priceController.text.replaceAll(',', '.'));
                    final op = InvestmentOperation(
                      id: const Uuid().v4(),
                      investmentId: inv.id,
                      type: opType,
                      amount: amount,
                      units: units,
                      pricePerUnit: price,
                      date: DateTime.now(),
                      createdAt: DateTime.now(),
                    );
                    await ref.read(investmentRepositoryProvider).addOperation(op);
                    ref.invalidate(investmentsProvider);
                    ref.invalidate(investmentOperationsProvider);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(opType == 'buy' ? 'Registrar compra' : opType == 'sell' ? 'Registrar venta' : 'Registrar dividendo'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _opChip(String label, String value, String selected, Color color, VoidCallback onTap) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : AppColors.borderSubtle),
        ),
        child: Text(label, style: TextStyle(color: isSelected ? color : AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
