import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/shell/app_shell.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/transactions/screens/transactions_list_screen.dart';
import '../../features/transactions/screens/add_transaction_screen.dart';
import '../../features/categories/screens/categories_screen.dart';
import '../../features/accounts/screens/accounts_screen.dart';
import '../../features/budgets/screens/budgets_screen.dart';
import '../../features/savings/screens/savings_screen.dart';
import '../../features/investments/screens/portfolio_screen.dart';
import '../../features/reports/screens/reports_screen.dart';
import '../../features/settings/screens/developer_screen.dart';
import '../../features/calendar/screens/calendar_screen.dart';
import '../../features/rules/screens/rules_screen.dart';
import '../../features/imports/screens/import_select_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/settings/screens/about_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/projection/screens/projection_screen.dart';
import '../../features/security/screens/pin_lock_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../core/providers/security_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../data/models/transaction.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final securityState = ref.watch(securityProvider);
  final authState = ref.watch(authProvider);
  
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final uri = state.uri.toString();

      // ── Esperar inicialización de ambos sistemas ─────────────────
      if (!securityState.isInitialized || !authState.isInitialized) return null;

      final hasSeenOnboarding = securityState.hasSeenOnboarding;
      final isLocked = securityState.isLocked && securityState.isPinConfigured;
      // Require login/register any time the user isn't authenticated
      final needsLogin = !authState.isLoggedIn;

      final isGoingToOnboarding = uri == '/onboarding';
      final isGoingToPin = uri == '/pin';
      final isGoingToLogin = uri == '/login';
      final isGoingToRegister = uri == '/register';

      // 1. Onboarding (primera ejecución)
      if (!hasSeenOnboarding) {
        return isGoingToOnboarding ? null : '/onboarding';
      }

      // 2. Si no ha iniciado sesión (sin cuenta o con cuenta+contraseña) → login/register
      if (needsLogin && !isGoingToLogin && !isGoingToRegister) {
        return '/login';
      }

      // 3. PIN de seguridad (bloqueo de pantalla)
      if (isLocked) {
        return isGoingToPin ? null : '/pin';
      }

      // 4. Evitar volver atrás a pantallas ya superadas
      if (!isLocked && !needsLogin &&
          (isGoingToPin || isGoingToOnboarding || isGoingToLogin || isGoingToRegister)) {
        return '/';
      }

      return null;
    },
    routes: [
      // Shell route for bottom navigation
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(child: child);
        },
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/transactions',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TransactionsListScreen(),
            ),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReportsScreen(),
            ),
          ),
          GoRoute(
            path: '/savings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SavingsScreen(),
            ),
          ),
          // Drawer routes
          GoRoute(
            path: '/categories',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CategoriesScreen(),
            ),
          ),
          GoRoute(
            path: '/budgets',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BudgetsScreen(),
            ),
          ),
          GoRoute(
            path: '/investments',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PortfolioScreen(),
            ),
          ),
          GoRoute(
            path: '/accounts',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AccountsScreen(),
            ),
          ),
          GoRoute(
            path: '/calendar',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CalendarScreen(),
            ),
          ),
          GoRoute(
            path: '/rules',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RulesScreen(),
            ),
          ),
          GoRoute(
            path: '/imports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ImportSelectScreen(),
            ),
          ),
          GoRoute(
            path: '/notifications',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: NotificationsScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
          GoRoute(
            path: '/dev',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DeveloperScreen(),
            ),
          ),
          GoRoute(
            path: '/about',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AboutScreen(),
            ),
          ),
          GoRoute(
            path: '/projection',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProjectionScreen(),
            ),
          ),
        ],
      ),
      // Full-screen routes (no bottom nav)
      GoRoute(
        path: '/transactions/add',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return AddTransactionScreen(
            editTransaction: extra?['transaction'] as Transaction?,
            initialType: extra?['initialType'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const OnboardingScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/pin',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const PinLockScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
    ],
  );
});
