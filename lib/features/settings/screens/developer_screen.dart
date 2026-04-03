import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/services/notification_service.dart';

class DeveloperScreen extends ConsumerWidget {
  const DeveloperScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modo Desarrollador'),
      ),
      body: const _DeveloperBody(),
    );
  }
}

class _DeveloperBody extends ConsumerStatefulWidget {
  const _DeveloperBody();

  @override
  ConsumerState<_DeveloperBody> createState() => _DeveloperBodyState();
}

class _DeveloperBodyState extends ConsumerState<_DeveloperBody> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const NeonSectionHeader(title: 'HERRAMIENTAS PUSH', accentColor: AppColors.neonCyan),
        const SizedBox(height: AppSizes.md),
        NeonCard(
          padding: const EdgeInsets.all(AppSizes.md),
          glowColor: AppColors.neonPurple,
          onTap: () {
            LocalNotificationService.showNotification(
              id: 1,
              title: 'EvilFinance Alerta',
              body: 'Tus operaciones han sido procesadas con éxito',
            );
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notificación lanzada')));
          },
          child: const Row(
            children: [
              Icon(Icons.notifications_active_rounded, color: AppColors.neonPurple),
              SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lanzar Notificación Inmediata', style: TextStyle(color: AppColors.textPrimary)),
                    Text('Prueba el sistema OS de notificaciones locales', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        NeonCard(
          padding: const EdgeInsets.all(AppSizes.md),
          glowColor: AppColors.neonPink,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notificación programada en 5 segundos...')));
            Future.delayed(const Duration(seconds: 5), () {
              LocalNotificationService.showNotification(
                id: 2,
                title: 'Alerta Programada',
                body: 'Ha pasado el tiempo establecido de 5s',
              );
            });
          },
          child: const Row(
            children: [
              Icon(Icons.schedule_rounded, color: AppColors.neonPink),
              SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lanzar Notificación (Programada 5s)', style: TextStyle(color: AppColors.textPrimary)),
                    Text('Dispara un Future con la notificación local', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.xl),
        const NeonSectionHeader(title: 'DATOS DE SISTEMA', accentColor: AppColors.neonRed),
        const SizedBox(height: AppSizes.md),
        const Padding(
          padding: EdgeInsets.all(AppSizes.md),
          child: Text(
            'Estas herramientas avanzadas te permiten validar que el núcleo Nativo del SO responde a EvilFinance.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
