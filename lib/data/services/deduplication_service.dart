/// Service to detect duplicate transactions during import
class DeduplicationService {
  DeduplicationService._();

  /// Check if a transaction is likely a duplicate of an existing one
  /// Returns a similarity score from 0.0 to 1.0
  static double calculateSimilarity(
    Map<String, dynamic> newTx,
    Map<String, dynamic> existingTx,
  ) {
    double score = 0.0;
    int checks = 0;

    // Date comparison (allow ±1 day tolerance)
    if (newTx['date'] != null && existingTx['date'] != null) {
      checks++;
      try {
        final newDate = DateTime.parse(newTx['date'].toString());
        final existDate = DateTime.parse(existingTx['date'].toString());
        final daysDiff = newDate.difference(existDate).inDays.abs();
        if (daysDiff == 0) {
          score += 1.0;
        } else if (daysDiff == 1) {
          score += 0.8;
        } else if (daysDiff <= 3) {
          score += 0.3;
        }
      } catch (_) {}
    }

    // Amount comparison (exact match)
    if (newTx['amount'] != null && existingTx['amount'] != null) {
      checks++;
      final newAmount = (newTx['amount'] as num).toDouble();
      final existAmount = (existingTx['amount'] as num).toDouble();
      if ((newAmount - existAmount).abs() < 0.01) {
        score += 1.0;
      } else if ((newAmount - existAmount).abs() < 1.0) {
        score += 0.5;
      }
    }

    // Description comparison (normalized)
    if (newTx['description'] != null && existingTx['description'] != null) {
      checks++;
      final newDesc = _normalize(newTx['description'].toString());
      final existDesc = _normalize(existingTx['description'].toString());
      if (newDesc == existDesc) {
        score += 1.0;
      } else if (newDesc.contains(existDesc) || existDesc.contains(newDesc)) {
        score += 0.7;
      } else {
        // Jaccard similarity on words
        final newWords = newDesc.split(' ').toSet();
        final existWords = existDesc.split(' ').toSet();
        final intersection = newWords.intersection(existWords);
        final union = newWords.union(existWords);
        if (union.isNotEmpty) {
          score += intersection.length / union.length;
        }
      }
    }

    // Account comparison
    if (newTx['account_id'] != null && existingTx['account_id'] != null) {
      checks++;
      if (newTx['account_id'] == existingTx['account_id']) {
        score += 1.0;
      }
    }

    return checks > 0 ? score / checks : 0;
  }

  /// Find potential duplicates in a list
  static List<DuplicateMatch> findDuplicates(
    List<Map<String, dynamic>> newTransactions,
    List<Map<String, dynamic>> existingTransactions, {
    double threshold = 0.85,
  }) {
    final matches = <DuplicateMatch>[];

    for (int i = 0; i < newTransactions.length; i++) {
      for (int j = 0; j < existingTransactions.length; j++) {
        final similarity = calculateSimilarity(
          newTransactions[i],
          existingTransactions[j],
        );
        if (similarity >= threshold) {
          matches.add(DuplicateMatch(
            newIndex: i,
            existingIndex: j,
            similarity: similarity,
          ));
        }
      }
    }

    return matches;
  }

  /// Normalize string for comparison
  static String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .trim();
  }
}

/// Represents a potential duplicate match
class DuplicateMatch {
  final int newIndex;
  final int existingIndex;
  final double similarity;

  const DuplicateMatch({
    required this.newIndex,
    required this.existingIndex,
    required this.similarity,
  });

  String get similarityLabel => '${(similarity * 100).toInt()}%';
  bool get isExactMatch => similarity >= 0.95;
}
