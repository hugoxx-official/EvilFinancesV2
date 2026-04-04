import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/theme_providers.dart';
import 'core/theme/app_themes.dart';
import 'core/router/app_router.dart';
import 'features/splash/splash_screen.dart';

class EvilFinanceApp extends ConsumerWidget {
  const EvilFinanceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeId = ref.watch(selectedThemeIdProvider);
    final themeData = AppThemes.getTheme(themeId);

    return MaterialApp.router(
      title: 'EvilFinance',
      debugShowCheckedModeBanner: false,
      theme: themeData,
      routerConfig: router,
      builder: (context, child) => Stack(
        children: [
          child ?? const SizedBox.expand(),
          const SplashOverlay(),
        ],
      ),
    );
  }
}
