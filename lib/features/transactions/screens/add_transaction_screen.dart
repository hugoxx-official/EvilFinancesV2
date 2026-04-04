import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/neon_input.dart';
import '../../../core/utils/icon_color_mapper.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/models/transaction.dart' as db;
import '../../../data/models/category.dart';
import '../../../data/models/account.dart';
import '../../../data/services/categorization_service.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final db.Transaction? editTransaction;
  final String? initialType;

  const AddTransactionScreen({
    super.key,
    this.editTransaction,
    this.initialType,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  late String _selectedType;
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;
  bool _isRecurring = false;
  bool _isFavorite = false;

  Category? _selectedCategory;
  String _selectedAccountId = 'acc_bank_main';
  String? _transferAccountId;

  // AI suggestion state
  Category? _aiSuggestedCategory;
  double _aiConfidence = 0.0;
  bool _aiSuggestionDismissed = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType ?? 'expense';
    _descriptionController.addListener(_onDescriptionChanged);

    if (widget.editTransaction != null) {
      final tx = widget.editTransaction!;
      _selectedType = tx.type;
      // We format the double nicely, e.g. removing .0 if integer could be done but we'll use toStringAsFixed or simple toString
      _amountController.text = tx.amount.toString();
      _descriptionController.text = tx.description ?? '';
      _notesController.text = tx.notes ?? '';
      _selectedDate = tx.date;
      _selectedAccountId = tx.accountId;
      if (tx.type == 'transfer') {
        _transferAccountId = tx.toAccountId;
      }
      // For category, we save the string ID in a new variable or wait for the provider to load? Wait.
      // _selectedCategory is a dynamic load from riverpod. The user will have to select it again unless we pre-load it. Let's just keep ID.
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        title: Text(widget.editTransaction != null ? 'Editar Movimiento' : 'Nuevo Movimiento'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTypeSelector(),
            const SizedBox(height: AppSizes.xxl),
            NeonMoneyInput(controller: _amountController, label: 'Importe', autofocus: true),
            const SizedBox(height: AppSizes.lg),
            NeonInput(controller: _descriptionController, label: 'Descripción', hint: 'Ej: Compra en supermercado', prefixIcon: Icons.description_rounded),
            const SizedBox(height: AppSizes.sm),

            // AI categorization suggestion
            _buildAISuggestion(),

            // Category picker - now functional
            _buildCategoryPicker(),
            const SizedBox(height: AppSizes.lg),

            // Account picker - now functional
            _buildAccountPicker(),
            const SizedBox(height: AppSizes.lg),

            if (_selectedType == 'transfer') ...[
              _buildTransferAccountPicker(),
              const SizedBox(height: AppSizes.lg),
            ],

            NeonInput(
              label: 'Fecha', 
              hint: '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}', 
              prefixIcon: Icons.calendar_today_rounded, 
              readOnly: true, 
              onTap: () => _selectDate(context),
            ),
            const SizedBox(height: AppSizes.lg),
            NeonInput(controller: _notesController, label: 'Notas (opcional)', hint: 'Añadir notas...', prefixIcon: Icons.notes_rounded, maxLines: 3),
            const SizedBox(height: AppSizes.lg),
            _buildOptionsRow(),
            const SizedBox(height: AppSizes.xxxl),
            _isSaving
              ? const Center(child: CircularProgressIndicator(color: AppColors.neonCyan))
              : Column(
                  children: [
                    NeonButton(label: 'Guardar movimiento', icon: Icons.check_rounded, onPressed: () => _saveTransaction(true)),
                    const SizedBox(height: AppSizes.lg),
                    NeonButton(label: 'Guardar y añadir otro', icon: Icons.add_rounded, isOutlined: true, onPressed: () => _saveTransaction(false)),
                  ],
                ),
            const SizedBox(height: AppSizes.huge),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryPicker() {
    final catColor = _selectedCategory != null
        ? ColorMapper.getColor(_selectedCategory!.color, fallback: AppColors.neonCyan)
        : AppColors.textMuted;
    final catIcon = _selectedCategory != null
        ? IconMapper.getIcon(_selectedCategory!.icon)
        : Icons.category_rounded;

    return GestureDetector(
      onTap: () => _showCategorySheet(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: _selectedCategory != null ? catColor.withOpacity(0.4) : AppColors.borderSubtle),
        ),
        child: Row(children: [
          Icon(catIcon, color: catColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _selectedCategory?.name ?? 'Seleccionar categoría',
              style: TextStyle(
                color: _selectedCategory != null ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 14,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
        ]),
      ),
    );
  }

  Widget _buildAccountPicker() {
    final accountsAsync = ref.watch(accountsProvider);
    return accountsAsync.when(
      loading: () => NeonInput(label: 'Cuenta', hint: 'Cargando...', prefixIcon: Icons.account_balance_rounded, readOnly: true, onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cargando cuentas...')))),
      error: (_, __) => NeonInput(label: 'Cuenta', hint: 'Error', prefixIcon: Icons.account_balance_rounded, readOnly: true, onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error cargando cuentas')))),
      data: (accounts) {
        final _ma = accounts.where((a) => a.id == _selectedAccountId).toList();
        final current = _ma.isNotEmpty ? _ma.first : null;
        return GestureDetector(
          onTap: () => _showAccountSheet(accounts, false),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(children: [
              const Icon(Icons.account_balance_rounded, color: AppColors.neonBlue, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(current?.name ?? 'Seleccionar cuenta', style: const TextStyle(fontSize: 14))),
              Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildTransferAccountPicker() {
    final accountsAsync = ref.watch(accountsProvider);
    return accountsAsync.when(
      loading: () => NeonInput(label: 'Cuenta destino', hint: 'Cargando...', prefixIcon: Icons.arrow_forward_rounded, readOnly: true, onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cargando cuentas destino...')))),
      error: (_, __) => NeonInput(label: 'Cuenta destino', hint: 'Error', prefixIcon: Icons.arrow_forward_rounded, readOnly: true, onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error cargando cuentas destino')))),
      data: (accounts) {
        final _mt = accounts.where((a) => a.id == _transferAccountId).toList();
        final current = _mt.isNotEmpty ? _mt.first : null;
        return GestureDetector(
          onTap: () => _showAccountSheet(accounts, true),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(children: [
              const Icon(Icons.arrow_forward_rounded, color: AppColors.neonPurple, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(current?.name ?? 'Seleccionar cuenta destino', style: const TextStyle(fontSize: 14))),
              Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
            ]),
          ),
        );
      },
    );
  }

  void _showCategorySheet() {
    final categoriesAsync = ref.read(categoriesProvider);
    categoriesAsync.whenData((categories) {
      final filtered = categories.where((c) {
        if (_selectedType == 'expense') return c.type == 'expense';
        if (_selectedType == 'income') return c.type == 'income';
        return true;
      }).toList();

      showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.surfaceElevated,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: AppSizes.lg),
            Text('Seleccionar categoría', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: AppSizes.md),
            ...filtered.map((cat) {
              final color = ColorMapper.getColor(cat.color, fallback: AppColors.neonCyan);
              final icon = IconMapper.getIcon(cat.icon);
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 20),
                ),
                title: Text(cat.name),
                trailing: _selectedCategory?.id == cat.id ? Icon(Icons.check_circle_rounded, color: color) : null,
                onTap: () {
                  setState(() => _selectedCategory = cat);
                  Navigator.pop(ctx);
                },
              );
            }),
          ]),
        ),
      );
    });
  }

  void _showAccountSheet(List<Account> accounts, bool isTransfer) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: AppSizes.lg),
          Text(isTransfer ? 'Cuenta destino' : 'Seleccionar cuenta', style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: AppSizes.md),
          ...accounts.map((acc) {
            final color = ColorMapper.getColor(acc.color, fallback: AppColors.neonBlue);
            final selected = isTransfer ? _transferAccountId == acc.id : _selectedAccountId == acc.id;
            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(IconMapper.getIcon(acc.icon), color: color, size: 20),
              ),
              title: Text(acc.name),
              trailing: selected ? Icon(Icons.check_circle_rounded, color: color) : null,
              onTap: () {
                setState(() {
                  if (isTransfer) {
                    _transferAccountId = acc.id;
                  } else {
                    _selectedAccountId = acc.id;
                  }
                });
                Navigator.pop(ctx);
              },
            );
          }),
        ]),
      ),
    );
  }

  Widget _buildTypeSelector() {
    final types = [
      ('expense', 'Gasto', Icons.arrow_upward_rounded, AppColors.neonPink),
      ('income', 'Ingreso', Icons.arrow_downward_rounded, AppColors.neonGreen),
      ('transfer', 'Transfer.', Icons.swap_horiz_rounded, AppColors.neonBlue),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.backgroundSecondary, borderRadius: BorderRadius.circular(AppSizes.radiusMd), border: Border.all(color: AppColors.borderSubtle)),
      child: Row(
        children: types.map((type) {
          final isSelected = _selectedType == type.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _selectedType = type.$1;
                _selectedCategory = null; // reset when type changes
                _aiSuggestedCategory = null;
                _aiSuggestionDismissed = false;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
                decoration: BoxDecoration(
                  color: isSelected ? type.$4.withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  border: isSelected ? Border.all(color: type.$4.withOpacity(0.3)) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(type.$3, size: 16, color: isSelected ? type.$4 : AppColors.textMuted),
                    const SizedBox(width: 6),
                    Text(type.$2, style: TextStyle(color: isSelected ? type.$4 : AppColors.textMuted, fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400)),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOptionsRow() {
    return Row(
      children: [
        Expanded(child: _optionTile(Icons.repeat_rounded, 'Recurrente', _isRecurring, (v) => setState(() => _isRecurring = v))),
        const SizedBox(width: AppSizes.sm),
        Expanded(child: _optionTile(Icons.star_rounded, 'Favorito', _isFavorite, (v) => setState(() => _isFavorite = v))),
      ],
    );
  }

  Widget _optionTile(IconData icon, String label, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMd), border: Border.all(color: AppColors.borderSubtle)),
      child: Row(children: [
        Icon(icon, color: value ? AppColors.neonCyan : AppColors.textMuted, size: 20),
        const SizedBox(width: AppSizes.sm),
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Switch(value: value, onChanged: onChanged),
      ]),
    );
  }

  void _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context, 
      initialDate: _selectedDate, 
      firstDate: DateTime(2020), 
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveTransaction(bool popOnSuccess) async {
    final amountText = _amountController.text.replaceAll(',', '.');
    final amount = double.tryParse(amountText);
    
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, indica un importe válido', style: TextStyle(color: Colors.white))));
      return;
    }

    if (_descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Añade una descripción', style: TextStyle(color: Colors.white))));
      return;
    }

    setState(() => _isSaving = true);

    // Auto-categorize if no category selected
    String? categoryId = _selectedCategory?.id;
    if (categoryId == null) {
      categoryId = await _autoCategorize(_descriptionController.text);
    }

    final tx = db.Transaction(
      id: widget.editTransaction?.id ?? const Uuid().v4(),
      type: _selectedType,
      amount: amount,
      date: _selectedDate,
      description: _descriptionController.text,
      accountId: _selectedAccountId,
      categoryId: categoryId,
      notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      createdAt: widget.editTransaction?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    if (widget.editTransaction != null) {
      await ref.read(transactionRepositoryProvider).updateTransaction(tx);
    } else {
      await ref.read(transactionRepositoryProvider).insertTransaction(tx);
    }

    // Recalculate budget spent amounts for current month
    if (tx.type == 'expense') {
      await ref.read(budgetRepositoryProvider).recalculateBudgetsForMonth(
        _selectedDate.month,
        _selectedDate.year,
      );
      ref.invalidate(budgetsProvider);
    }

    // Sync to investment portfolio if category is linked
    if (tx.categoryId != null) {
      final categories = ref.read(categoriesProvider).valueOrNull ?? [];
      await ref.read(investmentLinkServiceProvider).syncFromTransaction(tx, categories);
      ref.invalidate(investmentsProvider);
      ref.invalidate(investmentOperationsProvider);
    }

    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(totalBalanceProvider);
    ref.invalidate(accountsProvider);

    if (!mounted) return;
    
    setState(() => _isSaving = false);
    
    if (popOnSuccess) {
      Navigator.of(context).pop();
    } else {
      _amountController.clear();
      _descriptionController.clear();
      _notesController.clear();
      setState(() {
        _selectedCategory = null;
        _isFavorite = false;
        _isRecurring = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Movimiento guardado', style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.neonGreen,
      ));
    }
  }

  void _onDescriptionChanged() {
    final text = _descriptionController.text;
    if (text.length < 3) {
      if (_aiSuggestedCategory != null) {
        setState(() {
          _aiSuggestedCategory = null;
          _aiSuggestionDismissed = false;
        });
      }
      return;
    }

    final categoriesAsync = ref.read(categoriesProvider);
    categoriesAsync.whenData((categories) {
      final rules = categories
          .where((c) => c.keywords.isNotEmpty)
          .map((c) => CategoryRule(
                categoryId: c.id,
                name: c.name,
                keywords: c.keywords,
                priority: c.type == _selectedType ? 10 : 0,
              ))
          .toList();

      final result = CategorizationService.classify(
        text,
        null,
        rules,
        [],
      );

      if (result != null && result.confidence > 0.45 && _selectedCategory == null) {
        final _mc2 = categories.where((c) => c.id == result.categoryId).toList();
        final cat = _mc2.isNotEmpty ? _mc2.first : null;
        if (cat != null && mounted) {
          setState(() {
            _aiSuggestedCategory = cat;
            _aiConfidence = result.confidence;
            _aiSuggestionDismissed = false;
          });
        }
      } else if (mounted && _aiSuggestedCategory != null) {
        setState(() => _aiSuggestedCategory = null);
      }
    });
  }

  Widget _buildAISuggestion() {
    if (_aiSuggestedCategory == null ||
        _aiSuggestionDismissed ||
        _selectedCategory != null) {
      return const SizedBox.shrink();
    }

    final cat = _aiSuggestedCategory!;
    final catColor = ColorMapper.getColor(cat.color, fallback: AppColors.neonPurple);
    final catIcon = IconMapper.getIcon(cat.icon);
    final label = _aiConfidence >= 0.9
        ? 'Alta'
        : _aiConfidence >= 0.6
            ? 'Media'
            : 'Baja';
    final labelColor = _aiConfidence >= 0.9
        ? AppColors.neonGreen
        : _aiConfidence >= 0.6
            ? AppColors.neonCyan
            : AppColors.neonOrange;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.lg),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.neonPurple.withOpacity(0.06),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.neonPurple.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.neonPurple, size: 15),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: catColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(catIcon, color: catColor, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sugerencia IA',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
                Text(cat.name,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: labelColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(label,
                style: TextStyle(color: labelColor, fontSize: 10, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() {
              _selectedCategory = cat;
              _aiSuggestedCategory = null;
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.neonCyan.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Usar',
                  style: TextStyle(color: AppColors.neonCyan, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => setState(() => _aiSuggestionDismissed = true),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, color: AppColors.textMuted, size: 15),
            ),
          ),
        ],
      ),
    );
  }

  /// Auto-categorize using the CategorizationService (fallback when no category selected on save)
  Future<String?> _autoCategorize(String description) async {
    // 1. Check user-created rules first (highest priority)
    final ruleMatch = await ref.read(ruleRepositoryProvider).applyRules(description);
    if (ruleMatch != null) return ruleMatch;

    // 2. Fall back to keyword-based categorization from category definitions
    final categoriesAsync = ref.read(categoriesProvider);
    return categoriesAsync.whenOrNull(data: (categories) {
      final rules = categories
          .where((c) => c.keywords.isNotEmpty)
          .map((c) => CategoryRule(
                categoryId: c.id,
                name: c.name,
                keywords: c.keywords,
                priority: c.type == _selectedType ? 10 : 0,
              ))
          .toList();
      final result = CategorizationService.classify(description, null, rules, []);
      return result?.categoryId;
    });
  }
}
