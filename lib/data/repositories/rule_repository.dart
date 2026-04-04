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

  /// Apply all active rules to ALL existing transactions in the database.
  /// [onlyUncategorized] — if true, only touches transactions with no category_id.
  /// [specificRuleId]   — if set, applies only that rule (ignores others).
  /// Returns an [ApplyRulesResult] with detailed counts.
  Future<ApplyRulesResult> applyAllToExisting({
    bool onlyUncategorized = true,
    String? specificRuleId,
    void Function(int done, int total)? onProgress,
  }) async {
    final db = await _dbHelper.database;

    // Load rules to apply
    final allRules = await getAllRules();
    final rulesToApply = specificRuleId != null
        ? allRules.where((r) => r.id == specificRuleId && r.isActive).toList()
        : allRules.where((r) => r.isActive).toList();

    if (rulesToApply.isEmpty) {
      return ApplyRulesResult(updated: 0, skipped: 0, rulesApplied: {});
    }

    // Load transactions (all or only uncategorized)
    final String? whereClause =
        onlyUncategorized ? "category_id IS NULL OR category_id = ''" : null;
    final txMaps = await db.query(
      'transactions',
      columns: ['id', 'description', 'category_id'],
      where: whereClause,
    );

    int updated = 0;
    int skipped = 0;
    final Map<String, int> rulesApplied = {};
    final total = txMaps.length;

    for (int i = 0; i < txMaps.length; i++) {
      final txMap = txMaps[i];
      final id = txMap['id'] as String;
      final description = (txMap['description'] as String?) ?? '';

      String? matchedCategoryId;
      String? matchedRuleId;

      for (final rule in rulesToApply) {
        if (rule.matches(description)) {
          matchedCategoryId = rule.actionValue;
          matchedRuleId = rule.id;
          break; // first matching rule wins (priority order)
        }
      }

      if (matchedCategoryId != null && matchedRuleId != null) {
        await db.update(
          'transactions',
          {
            'category_id': matchedCategoryId,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        await incrementApplied(matchedRuleId);
        rulesApplied[matchedRuleId] = (rulesApplied[matchedRuleId] ?? 0) + 1;
        updated++;
      } else {
        skipped++;
      }

      onProgress?.call(i + 1, total);
    }

    return ApplyRulesResult(
      updated: updated,
      skipped: skipped,
      rulesApplied: rulesApplied,
    );
  }
}

/// Result of a bulk rule-application operation.
class ApplyRulesResult {
  final int updated;
  final int skipped;
  final Map<String, int> rulesApplied;

  ApplyRulesResult({
    required this.updated,
    required this.skipped,
    required this.rulesApplied,
  });

  int get total => updated + skipped;
  bool get isEmpty => updated == 0;
}
