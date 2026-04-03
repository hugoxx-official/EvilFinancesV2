import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import '../../../data/models/category.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(savingsGoalsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Ahorro y Objetivos'),
        actions: [IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddGoal(context, ref))],
      ),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (goals) {
          if (goals.isEmpty) {
            return const NeonEmptyState(
              icon: Icons.savings_rounded,
              title: 'Sin objetivos de ahorro',
              subtitle: 'Crea tu primer objetivo para empezar a ahorrar',
            );
          }
          final totalSaved = goals.fold(0.0, (s, g) => s + g.currentAmount);
          final totalTarget = goals.fold(0.0, (s, g) => s + g.targetAmount);
          final avgProgress = totalTarget > 0 ? (totalSaved / totalTarget) : 0.0;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              _buildSummaryCard(context, totalSaved, goals.length, avgProgress),
              const NeonSectionHeader(title: 'Objetivos Activos', accentColor: AppColors.neonGreen),
              ...goals.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.md),
                child: _buildGoalCard(context, ref, g),
              )),
              const SizedBox(height: 100),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, double totalSaved, int goalCount, double avgProgress) {
    return NeonCard(
      glowColor: AppColors.neonGreen,
      showAccentBar: true,
      accentGradient: AppColors.incomeGradient,
      padding: const EdgeInsets.all(AppSizes.xxl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Ahorro Total', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSizes.sm),
        Text('${totalSaved.toStringAsFixed(2)} €', style: GoogleFonts.jetBrainsMono(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.neonGreen)),
        const SizedBox(height: AppSizes.md),
        Row(children: [
          _stat(context, '$goalCount objetivos', AppColors.neonCyan),
          const SizedBox(width: AppSizes.sm),
          _stat(context, '${(avgProgress * 100).toInt()}% completado', AppColors.neonGreen),
        ]),
      ]),
    );
  }

  Widget _stat(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildGoalCard(BuildContext context, WidgetRef ref, SavingsGoal g) {
    final color = _goalColor(g.progress);
    final icon = _goalIcon(g.icon);

    return NeonCard(
      glowColor: color,
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.name, style: Theme.of(context).textTheme.titleSmall),
            if (g.deadline != null) Text('Meta: ${g.deadline!.day}/${g.deadline!.month}/${g.deadline!.year}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${(g.progress * 100).toInt()}%', style: GoogleFonts.jetBrainsMono(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
            if (g.monthlyNeeded != null) Text('${g.monthlyNeeded!.toStringAsFixed(0)} €/mes', style: Theme.of(context).textTheme.labelSmall),
          ]),
        ]),
        const SizedBox(height: AppSizes.md),
        NeonProgressBar(progress: g.progress, color: color, height: 8),
        const SizedBox(height: AppSizes.sm),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${g.currentAmount.toStringAsFixed(0)} €', style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
          Text('${g.targetAmount.toStringAsFixed(0)} €', style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        ]),
        const SizedBox(height: AppSizes.md),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _showAddContribution(context, ref, g),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Aportar'),
          )),
          const SizedBox(width: AppSizes.sm),
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _showEditGoal(context, ref, g),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Editar'),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.textSecondary, side: const BorderSide(color: AppColors.borderMedium)),
          )),
          const SizedBox(width: AppSizes.sm),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.neonRed, size: 20),
            onPressed: () async {
              await ref.read(savingsRepositoryProvider).deleteGoal(g.id);
              ref.invalidate(savingsGoalsProvider);
            },
          ),
        ]),
      ]),
    );
  }

  Color _goalColor(double progress) {
    if (progress >= 1.0) return AppColors.neonGreen;
    if (progress >= 0.6) return AppColors.neonCyan;
    if (progress >= 0.3) return AppColors.neonPurple;
    return AppColors.neonOrange;
  }

  IconData _goalIcon(String? iconName) {
    switch (iconName) {
      case 'shield': return Icons.shield_rounded;
      case 'flight': return Icons.flight_rounded;
      case 'laptop': return Icons.laptop_rounded;
      case 'home': return Icons.home_rounded;
      case 'car': return Icons.directions_car_rounded;
      case 'school': return Icons.school_rounded;
      default: return Icons.savings_rounded;
    }
  }

  void _showAddGoal(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    DateTime? deadline;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: AppSizes.xl),
              Text('Nuevo Objetivo', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSizes.xl),
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre del objetivo', prefixIcon: Icon(Icons.flag_rounded))),
              const SizedBox(height: AppSizes.lg),
              TextField(controller: targetController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Importe objetivo (€)', prefixIcon: Icon(Icons.euro_rounded))),
              const SizedBox(height: AppSizes.lg),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_rounded, color: AppColors.neonCyan),
                title: Text(deadline != null ? '${deadline!.day}/${deadline!.month}/${deadline!.year}' : 'Fecha límite (opcional)'),
                onTap: () async {
                  final picked = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 180)), firstDate: DateTime.now(), lastDate: DateTime(2035));
                  if (picked != null) setModalState(() => deadline = picked);
                },
              ),
              const SizedBox(height: AppSizes.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final target = double.tryParse(targetController.text.replaceAll(',', '.'));
                    if (nameController.text.isEmpty || target == null || target <= 0) return;
                    final goal = SavingsGoal(
                      id: const Uuid().v4(),
                      name: nameController.text.trim(),
                      targetAmount: target,
                      deadline: deadline,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(savingsRepositoryProvider).insertGoal(goal);
                    ref.invalidate(savingsGoalsProvider);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Crear objetivo'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }

  void _showAddContribution(BuildContext context, WidgetRef ref, SavingsGoal g) {
    final amountController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: AppSizes.xl),
          Text('Aportar a "${g.name}"', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSizes.sm),
          Text('${g.currentAmount.toStringAsFixed(0)} € / ${g.targetAmount.toStringAsFixed(0)} €', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSizes.xl),
          TextField(controller: amountController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Importe de aportación (€)', prefixIcon: Icon(Icons.add_rounded))),
          const SizedBox(height: AppSizes.xxl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text.replaceAll(',', '.'));
                if (amount == null || amount <= 0) return;
                await ref.read(savingsRepositoryProvider).addContribution(g.id, amount);
                ref.invalidate(savingsGoalsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Aportar'),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
        ]),
      ),
    );
  }

  void _showEditGoal(BuildContext context, WidgetRef ref, SavingsGoal g) {
    final nameController = TextEditingController(text: g.name);
    final targetController = TextEditingController(text: g.targetAmount.toStringAsFixed(0));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: AppSizes.xl),
          Text('Editar objetivo', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSizes.xl),
          TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.flag_rounded))),
          const SizedBox(height: AppSizes.lg),
          TextField(controller: targetController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Importe objetivo (€)', prefixIcon: Icon(Icons.euro_rounded))),
          const SizedBox(height: AppSizes.xxl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final target = double.tryParse(targetController.text.replaceAll(',', '.'));
                if (nameController.text.isEmpty || target == null || target <= 0) return;
                final updated = SavingsGoal(
                  id: g.id,
                  name: nameController.text.trim(),
                  targetAmount: target,
                  currentAmount: g.currentAmount,
                  deadline: g.deadline,
                  icon: g.icon,
                  color: g.color,
                  priority: g.priority,
                  isCompleted: g.isCompleted,
                  isActive: g.isActive,
                  accountId: g.accountId,
                  createdAt: g.createdAt,
                  updatedAt: DateTime.now(),
                );
                await ref.read(savingsRepositoryProvider).updateGoal(updated);
                ref.invalidate(savingsGoalsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Guardar cambios'),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
        ]),
      ),
    );
  }
}
