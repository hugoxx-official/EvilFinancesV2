import '../database/database_helper.dart';
import '../models/category.dart';

class BudgetRepository {
  final DatabaseHelper _dbHelper;

  BudgetRepository(this._dbHelper);

  Future<List<Budget>> getAllBudgets({int? month, int? year}) async {
    final db = await _dbHelper.database;

    if (month != null && year != null) {
      // Regular budgets for this specific month
      final regularMaps = await db.query(
        'budgets',
        where: 'month = ? AND year = ? AND (is_recurring = 0 OR is_recurring IS NULL)',
        whereArgs: [month, year],
        orderBy: 'created_at DESC',
      );

      // Recurring templates (month=NULL, is_recurring=1)
      final recurringMaps = await db.query(
        'budgets',
        where: 'is_recurring = 1 AND month IS NULL',
        orderBy: 'created_at DESC',
      );

      final start = DateTime(year, month, 1).toIso8601String();
      final end = DateTime(year, month + 1, 0, 23, 59, 59).toIso8601String();

      // Compute spent for each recurring template for the requested month
      final recurringWithSpent = await Future.wait(recurringMaps.map((map) async {
        final mutable = Map<String, dynamic>.from(map);
        if (map['category_id'] != null) {
          final result = await db.rawQuery('''
            SELECT COALESCE(SUM(amount), 0) AS total
            FROM transactions
            WHERE category_id = ?
              AND type = 'expense'
              AND date >= ?
              AND date <= ?
              AND is_deleted = 0
          ''', [map['category_id'], start, end]);
          mutable['spent'] = (result.first['total'] as num?)?.toDouble() ?? 0.0;
        } else {
          mutable['spent'] = 0.0;
        }
        return mutable;
      }));

      return [
        ...regularMaps.map((m) => Budget.fromMap(m)),
        ...recurringWithSpent.map((m) => Budget.fromMap(m)),
      ];
    } else if (year != null) {
      final maps = await db.query('budgets', where: 'year = ?', whereArgs: [year], orderBy: 'created_at DESC');
      return maps.map((m) => Budget.fromMap(m)).toList();
    } else {
      final maps = await db.query('budgets', orderBy: 'created_at DESC');
      return maps.map((m) => Budget.fromMap(m)).toList();
    }
  }

  Future<int> insertBudget(Budget budget) async {
    final db = await _dbHelper.database;
    return await db.insert('budgets', budget.toMap());
  }

  Future<int> updateBudget(Budget budget) async {
    final db = await _dbHelper.database;
    return await db.update('budgets', budget.toMap(), where: 'id = ?', whereArgs: [budget.id]);
  }

  Future<int> deleteBudget(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateSpent(String budgetId, double spent) async {
    final db = await _dbHelper.database;
    return await db.update('budgets', {'spent': spent, 'updated_at': DateTime.now().toIso8601String()}, where: 'id = ?', whereArgs: [budgetId]);
  }

  /// Recalculate the `spent` field for all non-recurring budgets in a given month.
  /// Recurring budgets compute spent dynamically in getAllBudgets — no stored value to update.
  Future<void> recalculateBudgetsForMonth(int month, int year) async {
    final db = await _dbHelper.database;
    final budgets = await getAllBudgets(month: month, year: year);
    final nonRecurring = budgets.where((b) => !b.isRecurring).toList();
    if (nonRecurring.isEmpty) return;

    final start = DateTime(year, month, 1).toIso8601String();
    final end = DateTime(year, month + 1, 0, 23, 59, 59).toIso8601String();

    for (final budget in nonRecurring) {
      if (budget.categoryId == null) continue;
      final result = await db.rawQuery('''
        SELECT COALESCE(SUM(amount), 0) AS total
        FROM transactions
        WHERE category_id = ?
          AND type = 'expense'
          AND date >= ?
          AND date <= ?
          AND is_deleted = 0
      ''', [budget.categoryId, start, end]);
      final total = (result.first['total'] as num?)?.toDouble() ?? 0.0;
      await updateSpent(budget.id, total);
    }
  }

  /// Copy non-recurring budgets from a previous month.
  /// Recurring budgets are always shown automatically, no need to copy.
  Future<void> copyFromPreviousMonth(int fromMonth, int fromYear, int toMonth, int toYear) async {
    final budgets = await getAllBudgets(month: fromMonth, year: fromYear);
    for (final b in budgets) {
      if (b.isRecurring) continue; // recurring templates are already active for all months
      final newBudget = Budget(
        id: 'bud_${DateTime.now().millisecondsSinceEpoch}_${b.categoryId ?? 'global'}',
        name: b.name,
        categoryId: b.categoryId,
        amount: b.amount,
        period: b.period,
        month: toMonth,
        year: toYear,
        spent: 0,
        alertThreshold: b.alertThreshold,
        isActive: true,
        isRecurring: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await insertBudget(newBudget);
    }
  }
}
