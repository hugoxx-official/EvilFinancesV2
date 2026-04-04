import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../theme/neon_effects.dart';

/// Premium neon card with optional glow, gradient accent, and tap handler
class NeonCard extends StatelessWidget {
  final Widget child;
  final Color? glowColor;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final LinearGradient? accentGradient;
  final bool showAccentBar;
  final double? width;
  final double? height;

  const NeonCard({
    super.key,
    required this.child,
    this.glowColor,
    this.padding,
    this.margin,
    this.borderRadius = AppSizes.radiusLg,
    this.onTap,
    this.accentGradient,
    this.showAccentBar = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    // Use theme primary color as fallback so cards change with the theme
    final effectiveGlow = glowColor ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: width,
      height: height,
      margin: margin,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: effectiveGlow.withOpacity(0.08),
          highlightColor: effectiveGlow.withOpacity(0.04),
          child: Container(
            decoration: NeonEffects.neonCardDecoration(
              glowColor: effectiveGlow,
              borderRadius: borderRadius,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: Stack(
                children: [
                  // Accent bar at top
                  if (showAccentBar)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 3,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: accentGradient ?? AppColors.primaryGradient,
                        ),
                      ),
                    ),
                  // Content
                  Padding(
                    padding: padding ??
                        EdgeInsets.all(
                          showAccentBar
                              ? AppSizes.cardPaddingLg
                              : AppSizes.cardPadding,
                        ),
                    child: child,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small stat card for dashboard overview items
class NeonStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;

  const NeonStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      glowColor: color,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                ),
                child: Icon(icon, color: color, size: AppSizes.iconMd),
              ),
              const Spacer(),
              if (subtitle != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.sm,
                    vertical: AppSizes.xs,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                  ),
                  child: Text(
                    subtitle!,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSizes.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
