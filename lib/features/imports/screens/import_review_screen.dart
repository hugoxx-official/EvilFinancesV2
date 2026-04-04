import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/models/transaction.dart';
import '../../../data/models/account.dart';
import '../../../data/services/trade_republic_parser.dart';
import '../../../data/services/deduplication_service.dart';

class ImportReviewScreen extends ConsumerStatefulWidget {
  final List<TradeRepublicTransaction> parsedTransactions;
  final String sourceFile;
  /// Cuenta preseleccionada (se puede cambiar en pantalla)
  final String? preselectedAccountId;

  const ImportReviewScreen({
    super.key,
    required this.parsedTransactions,
    required this.sourceFile,
    this.preselectedAccountId,
  });

  @override
  ConsumerState<ImportReviewScreen> createState() => _ImportReviewScreenState();
}

class _ImportReviewScreenState extends ConsumerState<ImportReviewScreen> {
  final Set<int> _selectedIndices = {};
  bool _isSaving = false;
  String? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    _selectedAccountId = widget.preselectedAccountId;
    // Select all by default
    for (int i = 0; i < widget.parsedTransactions.length; i++) {
      _selectedIndices.add(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);

    // Auto-assign first account if none preselected
    accountsAsync.whenData((accounts) {
      if (_selectedAccountId == null && accounts.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedAccountId = accounts.first.id);
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Revisar Importación'),
      ),
      body: Column(
        children: [
          _buildSummary(accountsAsync),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              itemCount: widget.parsedTransactions.length,
              itemBuilder: (context, index) {
                final tx = widget.parsedTransactions[index];
                final isSelected = _selectedIndices.contains(index);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: NeonCard(
                    glowColor: isSelected ? _colorForType(tx.type) : AppColors.backgroundSecondary,
                    onTap: () => setState(() {
                      if (isSelected) _selectedIndices.remove(index);
                      else _selectedIndices.add(index);
                    }),
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Row(children: [
                      Checkbox(
                        value: isSelected,
                        activeColor: AppColors.neonCyan,
                        onChanged: (v) => setState(() {
                          if (v == true) _selectedIndices.add(index);
                          else _selectedIndices.remove(index);
                        }),
                      ),
                      const SizedBox(width: AppSizes.xs),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tx.description, style: Theme.of(context).textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text('${tx.date} • ${tx.typeLabel}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                      ])),
                      const SizedBox(width: AppSizes.sm),
                      AmountDisplay(amount: tx.amount, showSign: true, fontSize: 14, fontWeight: FontWeight.w600),
                    ]),
                  ),
                );
              },
            ),
          ),
          _buildBottomAction(),
        ],
      ),
    );
  }

  // ─── Summary + Account selector ───────────────────────────────────────────

  Widget _buildSummary(AsyncValue<List<Account>> accountsAsync) {
    final totalAmount = _selectedIndices.fold(0.0, (sum, idx) => sum + widget.parsedTransactions[idx].amount);

    return Container(
      padding: const EdgeInsets.fromLTRB(AppSizes.xl, AppSizes.md, AppSizes.xl, 0),
      color: AppColors.surfaceElevated,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Row: selected count + total
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_selectedIndices.length} seleccionados', style: Theme.of(context).textTheme.titleSmall),
            Text(widget.sourceFile, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
          ]),
          AmountDisplay(amount: totalAmount, fontSize: 20, showSign: true, fontWeight: FontWeight.bold),
        ]),

        const SizedBox(height: AppSizes.md),

        // Account selector
        accountsAsync.when(
          loading: () => const LinearProgressIndicator(color: AppColors.neonCyan),
          error: (_, __) => const Text('Error al cargar cuentas', style: TextStyle(color: AppColors.neonPink, fontSize: 12)),
          data: (accounts) => _buildAccountPicker(accounts),
        ),

        const SizedBox(height: AppSizes.md),
      ]),
    );
  }

  Widget _buildAccountPicker(List<Account> accounts) {
    if (accounts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSizes.sm),
        decoration: BoxDecoration(
          color: AppColors.neonOrange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
          border: Border.all(color: AppColors.neonOrange.withOpacity(0.3)),
        ),
        child: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.neonOrange, size: 16),
          SizedBox(width: 8),
          Text('No hay cuentas. Crea una cuenta antes de importar.', style: TextStyle(color: AppColors.neonOrange, fontSize: 12)),
        ]),
      );
    }

    final selected = accounts.firstWhere(
      (a) => a.id == _selectedAccountId,
      orElse: () => accounts.first,
    );

    return GestureDetector(
      onTap: () => _showAccountPicker(accounts),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.neonCyan.withOpacity(0.4)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: ColorMapper.getColor(selected.color, fallback: AppColors.neonCyan).withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              IconMapper.getIcon(selected.icon),
              size: 16,
              color: ColorMapper.getColor(selected.color, fallback: AppColors.neonCyan),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Importar a cuenta', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
            Text(selected.name, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          ])),
          const Icon(Icons.unfold_more_rounded, color: AppColors.neonCyan, size: 18),
        ]),
      ),
    );
  }

  void _showAccountPicker(List<Account> accounts) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: AppSizes.lg),
        Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: AppSizes.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
          child: Text('Selecciona la cuenta de destino', style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: AppSizes.md),
        ...accounts.map((account) {
          final isSelected = account.id == _selectedAccountId;
          final color = ColorMapper.getColor(account.color, fallback: AppColors.neonCyan);
          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(IconMapper.getIcon(account.icon), color: color, size: 20),
            ),
            title: Text(account.name),
            subtitle: Text('${account.typeLabel} • ${account.currentBalance.toStringAsFixed(2)} €'),
            trailing: isSelected ? Icon(Icons.check_circle_rounded, color: color) : null,
            onTap: () {
              setState(() => _selectedAccountId = account.id);
              Navigator.pop(ctx);
            },
          );
        }),
        const SizedBox(height: AppSizes.xl),
      ]),
    );
  }

  // ─── Bottom action ─────────────────────────────────────────────────────────

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        child: NeonButton(
          label: 'Importar ${_selectedIndices.length} movimientos',
          icon: Icons.save_rounded,
          isLoading: _isSaving,
          onPressed: (_selectedIndices.isEmpty || _selectedAccountId == null) ? null : _saveTransactions,
        ),
      ),
    );
  }

  // ─── Save ──────────────────────────────────────────────────────────────────

  Future<void> _saveTransactions() async {
    if (_selectedAccountId == null) return;
    setState(() => _isSaving = true);

    try {
      final repo = ref.read(transactionRepositoryProvider);
      final accountRepo = ref.read(accountRepositoryProvider);
      final uuid = const Uuid();
      final now = DateTime.now();
      final accountId = _selectedAccountId!;

      // Build list to insert
      final toInsert = <Transaction>[];
      for (final idx in _selectedIndices) {
        final txData = widget.parsedTransactions[idx];
        final typeStr = txData.amount >= 0 ? 'income' : 'expense';
        toInsert.add(Transaction(
          id: uuid.v4(),
          type: typeStr,
          amount: txData.amount.abs(),
          date: DateTime.parse(txData.date),
          description: txData.description,
          accountId: accountId,
          notes: (txData.isin != null && txData.isin!.isNotEmpty) ? 'ISIN: ${txData.isin}' : null,
          importSource: widget.sourceFile.toLowerCase().endsWith('.pdf') ? 'PDF' : 'CSV',
          importId: widget.sourceFile,
          createdAt: now,
          updatedAt: now,
        ));
      }

      // Deduplication check
      final existing = await repo.getAllTransactions(limit: 500);
      final duplicates = DeduplicationService.findDuplicates(
        toInsert.map((t) => t.toMap()).toList(),
        existing.map((t) => t.toMap()).toList(),
      );

      if (duplicates.isNotEmpty && mounted) {
        final exactDuplicates = duplicates.where((d) => d.isExactMatch).length;
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            title: const Row(children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warning),
              SizedBox(width: 8),
              Text('Posibles duplicados'),
            ]),
            content: Text(
              'Se detectaron ${duplicates.length} posibles duplicados '
              '(${exactDuplicates} coincidencias exactas) con movimientos ya existentes.\n\n'
              '¿Deseas importar igualmente?',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Importar igualmente')),
            ],
          ),
        );
        if (proceed != true) {
          setState(() => _isSaving = false);
          return;
        }
      }

      await repo.insertMultipleTransactions(toInsert);

      // Recalculate account balance from all its transactions
      await accountRepo.recalculateBalance(accountId);

      // Recalculate budgets for affected months
      final budgetRepo = ref.read(budgetRepositoryProvider);
      final months = toInsert.map((t) => DateTime(t.date.year, t.date.month)).toSet();
      for (final month in months) {
        await budgetRepo.recalculateBudgetsForMonth(month.month, month.year);
      }

      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(accountsProvider);
      ref.invalidate(totalBalanceProvider);
      ref.invalidate(budgetsProvider);
      ref.invalidate(monthlyStatsProvider);
      ref.invalidate(importHistoryProvider);

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.neonGreen),
              const SizedBox(width: AppSizes.sm),
              Text('${toInsert.length} movimientos guardados en cuenta'),
            ]),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    }
  }

  Color _colorForType(String type) {
    if (type == 'deposit' || type == 'dividend' || type == 'interest') return AppColors.neonGreen;
    if (type == 'withdrawal' || type == 'fee') return AppColors.neonPink;
    return AppColors.neonPurple;
  }
}
