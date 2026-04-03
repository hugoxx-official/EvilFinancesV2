import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/models/recurring_transaction.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _displayedMonth;

  static const _monthNames = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month);
  }

  void _prevMonth() => setState(() => _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1));
  void _nextMonth() => setState(() => _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1));

  @override
  Widget build(BuildContext context) {
    final upcomingAsync = ref.watch(upcomingRecurringProvider);
    final allRecurringAsync = ref.watch(recurringTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Calendario'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddRecurringDialog(context),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          _buildMiniCalendar(context, upcomingAsync),
          const NeonSectionHeader(title: 'Próximos Pagos', accentColor: AppColors.neonPink),
          upcomingAsync.when(
            data: (upcoming) {
              final expenses = upcoming.where((r) => r.type == 'expense').toList();
              if (expenses.isEmpty) {
                return const NeonEmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'Sin pagos próximos',
                  subtitle: 'Añade pagos recurrentes con el botón +',
                );
              }
              return Column(
                children: expenses.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildPaymentTile(context, r),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
            error: (e, _) => Text('Error: $e', style: const TextStyle(color: AppColors.neonPink)),
          ),
          const NeonSectionHeader(title: 'Suscripciones Activas', accentColor: AppColors.neonPurple),
          allRecurringAsync.when(
            data: (all) {
              final subs = all.where((r) => r.isActive && r.frequency == 'monthly').toList();
              if (subs.isEmpty) {
                return const NeonEmptyState(
                  icon: Icons.subscriptions_outlined,
                  title: 'Sin suscripciones',
                  subtitle: 'Añade suscripciones mensuales con el botón +',
                );
              }
              return Column(
                children: subs.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildSubscriptionTile(context, r),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
            error: (e, _) => Text('Error: $e', style: const TextStyle(color: AppColors.neonPink)),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildMiniCalendar(BuildContext context, AsyncValue<List<RecurringTransaction>> upcomingAsync) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final firstWeekday = DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday;
    final monthLabel = '${_monthNames[_displayedMonth.month - 1]} ${_displayedMonth.year}';

    // Build set of days with events from real data
    final expenseDays = <int>{};
    final incomeDays = <int>{};
    upcomingAsync.whenData((upcoming) {
      for (final r in upcoming) {
        final nd = r.nextDate;
        if (nd != null && nd.month == _displayedMonth.month && nd.year == _displayedMonth.year) {
          if (r.type == 'expense') {
            expenseDays.add(nd.day);
          } else {
            incomeDays.add(nd.day);
          }
        }
      }
    });

    return NeonCard(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary), onPressed: _prevMonth),
          Text(monthLabel, style: Theme.of(context).textTheme.titleMedium),
          IconButton(icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary), onPressed: _nextMonth),
        ]),
        const SizedBox(height: AppSizes.sm),
        Row(children: ['L', 'M', 'X', 'J', 'V', 'S', 'D'].map((d) => Expanded(
          child: Center(child: Text(d, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600))),
        )).toList()),
        const SizedBox(height: AppSizes.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
          itemCount: 42,
          itemBuilder: (context, index) {
            final day = index - firstWeekday + 2;
            if (day < 1 || day > daysInMonth) return const SizedBox();
            final isToday = day == now.day && _displayedMonth.month == now.month && _displayedMonth.year == now.year;
            final hasExpense = expenseDays.contains(day);
            final hasIncome = incomeDays.contains(day);
            return Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isToday ? AppColors.neonCyan.withOpacity(0.15) : null,
                borderRadius: BorderRadius.circular(8),
                border: isToday ? Border.all(color: AppColors.neonCyan.withOpacity(0.3)) : null,
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('$day', style: TextStyle(color: isToday ? AppColors.neonCyan : AppColors.textPrimary, fontSize: 13, fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
                if (hasExpense || hasIncome)
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (hasExpense) Container(width: 4, height: 4, margin: const EdgeInsets.only(top: 2, right: 1), decoration: const BoxDecoration(color: AppColors.neonPink, shape: BoxShape.circle)),
                    if (hasIncome) Container(width: 4, height: 4, margin: const EdgeInsets.only(top: 2, left: 1), decoration: const BoxDecoration(color: AppColors.neonGreen, shape: BoxShape.circle)),
                  ]),
              ]),
            );
          },
        ),
      ]),
    );
  }

  Widget _buildPaymentTile(BuildContext context, RecurringTransaction r) {
    final nd = r.nextDate ?? r.startDate;
    final color = AppColors.neonPink;
    return NeonCard(
      glowColor: color,
      onTap: () => _showRecurringDetail(context, r),
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${nd.day.toString().padLeft(2, '0')}', style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)),
            Text(_monthNames[nd.month - 1].substring(0, 3).toUpperCase(), style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w500)),
          ]),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.description ?? 'Sin descripción', style: Theme.of(context).textTheme.titleSmall),
          Text(r.frequencyLabel, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
        ])),
        AmountDisplay(amount: -r.amount, fontSize: 14, fontWeight: FontWeight.w600),
      ]),
    );
  }

  Widget _buildSubscriptionTile(BuildContext context, RecurringTransaction r) {
    final color = AppColors.neonPurple;
    return NeonCard(
      onTap: () => _showRecurringDetail(context, r),
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.repeat_rounded, color: AppColors.neonPurple, size: 22),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.description ?? 'Sin descripción', style: Theme.of(context).textTheme.titleSmall),
          Text('${r.frequencyLabel} · ${r.isActive ? 'Activa' : 'Inactiva'}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
        ])),
        AmountDisplay(amount: -r.amount, fontSize: 14, fontWeight: FontWeight.w600),
      ]),
    );
  }

  void _showRecurringDetail(BuildContext context, RecurringTransaction r) {
    final nd = r.nextDate ?? r.startDate;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(r.description ?? 'Sin descripción', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
            ]),
            const Divider(color: AppColors.borderSubtle),
            _detailRow('Importe', '${r.amount.toStringAsFixed(2)} €', r.type == 'expense' ? AppColors.neonPink : AppColors.neonGreen),
            _detailRow('Frecuencia', r.frequencyLabel, AppColors.textSecondary),
            _detailRow('Próximo pago', '${nd.day.toString().padLeft(2,'0')}/${nd.month.toString().padLeft(2,'0')}/${nd.year}', AppColors.neonCyan),
            _detailRow('Estado', r.isActive ? 'Activa' : 'Pausada', r.isActive ? AppColors.neonGreen : AppColors.textMuted),
            const SizedBox(height: AppSizes.lg),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final repo = ref.read(recurringTransactionRepositoryProvider);
                    await repo.setActive(r.id, active: !r.isActive);
                    ref.invalidate(recurringTransactionsProvider);
                    ref.invalidate(upcomingRecurringProvider);
                  },
                  icon: Icon(r.isActive ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  label: Text(r.isActive ? 'Pausar' : 'Reanudar'),
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.neonPink),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final repo = ref.read(recurringTransactionRepositoryProvider);
                    await repo.delete(r.id);
                    ref.invalidate(recurringTransactionsProvider);
                    ref.invalidate(upcomingRecurringProvider);
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Eliminar'),
                ),
              ),
            ]),
            const SizedBox(height: AppSizes.md),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
        Text(value, style: TextStyle(color: valueColor, fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  void _showAddRecurringDialog(BuildContext context) {
    final descController = TextEditingController();
    final amountController = TextEditingController();
    String selectedType = 'expense';
    String selectedFrequency = 'monthly';
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppSizes.screenPadding,
            right: AppSizes.screenPadding,
            top: AppSizes.screenPadding,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSizes.screenPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Expanded(child: Text('Nueva transacción recurrente', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
              ]),
              const SizedBox(height: AppSizes.lg),
              // Type selector
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () => setSheetState(() => selectedType = 'expense'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selectedType == 'expense' ? AppColors.neonPink.withOpacity(0.15) : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                      border: Border.all(color: selectedType == 'expense' ? AppColors.neonPink.withOpacity(0.4) : AppColors.borderSubtle),
                    ),
                    child: Text('Gasto', textAlign: TextAlign.center, style: TextStyle(color: selectedType == 'expense' ? AppColors.neonPink : AppColors.textMuted, fontWeight: FontWeight.w600)),
                  ),
                )),
                const SizedBox(width: AppSizes.sm),
                Expanded(child: GestureDetector(
                  onTap: () => setSheetState(() => selectedType = 'income'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selectedType == 'income' ? AppColors.neonGreen.withOpacity(0.15) : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                      border: Border.all(color: selectedType == 'income' ? AppColors.neonGreen.withOpacity(0.4) : AppColors.borderSubtle),
                    ),
                    child: Text('Ingreso', textAlign: TextAlign.center, style: TextStyle(color: selectedType == 'income' ? AppColors.neonGreen : AppColors.textMuted, fontWeight: FontWeight.w600)),
                  ),
                )),
              ]),
              const SizedBox(height: AppSizes.md),
              TextField(
                controller: descController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  labelStyle: TextStyle(color: AppColors.textMuted),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.borderSubtle)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.neonCyan)),
                ),
              ),
              const SizedBox(height: AppSizes.md),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Importe (€)',
                  labelStyle: TextStyle(color: AppColors.textMuted),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.borderSubtle)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.neonCyan)),
                ),
              ),
              const SizedBox(height: AppSizes.md),
              // Frequency selector
              DropdownButtonFormField<String>(
                value: selectedFrequency,
                dropdownColor: AppColors.surfaceElevated,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Frecuencia',
                  labelStyle: TextStyle(color: AppColors.textMuted),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.borderSubtle)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.neonCyan)),
                ),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('Diario')),
                  DropdownMenuItem(value: 'weekly', child: Text('Semanal')),
                  DropdownMenuItem(value: 'biweekly', child: Text('Quincenal')),
                  DropdownMenuItem(value: 'monthly', child: Text('Mensual')),
                  DropdownMenuItem(value: 'yearly', child: Text('Anual')),
                ],
                onChanged: (v) => setSheetState(() => selectedFrequency = v!),
              ),
              const SizedBox(height: AppSizes.md),
              // Date picker
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                    builder: (c, child) => Theme(
                      data: ThemeData.dark().copyWith(
                        colorScheme: const ColorScheme.dark(primary: AppColors.neonCyan, surface: AppColors.surfaceElevated),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) setSheetState(() => selectedDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded, color: AppColors.neonCyan, size: 18),
                    const SizedBox(width: AppSizes.sm),
                    Text(
                      'Primer pago: ${selectedDate.day.toString().padLeft(2,'0')}/${selectedDate.month.toString().padLeft(2,'0')}/${selectedDate.year}',
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: AppSizes.xl),
              NeonButton(
                label: 'Guardar',
                icon: Icons.save_rounded,
                onPressed: () async {
                  final desc = descController.text.trim();
                  final amount = double.tryParse(amountController.text.replaceAll(',', '.'));
                  if (desc.isEmpty || amount == null || amount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completa todos los campos correctamente.')));
                    return;
                  }
                  final now = DateTime.now();
                  final rt = RecurringTransaction(
                    id: const Uuid().v4(),
                    type: selectedType,
                    amount: amount,
                    description: desc,
                    accountId: 'acc_bank_main',
                    frequency: selectedFrequency,
                    startDate: selectedDate,
                    nextDate: selectedDate,
                    isActive: true,
                    createdAt: now,
                    updatedAt: now,
                  );
                  final repo = ref.read(recurringTransactionRepositoryProvider);
                  await repo.insert(rt);
                  ref.invalidate(recurringTransactionsProvider);
                  ref.invalidate(upcomingRecurringProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
