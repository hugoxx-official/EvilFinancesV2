/// Account model
class Account {
  final String id;
  final String name;
  final String type; // bank, cash, broker, savings, credit_card
  final String currency;
  final double initialBalance;
  final double currentBalance;
  final String? color;
  final String? icon;
  final bool isActive;
  final bool isVisible;
  final int sortOrder;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Account({
    required this.id,
    required this.name,
    required this.type,
    this.currency = 'EUR',
    this.initialBalance = 0,
    this.currentBalance = 0,
    this.color,
    this.icon,
    this.isActive = true,
    this.isVisible = true,
    this.sortOrder = 0,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      currency: map['currency'] as String? ?? 'EUR',
      initialBalance: (map['initial_balance'] as num?)?.toDouble() ?? 0,
      currentBalance: (map['current_balance'] as num?)?.toDouble() ?? 0,
      color: map['color'] as String?,
      icon: map['icon'] as String?,
      isActive: (map['is_active'] as int?) == 1,
      isVisible: (map['is_visible'] as int?) == 1,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'currency': currency,
      'initial_balance': initialBalance,
      'current_balance': currentBalance,
      'color': color,
      'icon': icon,
      'is_active': isActive ? 1 : 0,
      'is_visible': isVisible ? 1 : 0,
      'sort_order': sortOrder,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Account copyWith({
    String? name,
    String? type,
    String? currency,
    double? initialBalance,
    double? currentBalance,
    String? color,
    String? icon,
    bool? isActive,
    bool? isVisible,
    int? sortOrder,
    String? notes,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      isVisible: isVisible ?? this.isVisible,
      sortOrder: sortOrder ?? this.sortOrder,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  String get typeLabel {
    switch (type) {
      case 'bank':
        return 'Banco';
      case 'cash':
        return 'Efectivo';
      case 'broker':
        return 'Broker';
      case 'savings':
        return 'Ahorro';
      case 'credit_card':
        return 'Tarjeta crédito';
      default:
        return type;
    }
  }
}
