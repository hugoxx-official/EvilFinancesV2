import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/models/account.dart';
import '../../../data/services/csv_parser_service.dart';
import '../../../data/services/trade_republic_parser.dart';
import 'csv_column_mapping_screen.dart';
import 'import_review_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_providers.dart';

class ImportSelectScreen extends ConsumerStatefulWidget {
  const ImportSelectScreen({super.key});

  @override
  ConsumerState<ImportSelectScreen> createState() => _ImportSelectScreenState();
}

class _ImportSelectScreenState extends ConsumerState<ImportSelectScreen> {
  bool _isLoading = false;
  String? _selectedAccountId;
  String _selectedAccountName = 'Selecciona una cuenta';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Importar Datos'),
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator(color: AppColors.neonCyan))
        : ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          // Account selector — mandatory before importing
          ref.watch(accountsProvider).when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (accounts) {
              // Auto-select first account if none selected
              if (_selectedAccountId == null && accounts.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() {
                    _selectedAccountId = accounts.first.id;
                    _selectedAccountName = accounts.first.name;
                  });
                });
              }
              return _buildAccountSelector(accounts);
            },
          ),
          const SizedBox(height: AppSizes.lg),

          // Import options
          _buildImportOption(context, icon: Icons.table_chart_rounded, title: 'Importar CSV', subtitle: 'Importa movimientos desde un archivo CSV.\nCompatible con bancos y hojas de cálculo.', color: AppColors.neonGreen, onTap: () async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.custom,
              allowedExtensions: ['csv'],
              withData: true,
            );
            if (result != null && result.files.isNotEmpty && context.mounted) {
              final file = result.files.first;
              final bytes = file.bytes;
              if (bytes != null) {
                final csvString = String.fromCharCodes(bytes);
                final parsed = CsvParserService.parse(csvString);
                if (parsed.headers.isEmpty) {
                  _showError('No se pudo leer el archivo CSV. Verifica que el formato sea correcto.');
                  return;
                }
                if (context.mounted) {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (ctx) => CsvColumnMappingScreen(
                      csvResult: parsed,
                      fileName: file.name,
                      preselectedAccountId: _selectedAccountId,
                    ),
                  ));
                }
              }
            }
          }),
          const SizedBox(height: AppSizes.md),
          _buildImportOption(context, icon: Icons.picture_as_pdf_rounded, title: 'Importar PDF', subtitle: 'Extrae movimientos de extractos bancarios\nen formato PDF.', color: AppColors.neonPink, onTap: () async {
            final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
            if (result != null && context.mounted) {
              _showGenericParserError(context, 'Firma OCR no reconocida. Usa "Trade Republic".');
            }
          }),
          const SizedBox(height: AppSizes.md),
          _buildImportOption(context, icon: Icons.trending_up_rounded, title: 'Trade Republic', subtitle: 'Importa extractos y operaciones de\nTrade Republic (CSV o PDF).', color: AppColors.neonPurple, onTap: _pickTradeRepublicFile, badge: 'Recomendado'),
          const NeonSectionHeader(title: 'Historial de Importaciones', accentColor: AppColors.neonBlue),
          ref.watch(importHistoryProvider).when(
            data: (historyItems) {
              if (historyItems.isEmpty) {
                return const NeonEmptyState(
                  icon: Icons.download_rounded, 
                  title: 'Sin importaciones', 
                  subtitle: 'Tus importaciones anteriores aparecerán aquí'
                );
              }
              return Column(
                children: historyItems.map((h) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildHistoryTile(context, h),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
            error: (e, s) => Center(child: Text('Error al cargar historial', style: TextStyle(color: AppColors.neonPink))),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Future<void> _pickTradeRepublicFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'csv'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() => _isLoading = true);
        final file = result.files.first;
        final bytes = file.bytes;

        if (bytes != null) {
          List<TradeRepublicTransaction> parsed = [];
          
          if (file.extension == 'pdf') {
            final PdfDocument document = PdfDocument(inputBytes: bytes);
            final String text = PdfTextExtractor(document).extractText();
            document.dispose();
            parsed = TradeRepublicParser.parsePDFText(text);
          } else if (file.extension == 'csv') {
            final String csvString = String.fromCharCodes(bytes);
            parsed = TradeRepublicParser.parseCSV(csvString);
          }

          if (mounted) {
            setState(() => _isLoading = false);
            if (parsed.isNotEmpty) {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => ImportReviewScreen(
                  parsedTransactions: parsed,
                  sourceFile: file.name,
                  preselectedAccountId: _selectedAccountId,
                ),
              ));
            } else {
               _showError('No se detectaron transacciones válidas en el archivo.');
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Error al leer archivo: $e');
      }
    }
  }

  Widget _buildAccountSelector(List<Account> accounts) {
    if (accounts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: AppColors.neonOrange.withOpacity(0.08),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.neonOrange.withOpacity(0.3)),
        ),
        child: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.neonOrange, size: 18),
          SizedBox(width: 10),
          Expanded(child: Text('Crea una cuenta antes de importar movimientos.', style: TextStyle(color: AppColors.neonOrange, fontSize: 13))),
        ]),
      );
    }

    final selected = accounts.firstWhere(
      (a) => a.id == _selectedAccountId,
      orElse: () => accounts.first,
    );
    final color = ColorMapper.getColor(selected.color, fallback: AppColors.neonCyan);

    return GestureDetector(
      onTap: () => _showAccountPicker(accounts),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(IconMapper.getIcon(selected.icon), color: color, size: 20),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Cuenta de destino', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            Text(selected.name, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            Text('${selected.typeLabel} • Saldo: ${selected.currentBalance.toStringAsFixed(2)} €',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ])),
          const Icon(Icons.unfold_more_rounded, color: AppColors.textMuted, size: 20),
        ]),
      ),
    );
  }

  void _showAccountPicker(List<Account> accounts) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: AppSizes.lg),
        Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: AppSizes.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
          child: Text('Cuenta de destino', style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: AppSizes.md),
        ...accounts.map((account) {
          final isSelected = account.id == _selectedAccountId;
          final color = ColorMapper.getColor(account.color, fallback: AppColors.neonCyan);
          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(IconMapper.getIcon(account.icon), color: color, size: 20),
            ),
            title: Text(account.name),
            subtitle: Text('${account.typeLabel} • ${account.currentBalance.toStringAsFixed(2)} €'),
            trailing: isSelected ? Icon(Icons.check_circle_rounded, color: color) : null,
            onTap: () {
              setState(() {
                _selectedAccountId = account.id;
                _selectedAccountName = account.name;
              });
              Navigator.pop(ctx);
            },
          );
        }),
        const SizedBox(height: AppSizes.xl),
      ]),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(color: Colors.white)),
      backgroundColor: AppColors.neonPink.withOpacity(0.8),
    ));  
  }

  Widget _buildImportOption(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap, String? badge}) {
    return NeonCard(
      glowColor: color,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.xl),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(width: AppSizes.lg),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                child: Text(badge, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
              ),
            ],
          ]),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ])),
        Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
      ]),
    );
  }

  Widget _buildHistoryTile(BuildContext context, Map<String, dynamic> item) {
    final filename = item['importId'] as String;
    final count = item['count'] as int;
    final String dateString = item['date'] as String? ?? DateTime.now().toIso8601String();
    final String? accountId = item['accountId'] as String?;

    final parsedDate = DateTime.parse(dateString);
    final formattedDate = '${parsedDate.day.toString().padLeft(2, "0")}/${parsedDate.month.toString().padLeft(2, "0")}/${parsedDate.year}';

    final bool isPdf = filename.toLowerCase().endsWith('.pdf');
    final Color hColor = isPdf ? AppColors.neonPurple : AppColors.neonGreen;
    final IconData hIcon = isPdf ? Icons.picture_as_pdf_rounded : Icons.table_chart_rounded;

    // Look up account name
    String accountName = 'Cuenta desconocida';
    ref.watch(accountsProvider).whenData((accounts) {
      if (accountId != null) {
        final match = accounts.where((a) => a.id == accountId).toList();
        if (match.isNotEmpty) accountName = match.first.name;
      }
    });

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.md),
      onTap: () {
        showDialog(context: context, builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          title: Row(children: [Icon(hIcon, color: hColor), const SizedBox(width: 12), const Text('Detalle de Importación')]),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Archivo: $filename', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSizes.sm),
            Text('Fecha: $formattedDate', style: const TextStyle(color: AppColors.textSecondary)),
            Text('Movimientos: $count', style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.account_balance_rounded, size: 14, color: AppColors.neonCyan),
              const SizedBox(width: 6),
              Text('Cuenta: $accountName', style: const TextStyle(color: AppColors.neonCyan, fontSize: 13)),
            ]),
            const SizedBox(height: AppSizes.md),
            const Text('Los movimientos ya están integrados en tus estadísticas y el saldo de la cuenta.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar'))
          ],
        ));
      },
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: hColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(hIcon, color: hColor, size: 18),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(filename, style: Theme.of(context).textTheme.titleSmall, overflow: TextOverflow.ellipsis),
          Text('$formattedDate • $count movimientos', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
          if (accountName != 'Cuenta desconocida')
            Text('→ $accountName', style: const TextStyle(color: AppColors.neonCyan, fontSize: 11)),
        ])),
        IconButton(
          onPressed: () => _deleteImport(filename),
          icon: Icon(Icons.delete_outline_rounded, color: AppColors.neonPink.withOpacity(0.8), size: 18),
        ),
      ]),
    );
  }

  Future<void> _deleteImport(String importId) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text('Eliminar Importación', style: TextStyle(color: AppColors.textPrimary)),
        content: Text('¿Estás seguro de que quieres eliminar todos los movimientos asociados a $importId?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPink.withOpacity(0.2)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Eliminar', style: TextStyle(color: AppColors.neonPink)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (mounted) setState(() => _isLoading = true);
      
      final repo = ref.read(transactionRepositoryProvider);
      await repo.deleteTransactionsByImportId(importId);
      
      // Update global states logically connected in riverpod
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(importHistoryProvider);
      
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showGenericParserError(BuildContext context, String reason) {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      title: const Row(children: [Icon(Icons.error_outline_rounded, color: AppColors.neonRed), SizedBox(width: 12), Expanded(child: Text('Formato no reconocido'))]),
      content: Text(reason, style: const TextStyle(color: AppColors.textSecondary)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido')),
      ],
    ));
  }
}
