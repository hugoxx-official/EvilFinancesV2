import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/providers/database_providers.dart';
import 'package:go_router/go_router.dart';

// ─── Unified notification item for display ───────────────────────────────────
class _DisplayNotif {
  final String id;
  final String title;
  final String message;
  final String time;
  final String route;
  final IconData icon;
  final Color color;
  final bool isRead;
  final bool isCalculated; // true = calculated (not in DB), false = from DB

  const _DisplayNotif({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.route,
    required this.icon,
    required this.color,
    this.isRead = false,
    this.isCalculated = false,
  });
}

// ─── Calculated notifications (budget/savings alerts) ────────────────────────
final _calculatedProvider = Provider<List<_DisplayNotif>>((ref) {
  final budgets = ref.watch(budgetsProvider).valueOrNull ?? [];
  final goals = ref.watch(savingsGoalsProvider).valueOrNull ?? [];
  final List<_DisplayNotif> notifs = [];

  for (final budget in budgets) {
    final percent = budget.spent / budget.amount;
    if (percent >= budget.alertThreshold) {
      notifs.add(_DisplayNotif(
        id: 'budget_${budget.id}',
        title: '⚠️ Presupuesto al ${(percent * 100).toInt()}%',
        message: 'El presupuesto "${budget.name ?? 'General'}" ha alcanzado el ${(percent * 100).toInt()}% de su límite.',
        time: 'Hoy',
        icon: Icons.warning_rounded,
        color: AppColors.neonOrange,
        route: '/budgets',
        isCalculated: true,
      ));
    }
  }

  for (final goal in goals) {
    final percent = goal.currentAmount / goal.targetAmount;
    if (percent >= 1.0 && !goal.isCompleted) {
      notifs.add(_DisplayNotif(
        id: 'goal_done_${goal.id}',
        title: '🎯 Objetivo cumplido',
        message: '¡Has alcanzado tu objetivo de ahorro "${goal.name}"!',
        time: 'Reciente',
        icon: Icons.emoji_events_rounded,
        color: AppColors.neonGreen,
        route: '/savings',
        isCalculated: true,
      ));
    } else if (percent > 0) {
      notifs.add(_DisplayNotif(
        id: 'goal_progress_${goal.id}',
        title: '🎯 Progreso de ahorro',
        message: 'Tu objetivo "${goal.name}" está al ${(percent * 100).toInt()}% completado.',
        time: 'Reciente',
        icon: Icons.flag_rounded,
        color: AppColors.neonPurple,
        route: '/savings',
        isCalculated: true,
      ));
    }
  }

  return notifs;
});

// ─── Helper: format timestamp ────────────────────────────────────────────────
String _timeLabel(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.inMinutes < 1) return 'Ahora';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
  if (diff.inDays == 1) return 'Ayer';
  if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
  return '${dt.day}/${dt.month}/${dt.year}';
}

// ─── Icon/color per DB notification type ─────────────────────────────────────
IconData _iconForType(String type) {
  switch (type) {
    case 'budget_alert': return Icons.warning_rounded;
    case 'goal_complete': return Icons.emoji_events_rounded;
    case 'goal_progress': return Icons.flag_rounded;
    case 'broadcast': return Icons.campaign_rounded;
    default: return Icons.notifications_rounded;
  }
}

Color _colorForType(String type) {
  switch (type) {
    case 'budget_alert': return AppColors.neonOrange;
    case 'goal_complete': return AppColors.neonGreen;
    case 'goal_progress': return AppColors.neonPurple;
    case 'broadcast': return AppColors.neonCyan;
    default: return AppColors.neonBlue;
  }
}

// ─── Screen ──────────────────────────────────────────────────────────────────
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dbAsync = ref.watch(dbNotificationsProvider);
    final calculated = ref.watch(_calculatedProvider);

    // Dismissed set for calculated notifications (in-memory only)
    final dismissed = ref.watch(_dismissedCalcProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: const Text('Notificaciones'),
        actions: [
          dbAsync.whenOrNull(
            data: (dbList) {
              final hasUnread = dbList.any((n) => !n.isRead);
              if (!hasUnread) return null;
              return TextButton(
                onPressed: () async {
                  await ref.read(notificationRepositoryProvider).markAllAsRead();
                  ref.read(notificationsRefreshProvider.notifier).state++;
                },
                child: const Text('Marcar todas'),
              );
            },
          ) ?? const SizedBox.shrink(),
        ],
      ),
      body: dbAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.neonPink))),
        data: (dbList) {
          // Build display list: DB notifications + calculated (de-duplicated)
          final dbIds = dbList.map((n) => n.id).toSet();
          final visibleCalc = calculated
              .where((c) => !dismissed.contains(c.id) && !dbIds.contains(c.id))
              .toList();

          final List<_DisplayNotif> allDisplay = [
            // DB notifications
            ...dbList.map((n) => _DisplayNotif(
                  id: n.id,
                  title: n.title,
                  message: n.message ?? '',
                  time: _timeLabel(n.createdAt),
                  icon: _iconForType(n.type),
                  color: _colorForType(n.type),
                  route: '/',
                  isRead: n.isRead,
                  isCalculated: false,
                )),
            // Calculated (alerts from budget/savings, not persisted yet)
            ...visibleCalc,
          ];

          if (allDisplay.isEmpty) {
            return const NeonEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Sin notificaciones',
              subtitle: 'Las alertas y avisos aparecerán aquí',
            );
          }

          return RefreshIndicator(
            color: AppColors.neonCyan,
            onRefresh: () async {
              ref.read(notificationsRefreshProvider.notifier).state++;
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              itemCount: allDisplay.length,
              itemBuilder: (context, index) {
                final n = allDisplay[index];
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
                    onDismissed: (_) async {
                      if (n.isCalculated) {
                        ref.read(_dismissedCalcProvider.notifier).update(
                          (s) => {...s, n.id},
                        );
                      } else {
                        await ref.read(notificationRepositoryProvider).markAsRead(n.id);
                        ref.read(notificationsRefreshProvider.notifier).state++;
                      }
                    },
                    child: NeonCard(
                      glowColor: n.isRead ? AppColors.surfaceElevated : n.color,
                      padding: const EdgeInsets.all(AppSizes.md),
                      onTap: () async {
                        if (!n.isCalculated && !n.isRead) {
                          await ref.read(notificationRepositoryProvider).markAsRead(n.id);
                          ref.read(notificationsRefreshProvider.notifier).state++;
                        } else if (n.isCalculated) {
                          ref.read(_dismissedCalcProvider.notifier).update(
                            (s) => {...s, n.id},
                          );
                        }
                        if (context.mounted && n.route != '/') {
                          context.push(n.route);
                        }
                      },
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: n.color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(n.icon, color: n.color, size: 20),
                          ),
                          const SizedBox(width: AppSizes.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        n.title,
                                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                              fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    if (!n.isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: n.color,
                                          shape: BoxShape.circle,
                                          boxShadow: [BoxShadow(color: n.color.withOpacity(0.5), blurRadius: 4)],
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(n.message, style: Theme.of(context).textTheme.bodySmall),
                                const SizedBox(height: 4),
                                Text(n.time, style: Theme.of(context).textTheme.labelSmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// In-memory dismissed set for calculated (non-persisted) notifications.
final _dismissedCalcProvider = StateProvider<Set<String>>((ref) => {});
