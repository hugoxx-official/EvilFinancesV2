class RecurringTransaction {
  final String id;
  final String type; // 'income' | 'expense'
  final double amount;
  final String? description;
  final String? categoryId;
  final String accountId;
  final String frequency; // 'daily' | 'weekly' | 'biweekly' | 'monthly' | 'yearly'
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? nextDate;
  final DateTime? lastExecuted;
  final bool isActive;
  final bool autoCreate;
  final int reminderDays;
  final DateTime createdAt;
  final DateTime updatedAt;

  const RecurringTransaction({
    required this.id,
    required this.type,
    required this.amount,
    this.description,
    this.categoryId,
    required this.accountId,
    required this.frequency,
    required this.startDate,
    this.endDate,
    this.nextDate,
    this.lastExecuted,
    this.isActive = true,
    this.autoCreate = false,
    this.reminderDays = 3,
    required this.createdAt,
    required this.updatedAt,
  });

  String get frequencyLabel {
    switch (frequency) {
      case 'daily': return 'Diario';
      case 'weekly': return 'Semanal';
      case 'biweekly': return 'Quincenal';
      case 'monthly': return 'Mensual';
      case 'yearly': return 'Anual';
      default: return frequency;
    }
  }

  factory RecurringTransaction.fromMap(Map<String, dynamic> map) {
    return RecurringTransaction(
      id: map['id'] as String,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      description: map['description'] as String?,
      categoryId: map['category_id'] as String?,
      accountId: map['account_id'] as String,
      frequency: map['frequency'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] != null ? DateTime.tryParse(map['end_date'] as String) : null,
      nextDate: map['next_date'] != null ? DateTime.tryParse(map['next_date'] as String) : null,
      lastExecuted: map['last_executed'] != null ? DateTime.tryParse(map['last_executed'] as String) : null,
      isActive: (map['is_active'] as int?) == 1,
      autoCreate: (map['auto_create'] as int?) == 1,
      reminderDays: (map['reminder_days'] as int?) ?? 3,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'description': description,
      'category_id': categoryId,
      'account_id': accountId,
      'frequency': frequency,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'next_date': nextDate?.toIso8601String(),
      'last_executed': lastExecuted?.toIso8601String(),
      'is_active': isActive ? 1 : 0,
      'auto_create': autoCreate ? 1 : 0,
      'reminder_days': reminderDays,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  RecurringTransaction copyWith({
    String? type,
    double? amount,
    String? description,
    String? categoryId,
    String? accountId,
    String? frequency,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? nextDate,
    bool? isActive,
    bool? autoCreate,
    int? reminderDays,
  }) {
    return RecurringTransaction(
      id: id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      nextDate: nextDate ?? this.nextDate,
      lastExecuted: lastExecuted,
      isActive: isActive ?? this.isActive,
      autoCreate: autoCreate ?? this.autoCreate,
      reminderDays: reminderDays ?? this.reminderDays,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// Compute the next occurrence date after [from] based on frequency.
  DateTime computeNextDate({DateTime? from}) {
    final base = from ?? (nextDate ?? startDate);
    switch (frequency) {
      case 'daily':
        return base.add(const Duration(days: 1));
      case 'weekly':
        return base.add(const Duration(days: 7));
      case 'biweekly':
        return base.add(const Duration(days: 14));
      case 'monthly':
        return DateTime(base.year, base.month + 1, base.day);
      case 'yearly':
        return DateTime(base.year + 1, base.month, base.day);
      default:
        return DateTime(base.year, base.month + 1, base.day);
    }
  }
}
