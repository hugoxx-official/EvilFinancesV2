import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/neon_card.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
        title: const Text('Acerca de'),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const SizedBox(height: AppSizes.xxl),
          // App icon
          Center(
            child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: AppColors.neonCyan.withOpacity(0.3), blurRadius: 20, spreadRadius: 2)],
              ),
              child: const Icon(Icons.whatshot_rounded, color: AppColors.textOnNeon, size: 44),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Center(child: Text(AppStrings.appName, style: Theme.of(context).textTheme.headlineMedium)),
          Center(child: Text(AppStrings.appSlogan, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.neonCyan))),
          Center(child: Text('v${AppStrings.appVersion}', style: Theme.of(context).textTheme.labelSmall)),
          const SizedBox(height: AppSizes.xxxl),
          NeonCard(
            padding: const EdgeInsets.all(AppSizes.lg),
            child: Column(children: [
              _infoRow(context, 'Versión', 'V${AppStrings.appVersion} (Evil)'),
              const Divider(color: AppColors.borderSubtle, height: AppSizes.xxl),
              _infoRow(context, 'Framework', 'Flutter 3.x / Dart 3.x'),
              const Divider(color: AppColors.borderSubtle, height: AppSizes.xxl),
              _infoRow(context, 'Base de datos', 'SQLite (sqflite_ffi_web)'),
              const Divider(color: AppColors.borderSubtle, height: AppSizes.xxl),
              _infoRow(context, 'Arquitectura', 'Clean + Riverpod + GoRouter'),
              const Divider(color: AppColors.borderSubtle, height: AppSizes.xxl),
              _infoRow(context, 'Tema', 'Red Neon Devil (V2)'),
              const Divider(color: AppColors.borderSubtle, height: AppSizes.xxl),
              _infoRow(context, 'Licencia', 'Uso personal'),
            ]),
          ),
          const SizedBox(height: AppSizes.lg),
          NeonCard(
            glowColor: AppColors.neonPurple,
            padding: const EdgeInsets.all(AppSizes.lg),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Tecnologías', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSizes.md),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _techChip('Flutter', AppColors.neonCyan),
                _techChip('Dart', AppColors.neonBlue),
                _techChip('SQLite', AppColors.neonGreen),
                _techChip('Riverpod', AppColors.neonPurple),
                _techChip('GoRouter', AppColors.neonOrange),
                _techChip('fl_chart', AppColors.neonPink),
              ]),
            ]),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      Text(value, style: Theme.of(context).textTheme.titleSmall),
    ]);
  }

  Widget _techChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(AppSizes.radiusFull), border: Border.all(color: color.withOpacity(0.2))),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}
