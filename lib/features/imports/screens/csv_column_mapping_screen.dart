import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../data/services/csv_parser_service.dart';
import '../../../data/services/trade_republic_parser.dart';
import 'import_review_screen.dart';

class CsvColumnMappingScreen extends ConsumerStatefulWidget {
  final CsvParseResult csvResult;
  final String fileName;
  final String? preselectedAccountId;

  const CsvColumnMappingScreen({
    super.key,
    required this.csvResult,
    required this.fileName,
    this.preselectedAccountId,
  });

  @override
  ConsumerState<CsvColumnMappingScreen> createState() => _CsvColumnMappingScreenState();
}

class _CsvColumnMappingScreenState extends ConsumerState<CsvColumnMappingScreen> {
  int? _dateCol;
  int? _amountCol;
  int? _descCol;
  int? _notesCol;

  @override
  void initState() {
    super.initState();
    _autoDetect();
  }

  /// Try to auto-detect columns by common header name patterns.
  void _autoDetect() {
    final headers = widget.csvResult.headers.map((h) => h.toLowerCase()).toList();
    for (int i = 0; i < headers.length; i++) {
      final h = headers[i];
      if (_dateCol == null && (h.contains('fecha') || h.contains('date') || h.contains('datum'))) {
        _dateCol = i;
      } else if (_amountCol == null && (h.contains('importe') || h.contains('amount') || h.contains('betrag') || h.contains('valor') || h.contains('monto'))) {
        _amountCol = i;
      } else if (_descCol == null && (h.contains('concepto') || h.contains('descripci') || h.contains('description') || h.contains('nota') || h.contains('bewegung') || h.contains('referencia'))) {
        _descCol = i;
      } else if (_notesCol == null && (h.contains('note') || h.contains('comment') || h.contains('observ'))) {
        _notesCol = i;
      }
    }
  }

  bool get _canImport => _dateCol != null && _amountCol != null && _descCol != null;

  @override
  Widget build(BuildContext context) {
    final headers = widget.csvResult.headers;
    final preview = widget.csvResult.rows.take(3).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mapeo de columnas CSV')),
      body: Column(
        children: [
          // Stats bar
          Container(
            padding: const EdgeInsets.all(AppSizes.lg),
            color: AppColors.surfaceElevated,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('Archivo', widget.fileName.length > 20 ? '${widget.fileName.substring(0, 18)}…' : widget.fileName, AppColors.neonCyan),
                _stat('Columnas', '${headers.length}', AppColors.neonBlue),
                _stat('Filas', '${widget.csvResult.rowCount}', AppColors.neonGreen),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              children: [
                // Column selectors
                Text('Asigna cada campo al nombre de columna del CSV:', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSizes.lg),
                _columnSelector('Fecha *', Icons.calendar_today_rounded, AppColors.neonCyan, _dateCol, headers, (v) => setState(() => _dateCol = v)),
                const SizedBox(height: AppSizes.md),
                _columnSelector('Importe *', Icons.euro_rounded, AppColors.neonGreen, _amountCol, headers, (v) => setState(() => _amountCol = v)),
                const SizedBox(height: AppSizes.md),
                _columnSelector('Descripción *', Icons.description_rounded, AppColors.neonPurple, _descCol, headers, (v) => setState(() => _descCol = v)),
                const SizedBox(height: AppSizes.md),
                _columnSelector('Notas (opcional)', Icons.notes_rounded, AppColors.neonOrange, _notesCol, headers, (v) => setState(() => _notesCol = v), required: false),

                // Preview table
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: AppSizes.xxl),
                  Text('Previsualización (primeras ${preview.length} filas)', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: AppSizes.md),
                  NeonCard(
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowHeight: 32,
                        dataRowMinHeight: 28,
                        dataRowMaxHeight: 48,
                        columnSpacing: 16,
                        columns: headers.map((h) => DataColumn(
                          label: Text(h, style: const TextStyle(color: AppColors.neonCyan, fontSize: 12, fontWeight: FontWeight.w600)),
                        )).toList(),
                        rows: preview.map((row) => DataRow(
                          cells: List.generate(headers.length, (i) => DataCell(
                            Text(
                              i < row.length ? row[i] : '',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          )),
                        )).toList(),
                      ),
                    ),
                  ),
                ],

                if (!_canImport) ...[
                  const SizedBox(height: AppSizes.md),
                  Container(
                    padding: const EdgeInsets.all(AppSizes.md),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      border: Border.all(color: AppColors.warning.withOpacity(0.2)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 18),
                      const SizedBox(width: AppSizes.sm),
                      const Expanded(child: Text('Selecciona al menos Fecha, Importe y Descripción para continuar.', style: TextStyle(color: AppColors.warning, fontSize: 12))),
                    ]),
                  ),
                ],

                const SizedBox(height: AppSizes.xxxl),
                NeonButton(
                  label: 'Previsualizar importación',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: _canImport ? _proceed : null,
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
    ]);
  }

  Widget _columnSelector(String label, IconData icon, Color color, int? selected, List<String> headers, ValueChanged<int?> onChanged, {bool required = true}) {
    final dropdownItems = [
      if (!required) const DropdownMenuItem<int>(value: null, child: Text('— Sin asignar —')),
      ...headers.asMap().entries.map((e) => DropdownMenuItem<int>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))),
    ];

    return NeonCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: AppSizes.md),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: selected != null ? AppColors.textPrimary : AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            DropdownButtonFormField<int>(
              value: selected,
              isExpanded: true,
              dropdownColor: AppColors.surfaceElevated,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              decoration: const InputDecoration(isDense: true, border: InputBorder.none, contentPadding: EdgeInsets.zero),
              hint: Text(required ? 'Selecciona columna…' : 'Sin asignar', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              items: dropdownItems,
              onChanged: onChanged,
            ),
          ]),
        ),
        if (selected != null)
          Icon(Icons.check_circle_rounded, color: color, size: 18),
      ]),
    );
  }

  void _proceed() {
    final mapping = ColumnMapping(
      dateColumn: _dateCol,
      amountColumn: _amountCol,
      descriptionColumn: _descCol,
      notesColumn: _notesCol,
    );

    final mapped = CsvParserService.mapToTransactions(widget.csvResult, mapping);
    if (mapped.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron interpretar filas del CSV. Revisa el mapeo de columnas.')),
      );
      return;
    }

    // Convert to TradeRepublicTransaction (reuses the existing review screen)
    final transactions = mapped.map((tx) {
      final amount = (tx['amount'] as double);
      final signed = tx['type'] == 'expense' ? -amount : amount;
      return TradeRepublicTransaction(
        date: tx['date'] as String,
        type: tx['type'] as String,
        originalType: tx['type'] as String,
        amount: signed,
        description: tx['description'] as String,
        isin: null,
      );
    }).toList();

    Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => ImportReviewScreen(
        parsedTransactions: transactions,
        sourceFile: widget.fileName,
        preselectedAccountId: widget.preselectedAccountId,
      ),
    ));
  }
}
