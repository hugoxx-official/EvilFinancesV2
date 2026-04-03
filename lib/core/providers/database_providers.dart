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

// -- Monthly Stats (income & expenses for current month) --
final monthlyStatsProvider = FutureProvider<({double income, double expenses})>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, 1);
  final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  final txs = await repository.getAllTransactions(startDate: start, endDate: end);

  double income = 0;
  double expenses = 0;
  for (final tx in txs) {
    if (tx.type == 'income') income += tx.amount;
    if (tx.type == 'expense') expenses += tx.amount;
  }
  return (income: income, expenses: expenses);
});

// -- Last 6 months stats for chart --
final last6MonthsStatsProvider = FutureProvider<List<({String label, double income, double expenses})>>((ref) async {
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
      if (tx.type == 'income') income += tx.amount;
      if (tx.type == 'expense') expenses += tx.amount;
    }
    result.add((label: monthNames[month.month - 1], income: income, expenses: expenses));
  }
  return result;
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
