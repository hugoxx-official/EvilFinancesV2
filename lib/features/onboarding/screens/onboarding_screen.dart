import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/providers/security_providers.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/evil_logo.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'color': AppColors.neonCyan,
      'icon': Icons.insights_rounded,
      'title': 'Bienvenido a EvilFinance',
      'description': 'Toma el control absoluto de tu patrimonio de forma visual, vibrante y sin límites. Descubre exactamente en qué va cada céntimo con gráficas dinámicas en tiempo real.',
      'useLogo': true,
    },
    {
      'color': AppColors.neonPurple,
      'icon': Icons.cloud_off_rounded,
      'title': 'Libre de nubes y corporaciones',
      'description': 'Tus finanzas son estrictamente tuyas. Los datos se procesan localmente en tu dispositivo. Cero envíos al exterior, privacidad absoluta garantizada.',
      'useLogo': false,
    },
    {
      'color': AppColors.neonGreen,
      'icon': Icons.security_rounded,
      'title': 'Seguridad sin concesiones',
      'description': 'Protege tu información con PIN opcional. Configúralo desde Ajustes cuando quieras. Empieza ya sin contraseña y añade seguridad extra después.',
      'useLogo': false,
    },
  ];

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.animateToPage(_currentPage + 1, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      ref.read(securityProvider.notifier).completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () => ref.read(securityProvider.notifier).completeOnboarding(),
                child: Text('Saltar', style: TextStyle(color: AppColors.textMuted)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final p = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        p['useLogo'] == true
                            ? EvilLogo(size: 120, color: p['color'] as Color, showText: false)
                            : Container(
                                padding: const EdgeInsets.all(AppSizes.xl),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (p['color'] as Color).withOpacity(0.15),
                                  boxShadow: [
                                    BoxShadow(color: (p['color'] as Color).withOpacity(0.3), blurRadius: 40, spreadRadius: 5),
                                  ],
                                ),
                                child: Icon(p['icon'] as IconData, size: 80, color: p['color'] as Color),
                              ),
                        const SizedBox(height: 60),
                        Text(
                          p['title'],
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSizes.md),
                        Text(
                          p['description'],
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // Indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  height: 8,
                  width: _currentPage == index ? 24 : 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? _pages[_currentPage]['color'] : AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Next / Start Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: NeonButton(
                label: _currentPage == _pages.length - 1 ? 'Empezar sin contraseña' : 'Siguiente',
                icon: _currentPage == _pages.length - 1 ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
                color: _pages[_currentPage]['color'] as Color,
                onPressed: _nextPage,
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
