import '../../data/models/account.dart';
import '../database/database_helper.dart';

class AccountRepository {
  final DatabaseHelper _dbHelper;

  AccountRepository(this._dbHelper);

  Future<List<Account>> getAllAccounts() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'accounts',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'sort_order ASC',
    );
    return maps.map((map) => Account.fromMap(map)).toList();
  }

  Future<Account?> getAccountById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'accounts',
      where: 'id = ? AND is_active = ?',
      whereArgs: [id, 1],
    );
    if (maps.isNotEmpty) {
      return Account.fromMap(maps.first);
    }
    return null;
  }

  Future<void> insertAccount(Account account) async {
    final db = await _dbHelper.database;
    await db.insert('accounts', account.toMap());
  }

  Future<void> updateAccount(Account account) async {
    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  /// Recalculate `current_balance` from actual transactions stored in the DB.
  /// Uses `initial_balance` as the base and adds/subtracts every non-deleted transaction.
  Future<void> recalculateBalance(String accountId) async {
    final db = await _dbHelper.database;
    final account = await getAccountById(accountId);
    if (account == null) return;

    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type IN ('income','deposit','dividend','interest') THEN amount ELSE 0 END), 0) AS total_in,
        COALESCE(SUM(CASE WHEN type IN ('expense','withdrawal','fee','investment_buy') THEN amount ELSE 0 END), 0) AS total_out
      FROM transactions
      WHERE account_id = ? AND is_deleted = 0
    ''', [accountId]);

    final totalIn  = (result.first['total_in']  as num?)?.toDouble() ?? 0.0;
    final totalOut = (result.first['total_out'] as num?)?.toDouble() ?? 0.0;
    final newBalance = account.initialBalance + totalIn - totalOut;

    await updateAccount(account.copyWith(currentBalance: newBalance));
  }

  Future<void> softDeleteAccount(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
