import '../database/database_helper.dart';

class Investment {
  final String id;
  final String name;
  final String? ticker;
  final String type; // etf, stock, crypto, bond, fund
  final String? accountId;
  final double totalInvested;
  final double currentValue;
  final double units;
  final double avgPrice;
  final String currency;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Investment({
    required this.id,
    required this.name,
    this.ticker,
    required this.type,
    this.accountId,
    this.totalInvested = 0,
    this.currentValue = 0,
    this.units = 0,
    this.avgPrice = 0,
    this.currency = 'EUR',
    this.notes,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Investment.fromMap(Map<String, dynamic> map) {
    return Investment(
      id: map['id'] as String,
      name: map['name'] as String,
      ticker: map['ticker'] as String?,
      type: map['type'] as String,
      accountId: map['account_id'] as String?,
      totalInvested: (map['total_invested'] as num?)?.toDouble() ?? 0,
      currentValue: (map['current_value'] as num?)?.toDouble() ?? 0,
      units: (map['units'] as num?)?.toDouble() ?? 0,
      avgPrice: (map['avg_price'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'EUR',
      notes: map['notes'] as String?,
      isActive: (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'ticker': ticker,
      'type': type,
      'account_id': accountId,
      'total_invested': totalInvested,
      'current_value': currentValue,
      'units': units,
      'avg_price': avgPrice,
      'currency': currency,
      'notes': notes,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  double get profitLoss => currentValue - totalInvested;
  double get profitLossPercent => totalInvested > 0 ? ((currentValue - totalInvested) / totalInvested) * 100 : 0;

  Investment copyWith({
    String? name,
    String? ticker,
    String? type,
    double? totalInvested,
    double? currentValue,
    double? units,
    double? avgPrice,
    String? notes,
    bool? isActive,
  }) {
    return Investment(
      id: id,
      name: name ?? this.name,
      ticker: ticker ?? this.ticker,
      type: type ?? this.type,
      accountId: accountId,
      totalInvested: totalInvested ?? this.totalInvested,
      currentValue: currentValue ?? this.currentValue,
      units: units ?? this.units,
      avgPrice: avgPrice ?? this.avgPrice,
      currency: currency,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

class InvestmentOperation {
  final String id;
  final String investmentId;
  final String type; // buy, sell, dividend
  final double amount;
  final double? units;
  final double? pricePerUnit;
  final double fees;
  final DateTime date;
  final String? notes;
  final DateTime createdAt;

  const InvestmentOperation({
    required this.id,
    required this.investmentId,
    required this.type,
    required this.amount,
    this.units,
    this.pricePerUnit,
    this.fees = 0,
    required this.date,
    this.notes,
    required this.createdAt,
  });

  factory InvestmentOperation.fromMap(Map<String, dynamic> map) {
    return InvestmentOperation(
      id: map['id'] as String,
      investmentId: map['investment_id'] as String,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      units: (map['units'] as num?)?.toDouble(),
      pricePerUnit: (map['price_per_unit'] as num?)?.toDouble(),
      fees: (map['fees'] as num?)?.toDouble() ?? 0,
      date: DateTime.parse(map['date'] as String),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'investment_id': investmentId,
      'type': type,
      'amount': amount,
      'units': units,
      'price_per_unit': pricePerUnit,
      'fees': fees,
      'date': date.toIso8601String(),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class InvestmentRepository {
  final DatabaseHelper _dbHelper;

  InvestmentRepository(this._dbHelper);

  Future<List<Investment>> getAllInvestments() async {
    final db = await _dbHelper.database;
    final maps = await db.query('investments', where: 'is_active = 1', orderBy: 'current_value DESC');
    return maps.map((m) => Investment.fromMap(m)).toList();
  }

  Future<int> insertInvestment(Investment inv) async {
    final db = await _dbHelper.database;
    return await db.insert('investments', inv.toMap());
  }

  Future<int> updateInvestment(Investment inv) async {
    final db = await _dbHelper.database;
    return await db.update('investments', inv.toMap(), where: 'id = ?', whereArgs: [inv.id]);
  }

  Future<int> deleteInvestment(String id) async {
    final db = await _dbHelper.database;
    await db.delete('investment_operations', where: 'investment_id = ?', whereArgs: [id]);
    return await db.delete('investments', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<InvestmentOperation>> getOperations({String? investmentId}) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'investment_operations',
      where: investmentId != null ? 'investment_id = ?' : null,
      whereArgs: investmentId != null ? [investmentId] : null,
      orderBy: 'date DESC',
      limit: 50,
    );
    return maps.map((m) => InvestmentOperation.fromMap(m)).toList();
  }

  Future<void> addOperation(InvestmentOperation op) async {
    final db = await _dbHelper.database;
    await db.insert('investment_operations', op.toMap());

    // Recalculate investment totals
    final investment = await _getInvestment(op.investmentId);
    if (investment != null) {
      double newUnits = investment.units;
      double newInvested = investment.totalInvested;

      if (op.type == 'buy') {
        newUnits += (op.units ?? 0);
        newInvested += op.amount;
      } else if (op.type == 'sell') {
        newUnits -= (op.units ?? 0);
        // Keep totalInvested as-is for P&L calculation
      }
      // dividend: no change to units/invested

      final avgPrice = newUnits > 0 ? newInvested / newUnits : 0.0;
      await db.update('investments', {
        'units': newUnits,
        'total_invested': newInvested,
        'avg_price': avgPrice,
        'current_value': newUnits * (op.pricePerUnit ?? avgPrice),
        'updated_at': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [op.investmentId]);
    }
  }

  Future<Investment?> _getInvestment(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query('investments', where: 'id = ?', whereArgs: [id], limit: 1);
    if (maps.isNotEmpty) return Investment.fromMap(maps.first);
    return null;
  }

  Future<double> getTotalPortfolioValue() async {
    final investments = await getAllInvestments();
    return investments.fold<double>(0.0, (sum, inv) => sum + inv.currentValue);
  }

  Future<double> getTotalInvested() async {
    final investments = await getAllInvestments();
    return investments.fold<double>(0.0, (sum, inv) => sum + inv.totalInvested);
  }

  /// Called when a transaction is categorized with a category that has an
  /// investment_link_id. Creates or updates the linked investment and adds
  /// an operation derived from the transaction.
  ///
  /// [investmentId]  — the Investment.id stored in category.investmentLinkId
  /// [txId]          — transaction id (used to avoid duplicate operations)
  /// [amount]        — transaction amount (always positive)
  /// [txType]        — transaction type: expense/investment_buy → 'buy';
  ///                   income/dividend → 'dividend'; sell → 'sell'
  /// [date]          — transaction date
  /// [description]   — used as investment name if it doesn't exist yet
  /// [accountId]     — account to attach investment to
  Future<void> addOperationFromTransaction({
    required String investmentId,
    required String txId,
    required double amount,
    required String txType,
    required DateTime date,
    String? description,
    String? accountId,
  }) async {
    final db = await _dbHelper.database;

    // Determine operation type from transaction type
    final String opType;
    if (txType == 'income' || txType == 'dividend') {
      opType = 'dividend';
    } else if (txType == 'sell') {
      opType = 'sell';
    } else {
      opType = 'buy'; // expense, investment_buy, etc.
    }

    // Ensure the investment exists (create with defaults if not)
    final existing = await _getInvestment(investmentId);
    if (existing == null) {
      final now = DateTime.now().toIso8601String();
      await db.insert('investments', {
        'id': investmentId,
        'name': description ?? 'Inversión vinculada',
        'ticker': null,
        'type': 'fund',
        'account_id': accountId,
        'total_invested': 0.0,
        'current_value': 0.0,
        'units': 0.0,
        'avg_price': 0.0,
        'currency': 'EUR',
        'notes': 'Creada automáticamente por categorización',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }

    // Avoid duplicate operations for the same transaction
    final dupCheck = await db.query(
      'investment_operations',
      where: 'notes = ?',
      whereArgs: ['tx:$txId'],
      limit: 1,
    );
    if (dupCheck.isNotEmpty) return;

    // Insert the operation
    final op = InvestmentOperation(
      id: 'op_${txId}_$opType',
      investmentId: investmentId,
      type: opType,
      amount: amount,
      date: date,
      notes: 'tx:$txId',
      createdAt: DateTime.now(),
    );
    await addOperation(op);
  }
}
