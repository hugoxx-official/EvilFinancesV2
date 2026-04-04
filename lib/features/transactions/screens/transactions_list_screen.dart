import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/models/transaction.dart' as db;
import '../../../data/services/categorization_service.dart';
import 'package:go_router/go_router.dart';

class TransactionsListScreen extends ConsumerStatefulWidget {
  const TransactionsListScreen({super.key});

  @override
  ConsumerState<TransactionsListScreen> createState() =>
      _TransactionsListScreenState();
}

class _TransactionsListScreenState extends ConsumerState<TransactionsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  bool _isSearching = false;
  String _selectedPeriod = 'all'; // default to all transactions
  String _sortField = 'date';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: _isSearching
            ? TextField(
                autofocus: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Buscar movimientos...',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : const Text('Movimientos'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchQuery = '';
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: () => _showFilterSheet(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Todos'),
            Tab(text: 'Gastos'),
            Tab(text: 'Ingresos'),
            Tab(text: 'Transfer.'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTransactionList(null),
          _buildTransactionList('expense'),
          _buildTransactionList('income'),
          _buildTransactionList('transfer'),
        ],
      ),
    );
  }

  Widget _buildTransactionList(String? typeFilter) {
    // Use allTransactionsProvider (no 50-item limit)
    final asyncTxs = ref.watch(allTransactionsProvider);

    return asyncTxs.when(
      data: (transactions) {
        final now = DateTime.now();
        var filtered = transactions.where((tx) {
          if (typeFilter != null && tx.type != typeFilter) return false;
          // Period filter
          if (_selectedPeriod == 'month') {
            if (tx.date.year != now.year || tx.date.month != now.month) return false;
          } else if (_selectedPeriod == 'last_month') {
            final last = DateTime(now.year, now.month - 1);
            if (tx.date.year != last.year || tx.date.month != last.month) return false;
          } else if (_selectedPeriod == '3months') {
            if (tx.date.isBefore(now.subtract(const Duration(days: 90)))) return false;
          } else if (_selectedPeriod == 'year') {
            if (tx.date.year != now.year) return false;
          }
          if (_searchQuery.isNotEmpty) {
            final query = _searchQuery.toLowerCase();
            return (tx.description?.toLowerCase().contains(query) ?? false) ||
                tx.typeLabel.toLowerCase().contains(query);
          }
          return true;
        }).toList();

        if (_sortField == 'amount') {
          filtered.sort((a, b) => b.amount.compareTo(a.amount));
        } else {
          filtered.sort((a, b) => b.date.compareTo(a.date));
        }

        if (filtered.isEmpty) {
          return NeonEmptyState(
            icon: Icons.swap_horiz_rounded,
            title: 'Sin movimientos',
            subtitle: typeFilter != null
                ? 'No hay movimientos de este tipo en este período'
                : 'Añade tu primer movimiento',
            actionLabel: 'Añadir movimiento',
            onAction: () => context.push('/transactions/add'),
          );
        }

        // Group by date
        final grouped = <String, List<db.Transaction>>{};
        for (final tx in filtered) {
          final key = _dateLabel(tx.date);
          grouped.putIfAbsent(key, () => []).add(tx);
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          itemCount: grouped.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              // Header count
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.md),
                child: Text(
                  '${filtered.length} movimiento${filtered.length != 1 ? 's' : ''}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              );
            }
            final dateLabel = grouped.keys.elementAt(index - 1);
            final dayTransactions = grouped[dateLabel]!;
            final dayTotal =
                dayTransactions.fold<double>(0, (sum, tx) => sum + tx.signedAmount);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.sm),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(dateLabel,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              )),
                      Text(
                        '${dayTotal >= 0 ? '+' : ''}${dayTotal.toStringAsFixed(2)} €',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: dayTotal >= 0 ? AppColors.neonGreen : AppColors.neonPink,
                        ),
                      ),
                    ],
                  ),
                ),
                ...dayTransactions.map((tx) => _buildTransactionTile(context, tx)),
                const SizedBox(height: AppSizes.sm),
              ],
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.neonPink))),
    );
  }

  Widget _buildTransactionTile(BuildContext context, db.Transaction tx) {
    Color txColor = AppColors.neonPurple;
    IconData txIcon = Icons.category_rounded;

    if (tx.type == 'income') {
      txColor = AppColors.neonGreen;
      txIcon = Icons.arrow_downward_rounded;
    } else if (tx.type == 'expense') {
      txColor = AppColors.neonPink;
      txIcon = Icons.arrow_upward_rounded;
    } else if (tx.type == 'transfer') {
      txColor = AppColors.neonBlue;
      txIcon = Icons.swap_horiz_rounded;
    }

    // Resolve category name if present
    String? categoryName;
    bool hasCategory = tx.categoryId != null && tx.categoryId!.isNotEmpty;
    if (hasCategory) {
      ref.watch(categoriesProvider).whenData((cats) {
        final matching = cats.where((c) => c.id == tx.categoryId).toList();
        if (matching.isNotEmpty) categoryName = matching.first.name;
      });
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: NeonCard(
        padding: const EdgeInsets.all(AppSizes.md),
        onTap: () => context.push('/transactions/add', extra: {'transaction': tx}),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: txColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(txIcon, color: txColor, size: 22),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tx.description ?? 'Movimiento',
                              style: Theme.of(context).textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              final updated = tx.copyWith(isFavorite: !tx.isFavorite);
                              await ref
                                  .read(transactionRepositoryProvider)
                                  .updateTransaction(updated);
                              ref.invalidate(allTransactionsProvider);
                              ref.invalidate(recentTransactionsProvider);
                            },
                            child: Icon(
                              tx.isFavorite
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: tx.isFavorite
                                  ? AppColors.neonOrange
                                  : AppColors.textMuted,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: txColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tx.typeLabel,
                              style: TextStyle(
                                  color: txColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                          if (categoryName != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.neonGreen.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                categoryName!,
                                style: const TextStyle(
                                    color: AppColors.neonGreen,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSizes.sm),
                AmountDisplay(
                  amount: tx.signedAmount,
                  showSign: true,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
            // AI suggestion row — shown only for uncategorized transactions
            if (!hasCategory && tx.type != 'transfer')
              _buildAISuggestionRow(context, tx),
          ],
        ),
      ),
    );
  }

  Widget _buildAISuggestionRow(BuildContext context, db.Transaction tx) {
    final categoriesAsync = ref.watch(categoriesProvider);
    return categoriesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (categories) {
        final rules = categories
            .where((c) => c.keywords.isNotEmpty)
            .map((c) => CategoryRule(
                  categoryId: c.id,
                  name: c.name,
                  keywords: c.keywords,
                  priority: c.type == tx.type ? 10 : 0,
                ))
            .toList();

        final result = CategorizationService.classify(
          tx.description ?? '',
          null,
          rules,
          [],
        );

        if (result == null || result.confidence < 0.45) return const SizedBox.shrink();

        final catMatches = categories.where((c) => c.id == result.categoryId).toList();
        if (catMatches.isEmpty) return const SizedBox.shrink();
        final suggestedCat = catMatches.first;

        final labelColor = result.confidence >= 0.9
            ? AppColors.neonGreen
            : result.confidence >= 0.6
                ? AppColors.neonCyan
                : AppColors.neonOrange;
        final label = result.confidenceLabel;

        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.neonPurple.withOpacity(0.06),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.neonPurple.withOpacity(0.18)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.neonPurple, size: 12),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'IA: ${suggestedCat.name}',
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: labelColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: labelColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () async {
                    final repo = ref.read(transactionRepositoryProvider);
                    // Apply to this transaction
                    await repo.updateTransaction(tx.copyWith(categoryId: suggestedCat.id));
                    // Build the same rule set used by the classifier
                    final catRules = categories
                        .where((c) => c.keywords.isNotEmpty)
                        .map((c) => CategoryRule(
                              categoryId: c.id,
                              name: c.name,
                              keywords: c.keywords,
                              priority: 0,
                            ))
                        .toList();
                    // Apply to ALL uncategorized transactions where the AI
                    // would suggest the SAME category (re-run classifier on each)
                    final allTxs = await repo.getAllTransactions();
                    int count = 1;
                    for (final other in allTxs) {
                      if (other.id == tx.id) continue;
                      if (other.categoryId != null && other.categoryId!.isNotEmpty) continue;
                      if (other.type == 'transfer') continue;
                      final otherResult = CategorizationService.classify(
                        other.description ?? '',
                        null,
                        catRules,
                        [],
                      );
                      if (otherResult != null &&
                          otherResult.categoryId == suggestedCat.id &&
                          otherResult.confidence >= 0.45) {
                        await repo.updateTransaction(other.copyWith(categoryId: suggestedCat.id));
                        count++;
                      }
                    }
                    // Sync all updated transactions to portfolio if category is linked
                    if (suggestedCat.hasInvestmentLink) {
                      final linkService = ref.read(investmentLinkServiceProvider);
                      final updatedTxs = await repo.getAllTransactions();
                      for (final t in updatedTxs) {
                        if (t.categoryId == suggestedCat.id) {
                          await linkService.syncFromTransaction(t, categories);
                        }
                      }
                      ref.invalidate(investmentsProvider);
                      ref.invalidate(investmentOperationsProvider);
                    }
                    ref.invalidate(allTransactionsProvider);
                    ref.invalidate(recentTransactionsProvider);
                    ref.invalidate(monthlyStatsProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(count > 1
                            ? '$count movimientos categorizados como ${suggestedCat.name}'
                            : 'Categorizado como ${suggestedCat.name}'),
                        duration: const Duration(seconds: 2),
                      ));
                    }
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.neonCyan.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Usar',
                        style: TextStyle(
                            color: AppColors.neonCyan,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    if (diff <= 7) return 'Hace $diff días';
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showFilterSheet(BuildContext context) {
    String tempPeriod = _selectedPeriod;
    String tempSort = _sortField;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(AppSizes.xxl),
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
              Text('Filtrar movimientos',
                  style: Theme.of(ctx).textTheme.headlineSmall),
              const SizedBox(height: AppSizes.xl),
              Text('Período', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: AppSizes.sm),
              Wrap(
                spacing: AppSizes.sm,
                runSpacing: AppSizes.sm,
                children: [
                  _filterChip(ctx, 'Todos', 'all', tempPeriod,
                      (v) => setModal(() => tempPeriod = v)),
                  _filterChip(ctx, 'Este mes', 'month', tempPeriod,
                      (v) => setModal(() => tempPeriod = v)),
                  _filterChip(ctx, 'Mes pasado', 'last_month', tempPeriod,
                      (v) => setModal(() => tempPeriod = v)),
                  _filterChip(ctx, '3 meses', '3months', tempPeriod,
                      (v) => setModal(() => tempPeriod = v)),
                  _filterChip(ctx, 'Este año', 'year', tempPeriod,
                      (v) => setModal(() => tempPeriod = v)),
                ],
              ),
              const SizedBox(height: AppSizes.xl),
              Text('Ordenar por', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: AppSizes.sm),
              Wrap(
                spacing: AppSizes.sm,
                runSpacing: AppSizes.sm,
                children: [
                  _filterChip(ctx, 'Fecha', 'date', tempSort,
                      (v) => setModal(() => tempSort = v)),
                  _filterChip(ctx, 'Importe', 'amount', tempSort,
                      (v) => setModal(() => tempSort = v)),
                ],
              ),
              const SizedBox(height: AppSizes.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedPeriod = tempPeriod;
                      _sortField = tempSort;
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Aplicar filtros'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(BuildContext ctx, String label, String value, String current,
      ValueChanged<String> onSelect) {
    final selected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelect(value),
      selectedColor: AppColors.neonCyan.withOpacity(0.15),
    );
  }
}
