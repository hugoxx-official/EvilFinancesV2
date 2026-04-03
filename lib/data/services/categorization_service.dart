/// Service to auto-categorize transactions based on rules and keywords
class CategorizationService {
  CategorizationService._();

  /// Try to find the best matching category for a transaction description
  static String? findCategory(
    String description,
    List<CategoryRule> rules,
  ) {
    if (description.isEmpty) return null;

    final normalizedDesc = description.toLowerCase().trim();

    // Check rules in priority order
    for (final rule in rules) {
      for (final keyword in rule.keywords) {
        if (normalizedDesc.contains(keyword.toLowerCase())) {
          return rule.categoryId;
        }
      }
    }

    return null;
  }

  /// Auto-categorize a batch of transactions
  static List<Map<String, dynamic>> categorizeAll(
    List<Map<String, dynamic>> transactions,
    List<CategoryRule> rules,
  ) {
    return transactions.map((tx) {
      final description = tx['description']?.toString() ?? '';
      final merchant = tx['merchant']?.toString() ?? '';
      final searchText = '$description $merchant';

      final categoryId = findCategory(searchText, rules);
      if (categoryId != null) {
        tx['category_id'] = categoryId;
        tx['auto_categorized'] = true;
      }
      return tx;
    }).toList();
  }

  /// Suggest new rules based on uncategorized transactions
  static List<RuleSuggestion> suggestRules(
    List<Map<String, dynamic>> uncategorized,
    List<Map<String, dynamic>> categorized,
  ) {
    final suggestions = <RuleSuggestion>[];

    // Find patterns in categorized transactions
    final patterns = <String, Map<String, int>>{};

    for (final tx in categorized) {
      final desc = (tx['description'] ?? '').toString().toLowerCase();
      final categoryId = tx['category_id']?.toString();
      if (desc.isEmpty || categoryId == null) continue;

      // Extract potential keywords (words with 4+ chars)
      final words = desc.split(RegExp(r'\s+')).where((w) => w.length >= 4);
      for (final word in words) {
        patterns.putIfAbsent(word, () => {});
        patterns[word]!.update(categoryId, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    // Check if any uncategorized transactions match these patterns
    for (final tx in uncategorized) {
      final desc = (tx['description'] ?? '').toString().toLowerCase();
      for (final entry in patterns.entries) {
        if (desc.contains(entry.key)) {
          // Find the most common category for this keyword
          final topCategory = entry.value.entries
              .reduce((a, b) => a.value > b.value ? a : b);
          if (topCategory.value >= 2) {
            suggestions.add(RuleSuggestion(
              keyword: entry.key,
              categoryId: topCategory.key,
              confidence: (topCategory.value / entry.value.values.fold(0, (a, b) => a + b)),
              matchCount: topCategory.value,
            ));
          }
        }
      }
    }

    // Deduplicate and sort by confidence
    final seen = <String>{};
    return suggestions
        .where((s) => seen.add('${s.keyword}_${s.categoryId}'))
        .toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
  }
}

/// Rule for auto-categorization
class CategoryRule {
  final String categoryId;
  final List<String> keywords;
  final int priority;

  const CategoryRule({
    required this.categoryId,
    required this.keywords,
    this.priority = 0,
  });
}

/// Suggested rule from pattern analysis
class RuleSuggestion {
  final String keyword;
  final String categoryId;
  final double confidence;
  final int matchCount;

  const RuleSuggestion({
    required this.keyword,
    required this.categoryId,
    required this.confidence,
    required this.matchCount,
  });
}
