/// Service to parse Trade Republic PDF/CSV extracts
///
/// Trade Republic document formats:
///
/// CSV Export (Transactions):
/// Date;Type;Amount;Note;ISIN;Shares;Price
/// 2026-03-15;Buy;-250.00;Vanguard FTSE All-World;IE00BK5BQT80;1.8;138.89
/// 2026-03-01;Dividend;12.34;MSCI World Dividend;IE00BK5BQT80;;
/// 2026-02-28;Deposit;500.00;Bank Transfer;;;
///
/// PDF Extracto de Cuenta:
/// Parses structured text from Trade Republic account statements
/// Common patterns:
/// - "Fecha de valor: DD.MM.YYYY"
/// - "Liquidación compra" / "Liquidación venta" / "Dividendo"
/// - Importes con formato europeo: 1.234,56 €
/// - ISIN: XX0000000000
class TradeRepublicParser {
  TradeRepublicParser._();

  /// Parse Trade Republic CSV content
  static List<TradeRepublicTransaction> parseCSV(String csvContent) {
    final lines = csvContent.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.length < 2) return [];

    final transactions = <TradeRepublicTransaction>[];

    // Skip header
    for (int i = 1; i < lines.length; i++) {
      try {
        final parts = lines[i].split(';');
        if (parts.length < 4) continue;

        final date = parts[0].trim();
        final type = parts[1].trim();
        final amount = _parseAmount(parts[2].trim());
        final note = parts.length > 3 ? parts[3].trim() : '';
        final isin = parts.length > 4 ? parts[4].trim() : '';
        final shares = parts.length > 5 ? double.tryParse(parts[5].trim()) : null;
        final price = parts.length > 6 ? double.tryParse(parts[6].trim()) : null;

        transactions.add(TradeRepublicTransaction(
          date: date,
          type: _mapType(type),
          originalType: type,
          amount: amount,
          description: note,
          isin: isin.isNotEmpty ? isin : null,
          shares: shares,
          pricePerShare: price,
        ));
      } catch (_) {
        continue;
      }
    }

    return transactions;
  }

  /// Parse Trade Republic PDF text (extracted text from PDF)
  /// This method works with the raw text extracted from a TR account statement
  static List<TradeRepublicTransaction> parsePDFText(String pdfText) {
    final transactions = <TradeRepublicTransaction>[];
    
    // Split text into lines and clean them
    final lines = pdfText.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    
    String? currentDate;
    
    // State machine for Spanish format "DD MMM" \n "YYYY"
    final spDatePattern = RegExp(r'^(\d{1,2})\s+(ene|feb|mar|abr|may|jun|jul|ago|sep|oct|nov|dic)\.?$', caseSensitive: false);
    final yearPattern = RegExp(r'^20\d{2}$');
    final amountPattern = RegExp(r':?\s*(-?\d{1,3}(?:\.\d{3})*,\d{2})\s*€');
    
    int i = 0;
    while (i < lines.length) {
      final line = lines[i];

      // 1. Check for Standard Date DD.MM.YYYY
      final stdDateMatch = RegExp(r'(\d{2}\.\d{2}\.\d{4})').firstMatch(line);
      if (stdDateMatch != null) {
        currentDate = _convertDateFormat(stdDateMatch.group(1)!);
        i++;
        continue;
      }

      // 2. Check for Spanish Date (e.g. "29 ene" followed by "2026")
      final spDateMatch = spDatePattern.firstMatch(line);
      if (spDateMatch != null && i + 1 < lines.length && yearPattern.hasMatch(lines[i + 1])) {
        final day = spDateMatch.group(1)!.padLeft(2, '0');
        final monthStr = spDateMatch.group(2)!.toLowerCase();
        final year = lines[i + 1];
        
        final monthMap = {'ene':'01','feb':'02','mar':'03','abr':'04','may':'05','jun':'06','jul':'07','ago':'08','sep':'09','oct':'10','nov':'11','dic':'12'};
        final month = monthMap[monthStr]!;
        
        currentDate = '$year-$month-$day'; // Standardized to YYYY-MM-DD
        i += 2;
        
        // Next lines represent the transaction block
        List<String> blockLines = [];
        // Read until we find 2 amounts (Amount + Balance) or hit a new date
        while (i < lines.length) {
          final nextLine = lines[i];
          if (spDatePattern.hasMatch(nextLine) || RegExp(r'(\d{2}\.\d{2}\.\d{4})').hasMatch(nextLine)) {
            break; // Stop if another date starts
          }
          blockLines.add(nextLine);
          i++;
          
          // If we have enough lines and the last one is an amount, we might be at the end of the transaction
          // Typically TR statements have description lines then Amount then Balance
          if (blockLines.length >= 3 && amountPattern.hasMatch(nextLine)) {
             // Let's check if the previous line is also an amount or wait, 
             // in TR usually there's Amount and then Balance. So we stop when we matched 2 amounts.
             final amountMatches = blockLines.where((l) => amountPattern.hasMatch(l)).toList();
             if (amountMatches.length == 2) {
               break; 
             }
          }
        }
        
        if (blockLines.isNotEmpty) {
          // Parse the block
          // Description is usually the first lines. The last 2 lines are amounts.
          final amountLines = blockLines.where((l) => amountPattern.hasMatch(l)).toList();
          if (amountLines.isNotEmpty) {
            final amtStr = amountPattern.firstMatch(amountLines.first)!.group(1)!;
            var amount = _parseEuropeanAmount(amtStr);
            
            // Reconstruct description
            final descLines = blockLines.where((l) => !amountPattern.hasMatch(l)).toList();
            final fullDesc = descLines.join(' ');
            
            // Determine type and sign
            // "Transacción con tarjeta" is expense
            // "Liquidación compra" is buy, "Venta" is sell
            String type = 'other';
            if (fullDesc.toLowerCase().contains('compra') || fullDesc.toLowerCase().contains('buy') || fullDesc.toLowerCase().contains('plan de ahorro')) {
              type = 'investment_buy';
              amount = -amount.abs(); // Buys are negative
            } else if (fullDesc.toLowerCase().contains('venta') || fullDesc.toLowerCase().contains('sell')) {
              type = 'investment_sell';
              amount = amount.abs();
            } else if (fullDesc.toLowerCase().contains('tarjeta') || fullDesc.toLowerCase().contains('card')) {
              type = 'expense';
              amount = -amount.abs();
            } else if (fullDesc.toLowerCase().contains('ingreso') || fullDesc.toLowerCase().contains('deposit') || fullDesc.toLowerCase().contains('transferencia recibida')) {
              type = 'deposit';
              amount = amount.abs();
            } else if (fullDesc.toLowerCase().contains('dividendo')) {
              type = 'dividend';
              amount = amount.abs();
            } else {
              type = amount >= 0 ? 'deposit' : 'expense';
            }
            
            transactions.add(TradeRepublicTransaction(
              date: currentDate,
              type: type,
              originalType: descLines.isNotEmpty ? descLines.first : 'unknown',
              description: descLines.skip(1).join(' ').trim().isEmpty ? fullDesc : descLines.skip(1).join(' '),
              amount: amount,
            ));
          }
        }
        continue;
      }
      
      // If it's not a Date, just skip until we find one
      i++;
    }

    return transactions;
  }

  static double _parseAmount(String amountStr) {
    var cleaned = amountStr
        .replaceAll('€', '')
        .replaceAll('\$', '')
        .replaceAll(' ', '')
        .trim();

    // Handle European format
    if (cleaned.contains(',') && cleaned.contains('.')) {
      if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        cleaned = cleaned.replaceAll(',', '');
      }
    } else if (cleaned.contains(',')) {
      cleaned = cleaned.replaceAll(',', '.');
    }

    return double.tryParse(cleaned) ?? 0;
  }

  static double _parseEuropeanAmount(String amountStr) {
    final cleaned = amountStr
        .replaceAll('.', '')  // Remove thousands separator
        .replaceAll(',', '.') // Convert decimal separator
        .trim();
    return double.tryParse(cleaned) ?? 0;
  }

  static String _convertDateFormat(String date) {
    // DD.MM.YYYY → YYYY-MM-DD
    final parts = date.split('.');
    if (parts.length == 3) {
      return '${parts[2]}-${parts[1]}-${parts[0]}';
    }
    return date;
  }

  static String _mapType(String trType) {
    switch (trType.toLowerCase()) {
      case 'buy':
      case 'kauf':
      case 'compra':
      case 'savings plan':
      case 'sparplan':
        return 'investment_buy';
      case 'sell':
      case 'verkauf':
      case 'venta':
        return 'investment_sell';
      case 'dividend':
      case 'dividendo':
      case 'ausschüttung':
        return 'dividend';
      case 'interest':
      case 'interés':
      case 'zinsen':
        return 'interest';
      case 'deposit':
      case 'ingreso':
      case 'einzahlung':
        return 'deposit';
      case 'withdrawal':
      case 'retirada':
      case 'auszahlung':
        return 'withdrawal';
      default:
        return 'other';
    }
  }
}

/// Parsed Trade Republic transaction
class TradeRepublicTransaction {
  final String date;
  final String type;
  final String originalType;
  final double amount;
  final String description;
  final String? isin;
  final double? shares;
  final double? pricePerShare;

  const TradeRepublicTransaction({
    required this.date,
    required this.type,
    required this.originalType,
    required this.amount,
    required this.description,
    this.isin,
    this.shares,
    this.pricePerShare,
  });

  bool get isInvestmentOperation =>
      type == 'investment_buy' ||
      type == 'investment_sell' ||
      type == 'dividend';

  String get typeLabel {
    switch (type) {
      case 'investment_buy': return 'Compra';
      case 'investment_sell': return 'Venta';
      case 'dividend': return 'Dividendo';
      case 'interest': return 'Interés';
      case 'deposit': return 'Ingreso';
      case 'withdrawal': return 'Retirada';
      case 'fee': return 'Comisión';
      default: return originalType;
    }
  }
}
