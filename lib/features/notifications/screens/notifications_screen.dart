import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import 'package:go_router/go_router.dart';

class _Notif {
  final String id, title, message, time, route;
  final IconData icon;
  final Color color;
  const _Notif(this.id, this.title, this.message, this.time, this.icon, this.color, this.route);
}

/// Tracks which notification IDs have been manually dismissed/read.
final _dismissedNotifsProvider = StateProvider<Set<String>>((ref) => {});

final calculatedNotificationsProvider = Provider<AsyncValue<List<_Notif>>>((ref) {
  final budgetsAsync = ref.watch(budgetsProvider);
  final savingsAsync = ref.watch(savingsGoalsProvider);

  if (budgetsAsync.isLoading || savingsAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (budgetsAsync.hasError) {
    return AsyncValue.error(budgetsAsync.error!, budgetsAsync.stackTrace!);
  }

  final List<_Notif> notifications = [];

  final budgets = budgetsAsync.value ?? [];
  for (final budget in budgets) {
    final percent = budget.spent / budget.amount;
    if (percent >= budget.alertThreshold) {
      notifications.add(_Notif(
        'budget_${budget.id}',
        '⚠️ Presupuesto al ${(percent * 100).toInt()}%',
        'El presupuesto "${budget.name ?? 'General'}" ha alcanzado el ${(percent * 100).toInt()}% de su límite.',
        'Hoy',
        Icons.warning_rounded,
        AppColors.neonOrange,
        '/budgets',
      ));
    }
  }

  final goals = savingsAsync.value ?? [];
  for (final goal in goals) {
    final percent = goal.currentAmount / goal.targetAmount;
    if (percent >= 1.0 && !goal.isCompleted) {
      notifications.add(_Notif(
        'goal_done_${goal.id}',
        '🎯 Objetivo cumplido',
        '¡Has alcanzado tu objetivo de ahorro "${goal.name}"!',
        'Reciente',
        Icons.emoji_events_rounded,
        AppColors.neonGreen,
        '/savings',
      ));
    } else if (percent > 0) {
      notifications.add(_Notif(
        'goal_progress_${goal.id}',
        '🎯 Progreso de ahorro',
        'Tu objetivo "${goal.name}" está al ${(percent * 100).toInt()}% completado.',
        'Reciente',
        Icons.flag_rounded,
        AppColors.neonPurple,
        '/savings',
      ));
    }
  }

  if (notifications.isEmpty) {
    notifications.add(const _Notif(
      'welcome',
      'Bienvenido a EvilFinance',
      'Configura tus cuentas, presupuestos y objetivos para empezar a recibir notificaciones.',
      'Hoy',
      Icons.auto_awesome_rounded,
      AppColors.neonCyan,
      '/',
    ));
  }

  return AsyncValue.data(notifications);
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(calculatedNotificationsProvider);
    final dismissed = ref.watch(_dismissedNotifsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Notificaciones'),
        actions: [
          notificationsAsync.whenOrNull(
            data: (notifications) {
              final unread = notifications.where((n) => !dismissed.contains(n.id)).toList();
              if (unread.isEmpty) return const SizedBox.shrink();
              return TextButton(
                onPressed: () {
                  ref.read(_dismissedNotifsProvider.notifier).update(
                    (state) => {...state, ...notifications.map((n) => n.id)},
                  );
                },
                child: const Text('Marcar todas'),
              );
            },
          ) ?? const SizedBox.shrink(),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.neonPink))),
        data: (notifications) {
          final visible = notifications.where((n) => !dismissed.contains(n.id)).toList();

          if (visible.isEmpty) {
            return const NeonEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Sin notificaciones',
              subtitle: 'Las alertas y avisos aparecerán aquí',
            );
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            itemCount: visible.length,
            itemBuilder: (context, index) {
              final n = visible[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.sm),
                child: Dismissible(
                  key: ValueKey(n.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: AppSizes.lg),
                    decoration: BoxDecoration(
                      color: AppColors.neonPink.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    ),
                    child: const Icon(Icons.check_rounded, color: AppColors.neonPink),
                  ),
                  onDismissed: (_) {
                    ref.read(_dismissedNotifsProvider.notifier).update(
                      (state) => {...state, n.id},
                    );
                  },
                  child: NeonCard(
                    glowColor: n.color,
                    padding: const EdgeInsets.all(AppSizes.md),
                    onTap: () {
                      ref.read(_dismissedNotifsProvider.notifier).update(
                        (state) => {...state, n.id},
                      );
                      context.push(n.route);
                    },
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: n.color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                        child: Icon(n.icon, color: n.color, size: 20),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(n.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600))),
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: n.color, shape: BoxShape.circle, boxShadow: [BoxShadow(color: n.color.withOpacity(0.5), blurRadius: 4)])),
                        ]),
                        const SizedBox(height: 4),
                        Text(n.message, style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(n.time, style: Theme.of(context).textTheme.labelSmall),
                      ])),
                    ]),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
