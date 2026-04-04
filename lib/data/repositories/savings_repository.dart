import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/category.dart';

class SavingsRepository {
  final DatabaseHelper _dbHelper;

  SavingsRepository(this._dbHelper);

  Future<List<SavingsGoal>> getAllGoals() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'savings_goals',
      where: 'is_active = 1',
      orderBy: 'priority ASC, created_at DESC',
    );
    return List.generate(maps.length, (i) => SavingsGoal.fromMap(maps[i]));
  }

  Future<int> insertGoal(SavingsGoal goal) async {
    final db = await _dbHelper.database;
    return await db.insert('savings_goals', goal.toMap());
  }

  Future<int> updateGoal(SavingsGoal goal) async {
    final db = await _dbHelper.database;
    return await db.update('savings_goals', goal.toMap(), where: 'id = ?', whereArgs: [goal.id]);
  }

  Future<int> deleteGoal(String id) async {
    final db = await _dbHelper.database;
    // Also delete contributions
    await db.delete('savings_contributions', where: 'goal_id = ?', whereArgs: [id]);
    return await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addContribution(String goalId, double amount, {String? notes}) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    // Insert contribution record
    await db.insert('savings_contributions', {
      'id': const Uuid().v4(),
      'goal_id': goalId,
      'amount': amount,
      'date': now.toIso8601String(),
      'notes': notes,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });
    // Update goal current_amount
    await db.rawUpdate(
      'UPDATE savings_goals SET current_amount = current_amount + ?, updated_at = ? WHERE id = ?',
      [amount, now.toIso8601String(), goalId],
    );
  }

  Future<List<Map<String, dynamic>>> getContributions(String goalId) async {
    final db = await _dbHelper.database;
    return await db.query('savings_contributions', where: 'goal_id = ?', whereArgs: [goalId], orderBy: 'date DESC');
  }
}
