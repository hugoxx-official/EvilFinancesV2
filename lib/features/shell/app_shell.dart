import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/neon_bottom_nav.dart';
import '../../core/widgets/neon_drawer.dart';

/// Main app shell with bottom navigation and drawer
class AppShell extends StatelessWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();

    return Scaffold(
      body: child,
      drawer: NeonDrawer(
        currentRoute: location,
        onNavigate: (route) {
          context.go(route);
        },
      ),
      bottomNavigationBar: NeonBottomNav(
        currentIndex: _getNavIndex(location),
        onTap: (index) => _onNavTap(context, index),
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

  int _getNavIndex(String location) {
    if (location == '/' || location == '/dashboard') return 0;
    if (location == '/transactions') return 1;
    if (location == '/reports') return 2;
    if (location == '/savings') return 3;
    return 4; // More
  }

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/transactions');
        break;
      case 2:
        context.go('/reports');
        break;
      case 3:
        context.go('/savings');
        break;
      case 4:
        Scaffold.of(context).openDrawer();
        break;
    }
  }

  Widget? _buildFAB(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location == '/' || location == '/dashboard' || location == '/transactions') {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF1744), Color(0xFFDD2C00)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF1744).withOpacity(0.45),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => context.push('/transactions/add'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add_rounded, size: 28, color: Colors.white),
        ),
      );
    }
    return null;
  }
}
