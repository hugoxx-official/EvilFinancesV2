import 'dart:convert';

/// Transaction model
class Transaction {
  final String id;
  final String type; // income, expense, transfer
  final double amount;
  final String currency;
  final String? description;
  final String? notes;
  final DateTime date;
  final String? time;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;
  final String? subcategoryId;
  final List<String> tags;
  final bool isRecurring;
  final String? recurringId;
  final bool isFavorite;
  final bool isArchived;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? importId;
  final String? importSource;
  final List<String> attachments;
  final List<Map<String, dynamic>>? splitParts;
  final String? merchant;
  final String? location;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Transaction({
    required this.id,
    required this.type,
    required this.amount,
    this.currency = 'EUR',
    this.description,
    this.notes,
    required this.date,
    this.time,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    this.subcategoryId,
    this.tags = const [],
    this.isRecurring = false,
    this.recurringId,
    this.isFavorite = false,
    this.isArchived = false,
    this.isDeleted = false,
    this.deletedAt,
    this.importId,
    this.importSource,
    this.attachments = const [],
    this.splitParts,
    this.merchant,
    this.location,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Transaction.fromMap(Map<String, dynamic> map) {
    List<String> parseTags(String? raw) {
      if (raw == null || raw.isEmpty) return [];
      try {
        return List<String>.from(jsonDecode(raw));
      } catch (_) {
        return [];
      }
    }

    List<String> parseAttachments(String? raw) {
      if (raw == null || raw.isEmpty) return [];
      try {
        return List<String>.from(jsonDecode(raw));
      } catch (_) {
        return [];
      }
    }

    List<Map<String, dynamic>>? parseSplit(String? raw) {
      if (raw == null || raw.isEmpty) return null;
      try {
        return List<Map<String, dynamic>>.from(jsonDecode(raw));
      } catch (_) {
        return null;
      }
    }

    return Transaction(
      id: map['id'] as String,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'EUR',
      description: map['description'] as String?,
      notes: map['notes'] as String?,
      date: DateTime.parse(map['date'] as String),
      time: map['time'] as String?,
      accountId: map['account_id'] as String,
      toAccountId: map['to_account_id'] as String?,
      categoryId: map['category_id'] as String?,
      subcategoryId: map['subcategory_id'] as String?,
      tags: parseTags(map['tags'] as String?),
      isRecurring: (map['is_recurring'] as int?) == 1,
      recurringId: map['recurring_id'] as String?,
      isFavorite: (map['is_favorite'] as int?) == 1,
      isArchived: (map['is_archived'] as int?) == 1,
      isDeleted: (map['is_deleted'] as int?) == 1,
      deletedAt: map['deleted_at'] != null
          ? DateTime.parse(map['deleted_at'] as String)
          : null,
      importId: map['import_id'] as String?,
      importSource: map['import_source'] as String?,
      attachments: parseAttachments(map['attachments'] as String?),
      splitParts: parseSplit(map['split_parts'] as String?),
      merchant: map['merchant'] as String?,
      location: map['location'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'currency': currency,
      'description': description,
      'notes': notes,
      'date': date.toIso8601String(),
      'time': time,
      'account_id': accountId,
      'to_account_id': toAccountId,
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'tags': tags.isNotEmpty ? jsonEncode(tags) : null,
      'is_recurring': isRecurring ? 1 : 0,
      'recurring_id': recurringId,
      'is_favorite': isFavorite ? 1 : 0,
      'is_archived': isArchived ? 1 : 0,
      'is_deleted': isDeleted ? 1 : 0,
      'deleted_at': deletedAt?.toIso8601String(),
      'import_id': importId,
      'import_source': importSource,
      'attachments': attachments.isNotEmpty ? jsonEncode(attachments) : null,
      'split_parts': splitParts != null ? jsonEncode(splitParts) : null,
      'merchant': merchant,
      'location': location,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Transaction copyWith({
    String? type,
    double? amount,
    String? description,
    String? notes,
    DateTime? date,
    String? time,
    String? accountId,
    String? toAccountId,
    String? categoryId,
    String? subcategoryId,
    List<String>? tags,
    bool? isRecurring,
    bool? isFavorite,
    bool? isArchived,
    bool? isDeleted,
    DateTime? deletedAt,
    String? merchant,
  }) {
    return Transaction(
      id: id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      date: date ?? this.date,
      time: time ?? this.time,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      tags: tags ?? this.tags,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringId: recurringId,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      importId: importId,
      importSource: importSource,
      attachments: attachments,
      splitParts: splitParts,
      merchant: merchant ?? this.merchant,
      location: location,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// The display amount (positive for income, negative for expense)
  double get signedAmount {
    if (type == 'expense') return -amount.abs();
    return amount.abs();
  }

  String get typeLabel {
    switch (type) {
      case 'income':
        return 'Ingreso';
      case 'expense':
        return 'Gasto';
      case 'transfer':
        return 'Transferencia';
      default:
        return type;
    }
  }
}
