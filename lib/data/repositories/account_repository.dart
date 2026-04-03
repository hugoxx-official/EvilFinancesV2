import '../../data/models/account.dart';
import '../database/database_helper.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AccountRepository {
  final DatabaseHelper _dbHelper;
  final List<Account> _webAccounts = [
     Account(
        id: 'acc_bank_main',
        name: 'Cuenta Principal',
        type: 'bank',
        currency: 'EUR',
        initialBalance: 0,
        currentBalance: 0,
        color: '#00FFA3',
        icon: 'bank',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      )
  ];

  AccountRepository(this._dbHelper);

  Future<List<Account>> getAllAccounts() async {
    if (kIsWeb) return _webAccounts;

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
    if (kIsWeb) return _webAccounts.where((a) => a.id == id).firstOrNull;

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
    if (kIsWeb) {
      _webAccounts.add(account);
      return;
    }

    final db = await _dbHelper.database;
    await db.insert('accounts', account.toMap());
  }

  Future<void> updateAccount(Account account) async {
    if (kIsWeb) {
      final idx = _webAccounts.indexWhere((a) => a.id == account.id);
      if (idx != -1) _webAccounts[idx] = account;
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<void> softDeleteAccount(String id) async {
    if (kIsWeb) {
      _webAccounts.removeWhere((a) => a.id == id);
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
