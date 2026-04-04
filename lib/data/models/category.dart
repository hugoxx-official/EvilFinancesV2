import 'dart:convert';

/// Category model with subcategory support
class Category {
  final String id;
  final String name;
  final String? parentId;
  final String type; // income, expense, transfer
  final String? icon;
  final String? color;
  final int sortOrder;
  final bool isSystem;
  final bool isActive;
  final List<String> keywords;
  final String? investmentLinkId; // linked Investment.id — auto-creates portfolio entry on categorization
  final DateTime createdAt;
  final DateTime updatedAt;

  const Category({
    required this.id,
    required this.name,
    this.parentId,
    required this.type,
    this.icon,
    this.color,
    this.sortOrder = 0,
    this.isSystem = false,
    this.isActive = true,
    this.keywords = const [],
    this.investmentLinkId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    List<String> parseKeywords(String? raw) {
      if (raw == null || raw.isEmpty) return [];
      try {
        return List<String>.from(jsonDecode(raw));
      } catch (_) {
        return [];
      }
    }

    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      parentId: map['parent_id'] as String?,
      type: map['type'] as String,
      icon: map['icon'] as String?,
      color: map['color'] as String?,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      isSystem: (map['is_system'] as int?) == 1,
      isActive: (map['is_active'] as int?) == 1,
      keywords: parseKeywords(map['keywords'] as String?),
      investmentLinkId: map['investment_link_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'parent_id': parentId,
      'type': type,
      'icon': icon,
      'color': color,
      'sort_order': sortOrder,
      'is_system': isSystem ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'keywords': keywords.isNotEmpty ? jsonEncode(keywords) : '[]',
      'investment_link_id': investmentLinkId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Category copyWith({
    String? name,
    String? parentId,
    String? type,
    String? icon,
    String? color,
    int? sortOrder,
    bool? isActive,
    List<String>? keywords,
    Object? investmentLinkId = _sentinel,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
      isSystem: isSystem,
      isActive: isActive ?? this.isActive,
      keywords: keywords ?? this.keywords,
      investmentLinkId: investmentLinkId == _sentinel
          ? this.investmentLinkId
          : investmentLinkId as String?,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  bool get isSubcategory => parentId != null;
  bool get hasInvestmentLink => investmentLinkId != null && investmentLinkId!.isNotEmpty;
}

// Sentinel for copyWith nullable override
const Object _sentinel = Object();

/// Budget model
class Budget {
  final String id;
  final String? name;
  final String? categoryId;
  final double amount;
  final String period;
  final int? month;
  final int year;
  final double spent;
  final double alertThreshold;
  final bool isActive;
  final bool isRecurring; // repite cada mes automáticamente
  final DateTime createdAt;
  final DateTime updatedAt;

  const Budget({
    required this.id,
    this.name,
    this.categoryId,
    required this.amount,
    required this.period,
    this.month,
    required this.year,
    this.spent = 0,
    this.alertThreshold = 0.8,
    this.isActive = true,
    this.isRecurring = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as String,
      name: map['name'] as String?,
      categoryId: map['category_id'] as String?,
      amount: (map['amount'] as num).toDouble(),
      period: map['period'] as String,
      month: map['month'] as int?,
      year: map['year'] as int,
      spent: (map['spent'] as num?)?.toDouble() ?? 0,
      alertThreshold: (map['alert_threshold'] as num?)?.toDouble() ?? 0.8,
      isActive: (map['is_active'] as int?) == 1,
      isRecurring: (map['is_recurring'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category_id': categoryId,
      'amount': amount,
      'period': period,
      'month': month,
      'year': year,
      'spent': spent,
      'alert_threshold': alertThreshold,
      'is_active': isActive ? 1 : 0,
      'is_recurring': isRecurring ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Budget copyWith({double? spent, double? amount, bool? isActive}) {
    return Budget(
      id: id, name: name, categoryId: categoryId,
      amount: amount ?? this.amount, period: period,
      month: month, year: year,
      spent: spent ?? this.spent,
      alertThreshold: alertThreshold,
      isActive: isActive ?? this.isActive,
      isRecurring: isRecurring,
      createdAt: createdAt, updatedAt: DateTime.now(),
    );
  }

  double get remaining => amount - spent;
  double get progress => amount > 0 ? (spent / amount).clamp(0.0, 1.5) : 0;
  bool get isOverBudget => spent > amount;
  bool get isNearLimit => progress >= alertThreshold;
}

/// Savings Goal model
class SavingsGoal {
  final String id;
  final String name;
  final String? description;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadline;
  final String? icon;
  final String? color;
  final int priority;
  final bool isCompleted;
  final bool isActive;
  final String? accountId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SavingsGoal({
    required this.id,
    required this.name,
    this.description,
    required this.targetAmount,
    this.currentAmount = 0,
    this.deadline,
    this.icon,
    this.color,
    this.priority = 0,
    this.isCompleted = false,
    this.isActive = true,
    this.accountId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SavingsGoal.fromMap(Map<String, dynamic> map) {
    return SavingsGoal(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      targetAmount: (map['target_amount'] as num).toDouble(),
      currentAmount: (map['current_amount'] as num?)?.toDouble() ?? 0,
      deadline: map['deadline'] != null
          ? DateTime.parse(map['deadline'] as String)
          : null,
      icon: map['icon'] as String?,
      color: map['color'] as String?,
      priority: (map['priority'] as int?) ?? 0,
      isCompleted: (map['is_completed'] as int?) == 1,
      isActive: (map['is_active'] as int?) == 1,
      accountId: map['account_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'deadline': deadline?.toIso8601String(),
      'icon': icon,
      'color': color,
      'priority': priority,
      'is_completed': isCompleted ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'account_id': accountId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  double get progress => targetAmount > 0
      ? (currentAmount / targetAmount).clamp(0.0, 1.0)
      : 0;

  double get remaining => targetAmount - currentAmount;

  int? get daysRemaining {
    if (deadline == null) return null;
    return deadline!.difference(DateTime.now()).inDays;
  }

  double? get monthlyNeeded {
    if (deadline == null || remaining <= 0) return null;
    final months = deadline!.difference(DateTime.now()).inDays / 30;
    if (months <= 0) return remaining;
    return remaining / months;
  }
}
