import 'package:csv/csv.dart';

/// Service to parse CSV files into transaction maps
class CsvParserService {
  /// Parse CSV content with auto-detected separator
  static CsvParseResult parse(String csvContent, {String? separator}) {
    // Auto-detect separator
    final detectedSeparator = separator ?? _detectSeparator(csvContent);

    final converter = CsvToListConverter(
      fieldDelimiter: detectedSeparator,
      shouldParseNumbers: false,
      eol: '\n',
    );

    final rows = converter.convert(csvContent);
    if (rows.isEmpty) {
      return CsvParseResult(headers: [], rows: [], separator: detectedSeparator);
    }

    // First row = headers
    final headers = rows.first.map((e) => e.toString().trim()).toList();
    final dataRows = rows.skip(1).map((row) {
      return row.map((e) => e.toString().trim()).toList();
    }).toList();

    return CsvParseResult(
      headers: headers,
      rows: dataRows,
      separator: detectedSeparator,
    );
  }

  /// Auto-detect CSV separator from content
  static String _detectSeparator(String content) {
    final firstLine = content.split('\n').first;
    final semicolons = ';'.allMatches(firstLine).length;
    final commas = ','.allMatches(firstLine).length;
    final tabs = '\t'.allMatches(firstLine).length;

    if (tabs > commas && tabs > semicolons) return '\t';
    if (semicolons > commas) return ';';
    return ',';
  }

  /// Map CSV rows to transaction data using column mapping
  static List<Map<String, dynamic>> mapToTransactions(
    CsvParseResult result,
    ColumnMapping mapping,
  ) {
    final transactions = <Map<String, dynamic>>[];

    for (final row in result.rows) {
      if (row.length < result.headers.length) continue;

      try {
        final dateStr = mapping.dateColumn != null && mapping.dateColumn! < row.length
            ? row[mapping.dateColumn!]
            : '';
        final description = mapping.descriptionColumn != null && mapping.descriptionColumn! < row.length
            ? row[mapping.descriptionColumn!]
            : '';
        final amountStr = mapping.amountColumn != null && mapping.amountColumn! < row.length
            ? row[mapping.amountColumn!]
            : '0';

        // Parse amount (handle European format: 1.234,56)
        final amount = _parseAmount(amountStr);
        if (amount == 0 && amountStr.isEmpty) continue;

        final tx = <String, dynamic>{
          'date': _parseDate(dateStr),
          'description': description,
          'amount': amount.abs(),
          'type': amount >= 0 ? 'income' : 'expense',
        };

        // Optional columns
        if (mapping.categoryColumn != null && mapping.categoryColumn! < row.length) {
          tx['category_hint'] = row[mapping.categoryColumn!];
        }
        if (mapping.notesColumn != null && mapping.notesColumn! < row.length) {
          tx['notes'] = row[mapping.notesColumn!];
        }
        if (mapping.accountColumn != null && mapping.accountColumn! < row.length) {
          tx['account_hint'] = row[mapping.accountColumn!];
        }

        transactions.add(tx);
      } catch (_) {
        // Skip malformed rows
        continue;
      }
    }

    return transactions;
  }

  /// Parse amount string handling European and US formats
  static double _parseAmount(String amountStr) {
    if (amountStr.isEmpty) return 0;

    var cleaned = amountStr
        .replaceAll(RegExp(r'[€$£\s]'), '')
        .replaceAll('\u00A0', '') // non-breaking space
        .trim();

    // European format: 1.234,56 → 1234.56
    if (cleaned.contains(',') && cleaned.contains('.')) {
      if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
        // European: dots are thousands, comma is decimal
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        // US: commas are thousands, dot is decimal
        cleaned = cleaned.replaceAll(',', '');
      }
    } else if (cleaned.contains(',')) {
      // Could be European decimal
      final parts = cleaned.split(',');
      if (parts.length == 2 && parts[1].length <= 2) {
        cleaned = cleaned.replaceAll(',', '.');
      } else {
        cleaned = cleaned.replaceAll(',', '');
      }
    }

    return double.tryParse(cleaned) ?? 0;
  }

  /// Parse date from various formats
  static String _parseDate(String dateStr) {
    if (dateStr.isEmpty) return DateTime.now().toIso8601String();

    // Try common formats
    final formats = [
      RegExp(r'^(\d{2})/(\d{2})/(\d{4})$'),  // dd/MM/yyyy
      RegExp(r'^(\d{2})-(\d{2})-(\d{4})$'),  // dd-MM-yyyy
      RegExp(r'^(\d{4})-(\d{2})-(\d{2})$'),  // yyyy-MM-dd (ISO)
      RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$'), // dd.MM.yyyy
    ];

    // dd/MM/yyyy or dd-MM-yyyy or dd.MM.yyyy
    for (int i = 0; i < 3; i++) {
      final match = formats[i].firstMatch(dateStr);
      if (match != null) {
        if (i < 3 && i != 2) {
          return DateTime(
            int.parse(match.group(3)!),
            int.parse(match.group(2)!),
            int.parse(match.group(1)!),
          ).toIso8601String();
        }
      }
    }

    // yyyy-MM-dd
    final isoMatch = formats[2].firstMatch(dateStr);
    if (isoMatch != null) {
      return DateTime(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
      ).toIso8601String();
    }

    // Fallback
    return DateTime.tryParse(dateStr)?.toIso8601String() ?? DateTime.now().toIso8601String();
  }
}

/// Result of CSV parsing
class CsvParseResult {
  final List<String> headers;
  final List<List<String>> rows;
  final String separator;

  const CsvParseResult({
    required this.headers,
    required this.rows,
    required this.separator,
  });

  int get rowCount => rows.length;
  int get columnCount => headers.length;
}

/// Column mapping for CSV import
class ColumnMapping {
  final int? dateColumn;
  final int? descriptionColumn;
  final int? amountColumn;
  final int? categoryColumn;
  final int? notesColumn;
  final int? accountColumn;
  final int? typeColumn;

  const ColumnMapping({
    this.dateColumn,
    this.descriptionColumn,
    this.amountColumn,
    this.categoryColumn,
    this.notesColumn,
    this.accountColumn,
    this.typeColumn,
  });

  /// Predefined mapping for Trade Republic CSV exports
  static const tradeRepublic = ColumnMapping(
    dateColumn: 0,       // Date
    descriptionColumn: 2, // Note / Description
    amountColumn: 3,      // Amount
    typeColumn: 1,        // Type (buy, sell, dividend, etc.)
  );
}
