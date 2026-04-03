import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/models/account.dart' as db;

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Mis Cuentas'),
        actions: [IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddAccountSheet(context, ref))],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          // Total balance card
          _buildTotalCard(context, ref),
          const NeonSectionHeader(title: 'Cuentas activas', accentColor: AppColors.neonCyan),
          
          ref.watch(accountsProvider).when(
            data: (accounts) {
              if (accounts.isEmpty) {
                return const NeonEmptyState(
                  icon: Icons.account_balance_wallet_rounded, 
                  title: 'Sin cuentas', 
                  subtitle: 'Añade tu primera cuenta',
                );
              }
              return Column(
                children: accounts.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.sm),
                  child: _buildAccountTile(context, a),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
            error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.neonPink))),
          ),
          
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildTotalCard(BuildContext context, WidgetRef ref) {
    final balanceState = ref.watch(totalBalanceProvider);
    return NeonCard(
      glowColor: AppColors.neonCyan,
      showAccentBar: true,
      padding: const EdgeInsets.all(AppSizes.xxl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Balance Total', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSizes.sm),
        balanceState.when(
          data: (balance) => Text(
            '${balance.toStringAsFixed(2)} €', 
            style: GoogleFonts.jetBrainsMono(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary)
          ),
          loading: () => const CircularProgressIndicator(color: AppColors.neonCyan),
          error: (e, s) => Text('Error', style: const TextStyle(color: AppColors.neonPink)),
        ),
        const SizedBox(height: AppSizes.md),
        Row(children: [
          _miniStat(context, 'Cuentas activas', AppColors.neonCyan),
          const SizedBox(width: AppSizes.sm),
          _miniStat(context, 'EUR', AppColors.neonPurple),
        ]),
      ]),
    );
  }

  Widget _miniStat(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildAccountTile(BuildContext context, db.Account acc) {
    final Color color = ColorMapper.getColor(acc.color, fallback: AppColors.neonBlue);
    final IconData icon = IconMapper.getIcon(acc.icon);

    return NeonCard(
      glowColor: color,
      onTap: () => _showEditAccountSheet(context, acc),
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: AppSizes.lg),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(acc.name, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(acc.type ?? 'Cuenta', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${acc.currentBalance.toStringAsFixed(2)} €', style: GoogleFonts.jetBrainsMono(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text('Activa', style: TextStyle(color: AppColors.neonGreen, fontSize: 11, fontWeight: FontWeight.w500)),
        ]),
      ]),
    );
  }

  void _showEditAccountSheet(BuildContext context, db.Account acc) {
    final nameController = TextEditingController(text: acc.name);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Consumer(
          builder: (ctx, ref, _) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Editar Cuenta', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(color: AppColors.neonCyan)),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nombre de la cuenta'),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.neonPink),
                        label: const Text('Eliminar', style: TextStyle(color: AppColors.neonPink)),
                        onPressed: () async {
                          await ref.read(accountRepositoryProvider).softDeleteAccount(acc.id);
                          ref.invalidate(accountsProvider);
                          ref.invalidate(totalBalanceProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) return;
                          final updated = acc.copyWith(name: name);
                          await ref.read(accountRepositoryProvider).updateAccount(updated);
                          ref.invalidate(accountsProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Guardar'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
    );
  }

  void _showAddAccountSheet(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final balanceController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Añadir Cuenta', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(color: AppColors.neonCyan)),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nombre de la cuenta', hintText: 'Ej. Cuenta Nómina'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: balanceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Saldo Inicial (€)'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final balance = double.tryParse(balanceController.text) ?? 0.0;
                if (name.isNotEmpty) {
                  final newDbAccount = db.Account(
                    id: 'acc_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    type: 'Bancaria',
                    initialBalance: balance,
                    currentBalance: balance,
                    isActive: true,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  );
                  await ref.read(accountRepositoryProvider).insertAccount(newDbAccount);
                  ref.invalidate(accountsProvider);
                  ref.invalidate(totalBalanceProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: const Text('Guardar Cuenta'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
