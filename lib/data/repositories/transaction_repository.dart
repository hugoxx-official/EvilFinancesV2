import 'package:sqflite/sqflite.dart' hide Transaction;
import '../../data/models/transaction.dart';
import '../database/database_helper.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class TransactionRepository {
  final DatabaseHelper _dbHelper;
  final List<Transaction> _webTransactions = [];

  TransactionRepository(this._dbHelper);

  Future<List<Transaction>> getAllTransactions({
    String? accountId,
    String? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    if (kIsWeb) {
      var filtered = List<Transaction>.from(_webTransactions);
      filtered.sort((a, b) => b.date.compareTo(a.date));
      if (limit != null && filtered.length > limit) {
        return filtered.take(limit).toList();
      }
      return filtered;
    }

    final db = await _dbHelper.database;
    
    String where = 'is_deleted = ?';
    List<dynamic> whereArgs = [0];

    if (accountId != null) {
      where += ' AND account_id = ?';
      whereArgs.add(accountId);
    }
    
    if (categoryId != null) {
      where += ' AND category_id = ?';
      whereArgs.add(categoryId);
    }

    if (startDate != null) {
      where += ' AND date >= ?';
      whereArgs.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      where += ' AND date <= ?';
      whereArgs.add(endDate.toIso8601String());
    }

    final maps = await db.query(
      'transactions',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'date DESC, created_at DESC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<void> insertTransaction(Transaction transaction) async {
    if (kIsWeb) {
      _webTransactions.add(transaction);
      return;
    }

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'transactions',
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Update account balance
      if (transaction.type == 'income' || transaction.type == 'deposit' || transaction.type == 'dividend') {
        await txn.rawUpdate(
          'UPDATE accounts SET current_balance = current_balance + ? WHERE id = ?',
          [transaction.amount.abs(), transaction.accountId],
        );
      } else if (transaction.type == 'expense' || transaction.type == 'investment_buy') {
        await txn.rawUpdate(
          'UPDATE accounts SET current_balance = current_balance - ? WHERE id = ?',
          [transaction.amount.abs(), transaction.accountId],
        );
      }
    });
  }

  Future<void> insertMultipleTransactions(List<Transaction> transactions) async {
    if (kIsWeb) {
      _webTransactions.addAll(transactions);
      return;
    }

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      
      final Map<String, double> accountBalanceUpdates = {};

      for (var transaction in transactions) {
        batch.insert(
          'transactions',
          transaction.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        // Pre-calculate balance updates
        if (transaction.type == 'income' || transaction.type == 'deposit' || transaction.type == 'dividend') {
          accountBalanceUpdates[transaction.accountId] = 
              (accountBalanceUpdates[transaction.accountId] ?? 0) + transaction.amount.abs();
        } else if (transaction.type == 'expense' || transaction.type == 'investment_buy') {
          accountBalanceUpdates[transaction.accountId] = 
              (accountBalanceUpdates[transaction.accountId] ?? 0) - transaction.amount.abs();
        }
      }

      for (var entry in accountBalanceUpdates.entries) {
        if (entry.value > 0) {
          batch.rawUpdate(
            'UPDATE accounts SET current_balance = current_balance + ? WHERE id = ?',
            [entry.value.abs(), entry.key],
          );
        } else if (entry.value < 0) {
          batch.rawUpdate(
            'UPDATE accounts SET current_balance = current_balance - ? WHERE id = ?',
            [entry.value.abs(), entry.key],
          );
        }
      }

      await batch.commit(noResult: true);
    });
  }

  Future<void> updateTransaction(Transaction transaction) async {
    if (kIsWeb) {
      final idx = _webTransactions.indexWhere((t) => t.id == transaction.id);
      if (idx >= 0) _webTransactions[idx] = transaction;
      return;
    }

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final oldTxMaps = await txn.query('transactions', where: 'id = ?', whereArgs: [transaction.id]);
      if (oldTxMaps.isNotEmpty) {
        final oldTx = Transaction.fromMap(oldTxMaps.first);
        if (oldTx.type == 'income' || oldTx.type == 'deposit' || oldTx.type == 'dividend') {
          await txn.rawUpdate('UPDATE accounts SET current_balance = current_balance - ? WHERE id = ?', [oldTx.amount.abs(), oldTx.accountId]);
        } else {
          await txn.rawUpdate('UPDATE accounts SET current_balance = current_balance + ? WHERE id = ?', [oldTx.amount.abs(), oldTx.accountId]);
        }
      }
      
      await txn.update('transactions', transaction.toMap(), where: 'id = ?', whereArgs: [transaction.id]);
      
      if (transaction.type == 'income' || transaction.type == 'deposit' || transaction.type == 'dividend') {
        await txn.rawUpdate('UPDATE accounts SET current_balance = current_balance + ? WHERE id = ?', [transaction.amount.abs(), transaction.accountId]);
      } else {
        await txn.rawUpdate('UPDATE accounts SET current_balance = current_balance - ? WHERE id = ?', [transaction.amount.abs(), transaction.accountId]);
      }
    });
  }

  Future<void> deleteTransactionsByImportId(String importId) async {
    if (kIsWeb) {
      _webTransactions.removeWhere((tx) => tx.importId == importId);
      return;
    }

    final db = await _dbHelper.database;
    await db.delete(
      'transactions',
      where: 'import_id = ?',
      whereArgs: [importId],
    );
  }

  Future<List<Map<String, dynamic>>> getImportHistory() async {
    if (kIsWeb) {
      final Map<String, Map<String, dynamic>> grouped = {};
      for (var tx in _webTransactions) {
        if (tx.importId == null) continue;
        if (!grouped.containsKey(tx.importId)) {
          grouped[tx.importId!] = {
            'importId': tx.importId,
            'count': 1,
            'date': tx.createdAt.toIso8601String(),
          };
        } else {
          grouped[tx.importId!]!['count'] = (grouped[tx.importId!]!['count'] as int) + 1;
        }
      }
      return grouped.values.toList()..sort((a, b) => b['date'].compareTo(a['date']));
    }

    final db = await _dbHelper.database;
    final results = await db.rawQuery('''
      SELECT import_id as importId, COUNT(*) as count, MAX(created_at) as date
      FROM transactions
      WHERE import_id IS NOT NULL AND import_id != ''
      GROUP BY import_id
      ORDER BY date DESC
    ''');
    
    return results;
  }
}
