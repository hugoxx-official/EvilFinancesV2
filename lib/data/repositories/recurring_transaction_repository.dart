import '../database/database_helper.dart';
import '../models/recurring_transaction.dart';

class RecurringTransactionRepository {
  final DatabaseHelper _db;

  RecurringTransactionRepository(this._db);

  Future<List<RecurringTransaction>> getAll({bool activeOnly = false}) async {
    final db = await _db.database;
    final where = activeOnly ? 'is_active = 1' : null;
    final maps = await db.query('recurring_transactions', where: where, orderBy: 'next_date ASC');
    return maps.map(RecurringTransaction.fromMap).toList();
  }

  /// Returns active recurring transactions whose next_date falls within [days] days from now.
  Future<List<RecurringTransaction>> getUpcoming({int days = 30}) async {
    final db = await _db.database;
    final now = DateTime.now();
    final limit = now.add(Duration(days: days));
    final maps = await db.query(
      'recurring_transactions',
      where: 'is_active = 1 AND next_date IS NOT NULL AND next_date >= ? AND next_date <= ?',
      whereArgs: [now.toIso8601String(), limit.toIso8601String()],
      orderBy: 'next_date ASC',
    );
    return maps.map(RecurringTransaction.fromMap).toList();
  }

  Future<String> insert(RecurringTransaction rt) async {
    final db = await _db.database;
    await db.insert('recurring_transactions', rt.toMap());
    return rt.id;
  }

  Future<void> update(RecurringTransaction rt) async {
    final db = await _db.database;
    await db.update('recurring_transactions', rt.toMap(), where: 'id = ?', whereArgs: [rt.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setActive(String id, {required bool active}) async {
    final db = await _db.database;
    await db.update(
      'recurring_transactions',
      {'is_active': active ? 1 : 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
