import 'dart:convert';

/// Advanced auto-categorization service with:
///   - Text normalization (accents, case, whitespace)
///   - Multiple match types: exact, contains, starts_with, ends_with, regex
///   - Confidence scoring
///   - Rule priority
///   - Transfer & investment detection
///   - AI-like local engine with learned corrections
///   - Hybrid: rules → smart patterns → fallback
class CategorizationService {
  CategorizationService._();

  // ─────────────────── Normalization ───────────────────────────────
  static String normalize(String text) {
    const accents = {
      'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a',
      'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
      'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
      'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
      'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
      'ñ': 'n', 'ç': 'c',
    };
    var result = text.toLowerCase().trim();
    for (final entry in accents.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    // Collapse multiple spaces
    result = result.replaceAll(RegExp(r'\s+'), ' ');
    return result;
  }

  // ─────────────────── Transfer detection ─────────────────────────
  static const _transferKeywords = [
    'transferencia', 'transfer', 'traspaso', 'envio', 'envío',
    'bizum', 'bizum a', 'bizum de',
    'to account', 'from account', 'entre cuentas',
    'movimiento propio', 'propio', 'cuenta propia',
    'sepa', 'wire transfer', 'internal',
    'incoming transfer', 'outgoing transfer',
    'incoming wire', 'outgoing wire',
  ];

  static const _transferPrefixes = [
    'transfer to', 'transfer from', 'traspaso a', 'traspaso de',
    'envio a', 'envío a', 'recibo de', 'pago a',
  ];

  static bool isLikelyTransfer(String description, String? merchant) {
    final text = normalize('$description ${merchant ?? ''}');
    for (final kw in _transferKeywords) {
      if (text.contains(kw)) return true;
    }
    for (final prefix in _transferPrefixes) {
      if (text.startsWith(prefix)) return true;
    }
    return false;
  }

  // ─────────────────── Investment detection ───────────────────────
  static const _investmentKeywords = [
    'degiro', 'etoro', 'trade republic', 'traderepublic', 'interactive brokers',
    'ibkr', 'xtb', 'myinvestor', 'indexa capital',
    'compra fondos', 'venta fondos', 'aportacion', 'aportación',
    'broker', 'bolsa', 'etf', 'fondo de inversion', 'fondo',
    'dividendo', 'dividend', 'rendimiento', 'interes', 'interés',
    'rebalanceo', 'deposito', 'depósito remunerado',
    'inversion', 'inversión', 'crypto', 'bitcoin', 'btc',
    'coinbase', 'binance', 'kraken',
  ];

  static bool isLikelyInvestment(String description, String? merchant) {
    final text = normalize('$description ${merchant ?? ''}');
    for (final kw in _investmentKeywords) {
      if (text.contains(kw)) return true;
    }
    return false;
  }

  // ─────────────────── Core matching ──────────────────────────────

  /// Returns (categoryId, confidence) or null if no match.
  static CategorizationResult? findCategory(
    String description,
    String? merchant,
    List<CategoryRule> rules,
  ) {
    if (description.isEmpty && (merchant == null || merchant.isEmpty)) return null;

    final normalized = normalize('$description ${merchant ?? ''}');

    // Sort rules by priority (highest first)
    final sorted = List<CategoryRule>.from(rules)
      ..sort((a, b) => b.priority.compareTo(a.priority));

    CategorizationResult? best;

    for (final rule in sorted) {
      for (final keyword in rule.keywords) {
        final kw = normalize(keyword);
        if (kw.isEmpty) continue;

        double confidence = 0;

        switch (rule.matchType) {
          case MatchType.exact:
            if (normalized == kw) confidence = 1.0;
          case MatchType.contains:
            if (normalized.contains(kw)) {
              // Longer match → higher confidence
              confidence = 0.7 + (kw.length / normalized.length) * 0.2;
            }
          case MatchType.startsWith:
            if (normalized.startsWith(kw)) confidence = 0.85;
          case MatchType.endsWith:
            if (normalized.endsWith(kw)) confidence = 0.8;
          case MatchType.regex:
            try {
              final re = RegExp(kw, caseSensitive: false);
              if (re.hasMatch(normalized)) confidence = 0.9;
            } catch (_) {}
        }

        if (confidence > 0) {
          final result = CategorizationResult(
            categoryId: rule.categoryId,
            confidence: confidence.clamp(0.0, 1.0),
            matchedKeyword: keyword,
            ruleName: rule.name,
          );
          if (best == null || result.confidence > best.confidence) {
            best = result;
          }
          // Exact or high-priority match: stop early
          if (confidence >= 0.95) return best;
        }
      }
    }

    return best;
  }

  /// Categorize a batch of transactions.
  static List<Map<String, dynamic>> categorizeAll(
    List<Map<String, dynamic>> transactions,
    List<CategoryRule> rules,
  ) {
    return transactions.map((tx) {
      final description = tx['description']?.toString() ?? '';
      final merchant = tx['merchant']?.toString();
      final result = findCategory(description, merchant, rules);
      if (result != null) {
        tx['category_id'] = result.categoryId;
        tx['auto_categorized'] = true;
        tx['categorization_confidence'] = result.confidence;
        tx['categorization_source'] = 'rule:${result.ruleName}';
      }
      return tx;
    }).toList();
  }

  /// Suggest new rules based on uncategorized + categorized history.
  static List<RuleSuggestion> suggestRules(
    List<Map<String, dynamic>> uncategorized,
    List<Map<String, dynamic>> categorized,
  ) {
    final suggestions = <RuleSuggestion>[];
    final patterns = <String, Map<String, int>>{};

    for (final tx in categorized) {
      final desc = normalize('${tx['description'] ?? ''} ${tx['merchant'] ?? ''}');
      final categoryId = tx['category_id']?.toString();
      if (desc.isEmpty || categoryId == null) continue;

      // Extract meaningful tokens (4+ chars, not pure numbers)
      final words = desc.split(RegExp(r'\s+'))
          .where((w) => w.length >= 4 && !RegExp(r'^\d+$').hasMatch(w));
      for (final word in words) {
        patterns.putIfAbsent(word, () => {});
        patterns[word]!.update(categoryId, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    for (final tx in uncategorized) {
      final desc = normalize('${tx['description'] ?? ''} ${tx['merchant'] ?? ''}');
      for (final entry in patterns.entries) {
        if (desc.contains(entry.key)) {
          final topCategory = entry.value.entries
              .reduce((a, b) => a.value > b.value ? a : b);
          final total = entry.value.values.fold(0, (a, b) => a + b);
          if (topCategory.value >= 2) {
            suggestions.add(RuleSuggestion(
              keyword: entry.key,
              categoryId: topCategory.key,
              confidence: topCategory.value / total,
              matchCount: topCategory.value,
            ));
          }
        }
      }
    }

    final seen = <String>{};
    return suggestions
        .where((s) => seen.add('${s.keyword}_${s.categoryId}'))
        .toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
  }

  // ─────────────────── Learning engine ────────────────────────────

  /// Encode a user correction into learned examples JSON.
  static String encodeLearnedCorrections(
      List<LearnedCorrection> corrections) {
    return jsonEncode(corrections.map((c) => c.toMap()).toList());
  }

  static List<LearnedCorrection> decodeLearnedCorrections(String json) {
    try {
      final list = jsonDecode(json) as List;
      return list.map((m) => LearnedCorrection.fromMap(m as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Apply learned corrections to override rule-based suggestions.
  static CategorizationResult? applyLearning(
    String description,
    String? merchant,
    List<LearnedCorrection> corrections,
  ) {
    final normalized = normalize('$description ${merchant ?? ''}');
    for (final c in corrections) {
      final kw = normalize(c.keyword);
      if (kw.isNotEmpty && normalized.contains(kw)) {
        return CategorizationResult(
          categoryId: c.categoryId,
          confidence: 0.95,
          matchedKeyword: c.keyword,
          ruleName: 'learned',
          source: CategorizationSource.learned,
        );
      }
    }
    return null;
  }

  /// Full hybrid pipeline: learned → rules → smart patterns → null
  static CategorizationResult? classify(
    String description,
    String? merchant,
    List<CategoryRule> rules,
    List<LearnedCorrection> learnedCorrections,
  ) {
    // 1. Learned corrections (highest confidence)
    final learned = applyLearning(description, merchant, learnedCorrections);
    if (learned != null) return learned;

    // 2. Rules engine
    final ruleResult = findCategory(description, merchant, rules);
    if (ruleResult != null && ruleResult.confidence >= 0.6) return ruleResult;

    // 3. Return lower-confidence rule result as suggestion
    return ruleResult;
  }
}

// ─── Types ───────────────────────────────────────────────────────────────────

enum MatchType { exact, contains, startsWith, endsWith, regex }

enum CategorizationSource { rule, learned, pattern }

class CategoryRule {
  final String categoryId;
  final String name;
  final List<String> keywords;
  final int priority;
  final MatchType matchType;
  final bool isActive;

  const CategoryRule({
    required this.categoryId,
    required this.name,
    required this.keywords,
    this.priority = 0,
    this.matchType = MatchType.contains,
    this.isActive = true,
  });
}

class CategorizationResult {
  final String categoryId;
  final double confidence;
  final String matchedKeyword;
  final String ruleName;
  final CategorizationSource source;

  const CategorizationResult({
    required this.categoryId,
    required this.confidence,
    required this.matchedKeyword,
    required this.ruleName,
    this.source = CategorizationSource.rule,
  });

  bool get isHighConfidence => confidence >= 0.80;
  bool get isLowConfidence => confidence < 0.50;

  String get confidenceLabel {
    if (confidence >= 0.90) return 'Alta';
    if (confidence >= 0.60) return 'Media';
    return 'Baja';
  }
}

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

class LearnedCorrection {
  final String keyword;
  final String categoryId;
  final DateTime learnedAt;

  const LearnedCorrection({
    required this.keyword,
    required this.categoryId,
    required this.learnedAt,
  });

  Map<String, dynamic> toMap() => {
        'keyword': keyword,
        'category_id': categoryId,
        'learned_at': learnedAt.toIso8601String(),
      };

  factory LearnedCorrection.fromMap(Map<String, dynamic> m) => LearnedCorrection(
        keyword: m['keyword'] as String,
        categoryId: m['category_id'] as String,
        learnedAt: DateTime.parse(m['learned_at'] as String),
      );
}
