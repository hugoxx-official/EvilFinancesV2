import '../database/database_helper.dart';

class AutoRule {
  final String id;
  final String name;
  final String conditionField;
  final String conditionOperator;
  final String conditionValue;
  final String actionType;
  final String actionValue;
  final int timesApplied;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AutoRule({
    required this.id,
    required this.name,
    this.conditionField = 'description',
    this.conditionOperator = 'contains',
    required this.conditionValue,
    this.actionType = 'set_category',
    required this.actionValue,
    this.timesApplied = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AutoRule.fromMap(Map<String, dynamic> map) {
    return AutoRule(
      id: map['id'] as String,
      name: map['name'] as String,
      conditionField: (map['condition_field'] as String?) ?? 'description',
      conditionOperator: (map['condition_operator'] as String?) ?? 'contains',
      conditionValue: map['condition_value'] as String,
      actionType: (map['action_type'] as String?) ?? 'set_category',
      actionValue: map['action_value'] as String,
      timesApplied: (map['times_applied'] as int?) ?? 0,
      isActive: (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'condition_field': conditionField,
      'condition_operator': conditionOperator,
      'condition_value': conditionValue,
      'action_type': actionType,
      'action_value': actionValue,
      'times_applied': timesApplied,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  AutoRule copyWith({String? name, String? conditionValue, String? actionValue, bool? isActive, int? timesApplied}) {
    return AutoRule(
      id: id,
      name: name ?? this.name,
      conditionField: conditionField,
      conditionOperator: conditionOperator,
      conditionValue: conditionValue ?? this.conditionValue,
      actionType: actionType,
      actionValue: actionValue ?? this.actionValue,
      timesApplied: timesApplied ?? this.timesApplied,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// Check if a transaction description matches this rule
  bool matches(String description) {
    final descLower = description.toLowerCase();
    final valueLower = conditionValue.toLowerCase();
    switch (conditionOperator) {
      case 'contains':
        return descLower.contains(valueLower);
      case 'starts_with':
        return descLower.startsWith(valueLower);
      case 'equals':
        return descLower == valueLower;
      default:
        return descLower.contains(valueLower);
    }
  }
}

class RuleRepository {
  final DatabaseHelper _dbHelper;

  RuleRepository(this._dbHelper);

  Future<List<AutoRule>> getAllRules() async {
    final db = await _dbHelper.database;
    final maps = await db.query('rules', orderBy: 'is_active DESC, times_applied DESC');
    return maps.map((m) => AutoRule.fromMap(m)).toList();
  }

  Future<int> insertRule(AutoRule rule) async {
    final db = await _dbHelper.database;
    return await db.insert('rules', rule.toMap());
  }

  Future<int> updateRule(AutoRule rule) async {
    final db = await _dbHelper.database;
    return await db.update('rules', rule.toMap(), where: 'id = ?', whereArgs: [rule.id]);
  }

  Future<int> deleteRule(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('rules', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> incrementApplied(String ruleId) async {
    final db = await _dbHelper.database;
    await db.rawUpdate('UPDATE rules SET times_applied = times_applied + 1, updated_at = ? WHERE id = ?', [DateTime.now().toIso8601String(), ruleId]);
  }

  /// Apply all active rules to a description and return the matching category
  Future<String?> applyRules(String description) async {
    final rules = await getAllRules();
    for (final rule in rules) {
      if (rule.isActive && rule.matches(description)) {
        await incrementApplied(rule.id);
        return rule.actionValue; // category_id
      }
    }
    return null;
  }
}
