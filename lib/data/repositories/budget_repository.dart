import '../database/database_helper.dart';
import '../models/category.dart';

class BudgetRepository {
  final DatabaseHelper _dbHelper;

  BudgetRepository(this._dbHelper);

  Future<List<Budget>> getAllBudgets({int? month, int? year}) async {
    final db = await _dbHelper.database;
    String? where;
    List<dynamic>? whereArgs;
    if (month != null && year != null) {
      where = 'month = ? AND year = ?';
      whereArgs = [month, year];
    } else if (year != null) {
      where = 'year = ?';
      whereArgs = [year];
    }
    final List<Map<String, dynamic>> maps = await db.query(
      'budgets',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => Budget.fromMap(maps[i]));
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

  /// Recalculate the `spent` field for all budgets in a given month
  /// by summing actual expense transactions with matching category.
  Future<void> recalculateBudgetsForMonth(int month, int year) async {
    final db = await _dbHelper.database;
    final budgets = await getAllBudgets(month: month, year: year);
    if (budgets.isEmpty) return;

    final start = DateTime(year, month, 1).toIso8601String();
    final end = DateTime(year, month + 1, 0, 23, 59, 59).toIso8601String();

    for (final budget in budgets) {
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

  /// Copy budgets from a previous month
  Future<void> copyFromPreviousMonth(int fromMonth, int fromYear, int toMonth, int toYear) async {
    final budgets = await getAllBudgets(month: fromMonth, year: fromYear);
    for (final b in budgets) {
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
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await insertBudget(newBudget);
    }
  }
}
