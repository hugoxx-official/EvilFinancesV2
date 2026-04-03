import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/neon_theme.dart';
import 'core/router/app_router.dart';
import 'features/splash/splash_screen.dart';

class EvilFinanceApp extends ConsumerWidget {
  const EvilFinanceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'EvilFinance',
      debugShowCheckedModeBanner: false,
      theme: NeonTheme.darkTheme,
      routerConfig: router,
      // V2: Splash overlay shown on top of the whole app at startup
      builder: (context, child) => Stack(
        children: [
          child ?? const SizedBox.expand(),
          const SplashOverlay(),
        ],
      ),
    );
  }
}
