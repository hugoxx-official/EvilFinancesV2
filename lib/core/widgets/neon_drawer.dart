import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import 'brand_logo.dart';

/// Full drawer menu for EvilFinance with all navigation options
class NeonDrawer extends StatelessWidget {
  final String currentRoute;
  final ValueChanged<String> onNavigate;

  const NeonDrawer({
    super.key,
    required this.currentRoute,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: AppColors.backgroundSecondary,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(context),
              const SizedBox(height: AppSizes.sm),
              // Menu items
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.sm,
                    vertical: AppSizes.sm,
                  ),
                  children: [
                    _buildMenuItem(
                      context,
                      icon: Icons.home_rounded,
                      label: AppStrings.navHome,
                      route: '/',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.dashboard_rounded,
                      label: AppStrings.navDashboard,
                      route: '/dashboard',
                    ),
                    const _MenuDivider(),
                    _buildSectionLabel(context, 'FINANZAS'),
                    _buildMenuItem(
                      context,
                      icon: Icons.swap_horiz_rounded,
                      label: AppStrings.navTransactions,
                      route: '/transactions',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.download_rounded,
                      label: AppStrings.menuImports,
                      route: '/imports',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.category_rounded,
                      label: AppStrings.menuCategories,
                      route: '/categories',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.account_balance_wallet_rounded,
                      label: AppStrings.menuBudgets,
                      route: '/budgets',
                      badge: AppColors.neonOrange,
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.savings_rounded,
                      label: AppStrings.navSavings,
                      route: '/savings',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.trending_up_rounded,
                      label: AppStrings.menuInvestments,
                      route: '/investments',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.account_balance_rounded,
                      label: AppStrings.menuAccounts,
                      route: '/accounts',
                    ),
                    const _MenuDivider(),
                    _buildSectionLabel(context, 'PLANIFICACIÓN'),
                    _buildMenuItem(
                      context,
                      icon: Icons.calendar_month_rounded,
                      label: AppStrings.menuCalendar,
                      route: '/calendar',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.bar_chart_rounded,
                      label: AppStrings.navReports,
                      route: '/reports',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.auto_awesome_rounded,
                      label: AppStrings.menuRules,
                      route: '/rules',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.auto_graph_rounded,
                      label: 'Proyección IA',
                      route: '/projection',
                    ),
                    // Removed duplicate /goals route as it's handled by /savings
                    /* 
                    _buildMenuItem(
                      context,
                      icon: Icons.flag_rounded,
                      label: AppStrings.menuGoals,
                      route: '/goals',
                    ),
                    */
                    const _MenuDivider(),
                    _buildSectionLabel(context, 'EXTRAS'),
                    _buildMenuItem(
                      context,
                      icon: Icons.notifications_rounded,
                      label: AppStrings.menuNotifications,
                      route: '/notifications',
                      badge: AppColors.neonPink,
                    ),
                    // Temporarily hidden for V1
                    /*
                    _buildMenuItem(
                      context,
                      icon: Icons.star_rounded,
                      label: AppStrings.menuFavorites,
                      route: '/favorites',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.archive_rounded,
                      label: AppStrings.menuArchive,
                      route: '/archive',
                    ),
                    const _MenuDivider(),
                    */
                    _buildSectionLabel(context, 'CONFIGURACIÓN'),
                    _buildMenuItem(
                      context,
                      icon: Icons.settings_rounded,
                      label: AppStrings.menuSettings,
                      route: '/settings',
                    ),
                    // Security mapped to settings for now, Help and About omitted for V1 clean UI
                    /*
                    _buildMenuItem(
                      context,
                      icon: Icons.lock_rounded,
                      label: AppStrings.menuSecurity,
                      route: '/security',
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.help_rounded,
                      label: AppStrings.menuHelp,
                      route: '/help',
                    ),
                    */
                    _buildMenuItem(
                      context,
                      icon: Icons.info_rounded,
                      label: AppStrings.menuAbout,
                      route: '/about',
                    ),
                    const SizedBox(height: AppSizes.xxl),
                  ],
                ),
              ),
              // Footer
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.xl,
        AppSizes.xxl,
        AppSizes.xl,
        AppSizes.lg,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      child: Row(
        children: [
          // App Logo con cuernos
          const BrandLogo(size: 48),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.appName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  AppStrings.appSlogan,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.lg,
        AppSizes.sm,
        AppSizes.lg,
        AppSizes.xs,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.textMuted,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
    Color? badge,
  }) {
    final isActive = currentRoute == route;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: isActive
            ? AppColors.neonCyan.withOpacity(0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: ListTile(
          leading: Icon(
            icon,
            color: isActive ? AppColors.neonCyan : AppColors.textSecondary,
            size: AppSizes.iconLg,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: isActive ? AppColors.neonCyan : AppColors.textPrimary,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              fontSize: 14,
            ),
          ),
          trailing: badge != null
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: badge,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: badge.withOpacity(0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                )
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSizes.lg,
            vertical: 0,
          ),
          dense: true,
          visualDensity: const VisualDensity(vertical: -1),
          onTap: () {
            Navigator.of(context).pop(); // Close drawer
            onNavigate(route);
          },
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'v${AppStrings.appVersion}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: AppColors.neonGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Text(
            'V2 · Evil',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.neonCyan,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.sm,
      ),
      child: Divider(
        color: AppColors.borderSubtle,
        height: 1,
      ),
    );
  }
}
