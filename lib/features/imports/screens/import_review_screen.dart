import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/models/transaction.dart';
import '../../../data/services/trade_republic_parser.dart';
import '../../../data/services/deduplication_service.dart';

class ImportReviewScreen extends ConsumerStatefulWidget {
  final List<TradeRepublicTransaction> parsedTransactions;
  final String sourceFile;

  const ImportReviewScreen({
    super.key,
    required this.parsedTransactions,
    required this.sourceFile,
  });

  @override
  ConsumerState<ImportReviewScreen> createState() => _ImportReviewScreenState();
}

class _ImportReviewScreenState extends ConsumerState<ImportReviewScreen> {
  final Set<int> _selectedIndices = {};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Select all by default
    for (int i = 0; i < widget.parsedTransactions.length; i++) {
      _selectedIndices.add(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Revisar Importación'),
      ),
      body: Column(
        children: [
          _buildSummary(),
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
                    glowColor: isSelected ? _getColorForType(tx.type) : AppColors.backgroundSecondary,
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedIndices.remove(index);
                        } else {
                          _selectedIndices.add(index);
                        }
                      });
                    },
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isSelected,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedIndices.add(index);
                              } else {
                                _selectedIndices.remove(index);
                              }
                            });
                          },
                          activeColor: AppColors.neonCyan,
                        ),
                        const SizedBox(width: AppSizes.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.description,
                                style: Theme.of(context).textTheme.titleSmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${tx.date} • ${tx.typeLabel}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSizes.sm),
                        AmountDisplay(
                          amount: tx.amount,
                          showSign: true,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ],
                    ),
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

  Widget _buildSummary() {
    final double totalAmount = _selectedIndices.fold(0.0, (sum, idx) {
      return sum + widget.parsedTransactions[idx].amount;
    });

    return Container(
      padding: const EdgeInsets.all(AppSizes.xl),
      color: AppColors.surfaceElevated,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_selectedIndices.length} seleccionados',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                'De archivo: ${widget.sourceFile}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          AmountDisplay(
            amount: totalAmount,
            fontSize: 20,
            showSign: true,
            fontWeight: FontWeight.bold,
          ),
        ],
      ),
    );
  }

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
          onPressed: _selectedIndices.isEmpty ? null : _saveTransactions,
        ),
      ),
    );
  }

  Color _getColorForType(String type) {
    if (type == 'deposit' || type == 'dividend' || type == 'interest') return AppColors.neonGreen;
    if (type == 'withdrawal' || type == 'fee') return AppColors.neonPink;
    return AppColors.neonPurple;
  }

  Future<void> _saveTransactions() async {
    setState(() => _isSaving = true);

    try {
      final repo = ref.read(transactionRepositoryProvider);
      final accounts = await ref.read(accountsProvider.future);
      final defaultAccountId = accounts.isNotEmpty ? accounts.first.id : 'acc_bank_main';
      final uuid = const Uuid();
      final now = DateTime.now();

      // Build list to insert
      final toInsert = <Transaction>[];
      for (var idx in _selectedIndices) {
        final txData = widget.parsedTransactions[idx];
        final typeStr = txData.amount >= 0 ? 'income' : 'expense';
        toInsert.add(Transaction(
          id: uuid.v4(),
          type: typeStr,
          amount: txData.amount.abs(),
          date: DateTime.parse(txData.date),
          description: txData.description,
          accountId: defaultAccountId,
          notes: txData.isin != null && txData.isin!.isNotEmpty ? 'ISIN: ${txData.isin}' : null,
          importSource: 'Trade Republic PDF',
          importId: widget.sourceFile,
          createdAt: now,
          updatedAt: now,
        ));
      }

      // Deduplication check against existing transactions
      final existing = await repo.getAllTransactions(limit: 500);
      final existingMaps = existing.map((t) => t.toMap()).toList();
      final newMaps = toInsert.map((t) => t.toMap()).toList();
      final duplicates = DeduplicationService.findDuplicates(newMaps, existingMaps);

      if (duplicates.isNotEmpty && mounted) {
        final exactDuplicates = duplicates.where((d) => d.isExactMatch).length;
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            title: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
              const SizedBox(width: 8),
              const Text('Posibles duplicados'),
            ]),
            content: Text(
              'Se detectaron ${duplicates.length} posibles duplicados '
              '(${exactDuplicates} coincidencias exactas) con movimientos ya existentes.\n\n'
              '¿Deseas importar igualmente?',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Importar igualmente'),
              ),
            ],
          ),
        );
        if (proceed != true) {
          setState(() => _isSaving = false);
          return;
        }
      }

      await repo.insertMultipleTransactions(toInsert);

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
              Text('${toInsert.length} movimientos guardados'),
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
}
