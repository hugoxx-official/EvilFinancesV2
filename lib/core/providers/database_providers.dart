import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../data/database/database_helper.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/savings_repository.dart';
import '../../data/repositories/investment_repository.dart';
import '../../data/repositories/rule_repository.dart';
import '../../data/repositories/recurring_transaction_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/recurring_transaction.dart';
import '../../data/models/category.dart';
import '../../data/models/account.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/models/app_notification.dart';
import '../../data/services/investment_link_service.dart';

// Tiempo máximo de espera para operaciones de base de datos.
// Previene cargas infinitas si la BD no responde.
const _kDbTimeout = Duration(seconds: 15);

// ═══════════════════════════════════════════
// DATABASE & REPOSITORIES
// ═══════════════════════════════════════════
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper();
});

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return AccountRepository(dbHelper);
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return TransactionRepository(dbHelper);
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return CategoryRepository(dbHelper);
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return BudgetRepository(dbHelper);
});

final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return SavingsRepository(dbHelper);
});

final investmentRepositoryProvider = Provider<InvestmentRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return InvestmentRepository(dbHelper);
});

final ruleRepositoryProvider = Provider<RuleRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return RuleRepository(dbHelper);
});

final recurringTransactionRepositoryProvider = Provider<RecurringTransactionRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return RecurringTransactionRepository(dbHelper);
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return SettingsRepository(dbHelper);
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return NotificationRepository(dbHelper);
});

final investmentLinkServiceProvider = Provider<InvestmentLinkService>((ref) {
  return InvestmentLinkService(ref.watch(investmentRepositoryProvider));
});

// ═══════════════════════════════════════════
// REACTIVE STATE PROVIDERS
// ═══════════════════════════════════════════

// -- Settings --
final settingsProvider = FutureProvider<Map<String, String>>((ref) async {
  final repository = ref.watch(settingsRepositoryProvider);
  return await repository.getAllSettings().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Ajustes: timeout de base de datos'));
});
// -- Categories --
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repository = ref.watch(categoryRepositoryProvider);
  return await repository.getAllCategories().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Categorías: timeout de base de datos'));
});

// -- Accounts --
final accountsProvider = FutureProvider<List<Account>>((ref) async {
  final repository = ref.watch(accountRepositoryProvider);
  return await repository.getAllAccounts().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Cuentas: timeout de base de datos'));
});

// -- Transactions (latest 50) --
final recentTransactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  return await repository.getAllTransactions(limit: 50).timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Transacciones: timeout de base de datos'));
});

// -- Total Balance --
final totalBalanceProvider = Provider<AsyncValue<double>>((ref) {
  if (kIsWeb) {
    return ref.watch(recentTransactionsProvider).whenData((txs) {
      return txs.fold(0.0, (sum, tx) {
        if (tx.type == 'expense' || tx.type == 'investment_buy') return sum - tx.amount;
        return sum + tx.amount;
      });
    });
  }
  return ref.watch(accountsProvider).whenData((accounts) {
    return accounts.fold(0.0, (sum, account) => sum + account.currentBalance);
  });
});

// -- Budgets (current month) --
final selectedBudgetMonthProvider = StateProvider<DateTime>((ref) => DateTime.now());

final budgetsProvider = FutureProvider<List<Budget>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final selectedMonth = ref.watch(selectedBudgetMonthProvider);
  return await repository.getAllBudgets(month: selectedMonth.month, year: selectedMonth.year)
      .timeout(_kDbTimeout, onTimeout: () => throw TimeoutException('Presupuestos: timeout de base de datos'));
});

// -- Savings Goals --
final savingsGoalsProvider = FutureProvider<List<SavingsGoal>>((ref) async {
  final repository = ref.watch(savingsRepositoryProvider);
  return await repository.getAllGoals().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Objetivos: timeout de base de datos'));
});

// -- Investments --
final investmentsProvider = FutureProvider<List<Investment>>((ref) async {
  final repository = ref.watch(investmentRepositoryProvider);
  return await repository.getAllInvestments().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Inversiones: timeout de base de datos'));
});

final investmentOperationsProvider = FutureProvider<List<InvestmentOperation>>((ref) async {
  final repository = ref.watch(investmentRepositoryProvider);
  return await repository.getOperations().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Operaciones: timeout de base de datos'));
});

// -- Rules --
final rulesProvider = FutureProvider<List<AutoRule>>((ref) async {
  final repository = ref.watch(ruleRepositoryProvider);
  return await repository.getAllRules().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Reglas: timeout de base de datos'));
});

// -- Hide Amounts setting (for AmountDisplay) --
final hideAmountsProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).whenOrNull(
        data: (s) => s['hide_amounts'] == 'true',
      ) ??
      false;
});

// ─── Helpers ────────────────────────────────────────────────────────────────
// Types counted as real income (excludes investment/transfer noise)
bool _isRealIncome(String type) =>
    type == 'income' || type == 'deposit' || type == 'dividend';

// Types counted as real expense (excludes investment_buy and transfers)
bool _isRealExpense(String type) => type == 'expense';

// -- Total Stats (all-time income & expenses, for balance card) --
final totalStatsProvider = FutureProvider<({double income, double expenses})>((ref) async {
  ref.watch(recentTransactionsProvider);
  final repository = ref.watch(transactionRepositoryProvider);
  final txs = await repository.getAllTransactions().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Total stats: timeout de base de datos'));
  double income = 0;
  double expenses = 0;
  for (final tx in txs) {
    if (_isRealIncome(tx.type)) income += tx.amount;
    if (_isRealExpense(tx.type)) expenses += tx.amount;
  }
  return (income: income, expenses: expenses);
});

// -- Monthly Stats (income & expenses for current month) --
// FIX: now includes 'deposit' and 'dividend' in income;
//      excludes 'investment_buy' and 'transfer' from both sides.
final monthlyStatsProvider = FutureProvider<({double income, double expenses})>((ref) async {
  ref.watch(recentTransactionsProvider); // re-run when transactions change
  final repository = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, 1);
  final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  final txs = await repository.getAllTransactions(startDate: start, endDate: end);

  double income = 0;
  double expenses = 0;
  for (final tx in txs) {
    if (_isRealIncome(tx.type)) income += tx.amount;
    if (_isRealExpense(tx.type)) expenses += tx.amount;
  }
  return (income: income, expenses: expenses);
});

// -- Last 6 months stats for chart --
// FIX: same income/expense rules as monthlyStatsProvider
final last6MonthsStatsProvider = FutureProvider<List<({String label, double income, double expenses})>>((ref) async {
  ref.watch(recentTransactionsProvider); // re-run when transactions change
  final repository = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final result = <({String label, double income, double expenses})>[];
  const monthNames = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

  for (int i = 5; i >= 0; i--) {
    final month = DateTime(now.year, now.month - i);
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final txs = await repository.getAllTransactions(startDate: start, endDate: end);

    double income = 0;
    double expenses = 0;
    for (final tx in txs) {
      if (_isRealIncome(tx.type)) income += tx.amount;
      if (_isRealExpense(tx.type)) expenses += tx.amount;
    }
    result.add((label: monthNames[month.month - 1], income: income, expenses: expenses));
  }
  return result;
});

// -- Report period provider: selected month/year for reports screen --
final selectedReportDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

// -- All transactions for the selected report month (no limit — used by reports) --
final reportMonthTransactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selected = ref.watch(selectedReportDateProvider);
  final start = DateTime(selected.year, selected.month, 1);
  final end = DateTime(selected.year, selected.month + 1, 0, 23, 59, 59);
  return await repository.getAllTransactions(startDate: start, endDate: end).timeout(
    _kDbTimeout,
    onTimeout: () => throw TimeoutException('Informe mensual: timeout de base de datos'),
  );
});

// -- Recurring Transactions --
final recurringTransactionsProvider = FutureProvider<List<RecurringTransaction>>((ref) async {
  final repo = ref.watch(recurringTransactionRepositoryProvider);
  return await repo.getAll(activeOnly: false).timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Recurrentes: timeout de base de datos'));
});

final upcomingRecurringProvider = FutureProvider<List<RecurringTransaction>>((ref) async {
  final repo = ref.watch(recurringTransactionRepositoryProvider);
  return await repo.getUpcoming(days: 30).timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Próximos pagos: timeout de base de datos'));
});

// -- Import History --
final importHistoryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(recentTransactionsProvider);
  final repository = ref.watch(transactionRepositoryProvider);
  return await repository.getImportHistory().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Importaciones: timeout de base de datos'));
});

// -- All transactions (no limit) for transactions list screen --
final allTransactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  ref.watch(recentTransactionsProvider); // invalidate together
  final repository = ref.watch(transactionRepositoryProvider);
  return await repository.getAllTransactions().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Movimientos: timeout de base de datos'));
});

// -- Projection data: 6-month lookback → 3-month forward projection --
final projectionDataProvider = FutureProvider<ProjectionData>((ref) async {
  ref.watch(recentTransactionsProvider); // re-run when transactions change
  final repository = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  const monthNames = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

  // Historical: last 6 complete months
  final history = <MonthStats>[];
  for (int i = 5; i >= 0; i--) {
    final month = DateTime(now.year, now.month - i);
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final txs = await repository.getAllTransactions(startDate: start, endDate: end);
    double income = 0, expenses = 0;
    for (final tx in txs) {
      if (_isRealIncome(tx.type)) income += tx.amount;
      if (_isRealExpense(tx.type)) expenses += tx.amount;
    }
    history.add(MonthStats(monthNames[month.month - 1], income, expenses));
  }

  // Exclude current month (incomplete) from averages, use last 5
  final completedMonths = history.length > 1 ? history.sublist(0, history.length - 1) : history;
  final avgIncome = completedMonths.isEmpty ? 0.0
      : completedMonths.fold(0.0, (s, m) => s + m.income) / completedMonths.length;
  final avgExpenses = completedMonths.isEmpty ? 0.0
      : completedMonths.fold(0.0, (s, m) => s + m.expenses) / completedMonths.length;

  // Trend: linear slope over last N months (simple linear regression on expenses)
  double expenseTrend = 0;
  if (completedMonths.length >= 3) {
    final n = completedMonths.length.toDouble();
    final sumX = n * (n - 1) / 2;
    final sumX2 = n * (n - 1) * (2 * n - 1) / 6;
    double sumY = 0, sumXY = 0;
    for (int i = 0; i < completedMonths.length; i++) {
      sumY += completedMonths[i].expenses;
      sumXY += i * completedMonths[i].expenses;
    }
    expenseTrend = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
  }

  // Forward projection: next 3 months with trend applied
  final projections = <MonthStats>[];
  for (int i = 1; i <= 3; i++) {
    final month = DateTime(now.year, now.month + i);
    final projExpenses = (avgExpenses + expenseTrend * i).clamp(0.0, double.infinity);
    projections.add(MonthStats('${monthNames[month.month - 1]} (+$i)', avgIncome, projExpenses));
  }

  // Category breakdown for current month
  final currentMonthStart = DateTime(now.year, now.month, 1);
  final currentMonthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  final currentTxs = await repository.getAllTransactions(
      startDate: currentMonthStart, endDate: currentMonthEnd);
  final categoryTotals = <String, double>{};
  for (final tx in currentTxs) {
    if (_isRealExpense(tx.type) && tx.categoryId != null && tx.categoryId!.isNotEmpty) {
      categoryTotals[tx.categoryId!] = (categoryTotals[tx.categoryId!] ?? 0) + tx.amount;
    }
  }
  final topCategories = categoryTotals.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return ProjectionData(
    history: history,
    projections: projections,
    avgIncome: avgIncome,
    avgExpenses: avgExpenses,
    expenseTrend: expenseTrend,
    topCategoryIds: topCategories.take(5).map((e) => e.key).toList(),
    topCategoryAmounts: topCategories.take(5).map((e) => e.value).toList(),
    dataPointCount: completedMonths.length,
  );
});

class MonthStats {
  final String label;
  final double income;
  final double expenses;
  const MonthStats(this.label, this.income, this.expenses);
}

class ProjectionData {
  final List<MonthStats> history;
  final List<MonthStats> projections;
  final double avgIncome;
  final double avgExpenses;
  final double expenseTrend;
  final List<String> topCategoryIds;
  final List<double> topCategoryAmounts;
  final int dataPointCount;

  ProjectionData({
    required this.history,
    required this.projections,
    required this.avgIncome,
    required this.avgExpenses,
    required this.expenseTrend,
    required this.topCategoryIds,
    required this.topCategoryAmounts,
    required this.dataPointCount,
  });

  bool get hasEnoughData => dataPointCount >= 2;
  double get avgSavings => avgIncome - avgExpenses;
  double get savingsRate => avgIncome > 0 ? avgSavings / avgIncome : 0;
  bool get isExpenseIncreasing => expenseTrend > 10; // >10€/month trend
  bool get isExpenseDecreasing => expenseTrend < -10;
}

// ═══════════════════════════════════════════
// REPORT PERIOD PROVIDERS
// ═══════════════════════════════════════════

/// Controls which period is active in the reports screen.
/// Values: 'Este mes', '3 meses', '6 meses', 'Año'
final selectedReportPeriodProvider = StateProvider<String>((ref) => 'Este mes');

/// Returns transactions for the active report period.
/// - 'Este mes' → only the month selected by [selectedReportDateProvider]
/// - '3 meses'  → last 3 full months (relative to today)
/// - '6 meses'  → last 6 full months (relative to today)
/// - 'Año'      → current calendar year
final reportPeriodTransactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  ref.watch(recentTransactionsProvider); // invalidate together
  final repository = ref.watch(transactionRepositoryProvider);
  final period = ref.watch(selectedReportPeriodProvider);
  final selectedDate = ref.watch(selectedReportDateProvider);
  final now = DateTime.now();

  late DateTime start;
  late DateTime end;

  switch (period) {
    case '3 meses':
      start = DateTime(now.year, now.month - 2, 1);
      end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
      break;
    case '6 meses':
      start = DateTime(now.year, now.month - 5, 1);
      end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
      break;
    case 'Año':
      start = DateTime(now.year, 1, 1);
      end = DateTime(now.year, 12, 31, 23, 59, 59);
      break;
    case 'Este mes':
    default:
      start = DateTime(selectedDate.year, selectedDate.month, 1);
      end = DateTime(selectedDate.year, selectedDate.month + 1, 0, 23, 59, 59);
      break;
  }

  return await repository.getAllTransactions(startDate: start, endDate: end).timeout(
    _kDbTimeout,
    onTimeout: () => throw TimeoutException('Informe periodo: timeout de base de datos'),
  );
});

// ═══════════════════════════════════════════
// NOTIFICATIONS
// ═══════════════════════════════════════════

/// Trigger to force-refresh notifications list from DB.
final notificationsRefreshProvider = StateProvider<int>((ref) => 0);

/// All persisted notifications from the local DB, newest first.
final dbNotificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  ref.watch(notificationsRefreshProvider); // re-run when refresh is triggered
  final repo = ref.watch(notificationRepositoryProvider);
  return await repo.getAll().timeout(_kDbTimeout,
      onTimeout: () => throw TimeoutException('Notificaciones: timeout de base de datos'));
});

/// Unread count badge helper.
final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(dbNotificationsProvider).whenOrNull(
        data: (list) => list.where((n) => !n.isRead).length,
      ) ??
      0;
});
