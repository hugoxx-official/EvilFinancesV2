import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../providers/database_providers.dart';

// ═══════════════════════════════════════════════════════════════
// AMOUNT DISPLAY
// ═══════════════════════════════════════════════════════════════

class AmountDisplay extends ConsumerWidget {
  final double amount;
  final bool showSign;
  final double fontSize;
  final FontWeight fontWeight;
  final Color? color;
  final bool compact;

  const AmountDisplay({
    super.key,
    required this.amount,
    this.showSign = false,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w600,
    this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hide = ref.watch(hideAmountsProvider);
    if (hide) {
      return Text(
        '••••',
        style: GoogleFonts.jetBrainsMono(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color ?? AppColors.textSecondary,
        ),
      );
    }

    final isPositive = amount >= 0;
    final displayColor = color ??
        (showSign
            ? (isPositive ? AppColors.neonGreen : AppColors.neonPink)
            : AppColors.textPrimary);

    final sign = showSign ? (isPositive ? '+' : '') : '';
    final formatted = compact
        ? _compactAmount(amount)
        : '${amount.toStringAsFixed(2)} €';

    return Text(
      '$sign$formatted',
      style: GoogleFonts.jetBrainsMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: displayColor,
      ),
    );
  }

  String _compactAmount(double v) {
    final abs = v.abs();
    final prefix = v < 0 ? '-' : '';
    if (abs >= 1000000) return '$prefix${(abs / 1000000).toStringAsFixed(1)}M €';
    if (abs >= 1000) return '$prefix${(abs / 1000).toStringAsFixed(1)}K €';
    return '$prefix${abs.toStringAsFixed(2)} €';
  }
}

// ═══════════════════════════════════════════════════════════════
// NEON PROGRESS BAR
// ═══════════════════════════════════════════════════════════════

class NeonProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  final double height;
  final bool showLabel;

  const NeonProgressBar({
    super.key,
    required this.progress,
    required this.color,
    this.height = 8,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: AppColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
            AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              widthFactor: clamped,
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.8), color],
                  ),
                  borderRadius: BorderRadius.circular(height / 2),
                  boxShadow: [
                    BoxShadow(color: color.withOpacity(0.4), blurRadius: 6),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (showLabel) ...[
          const SizedBox(height: 4),
          Text(
            '${(clamped * 100).toInt()}%',
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// NEON EMPTY STATE
// ═══════════════════════════════════════════════════════════════

class NeonEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const NeonEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.xxxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSizes.xl),
            decoration: BoxDecoration(
              color: AppColors.neonCyan.withOpacity(0.06),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.neonCyan.withOpacity(0.12)),
            ),
            child: Icon(
              icon,
              size: AppSizes.iconHuge,
              color: AppColors.neonCyan.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSizes.xs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSizes.xl),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// NEON SECTION HEADER
// ═══════════════════════════════════════════════════════════════

class NeonSectionHeader extends StatelessWidget {
  final String title;
  final Color accentColor;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  const NeonSectionHeader({
    super.key,
    required this.title,
    this.accentColor = AppColors.neonCyan,
    this.trailing,
    this.onTrailingTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.xl, bottom: AppSizes.md),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [
                BoxShadow(color: accentColor.withOpacity(0.5), blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(
                trailing!,
                style: TextStyle(
                  fontSize: 13,
                  color: accentColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// NEON ERROR WIDGET — V2
// ═══════════════════════════════════════════════════════════════

class NeonErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final bool compact;

  const NeonErrorWidget({
    super.key,
    required this.message,
    this.onRetry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 16, color: AppColors.neonRed),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: AppColors.neonRed),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onRetry,
              child: Text(
                'Reintentar',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.neonCyan,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSizes.lg),
              decoration: BoxDecoration(
                color: AppColors.neonRed.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.neonRed.withOpacity(0.2)),
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: AppColors.neonRed,
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            Text(
              'Algo salió mal',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSizes.xl),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.neonCyan,
                  side: BorderSide(color: AppColors.neonCyan.withOpacity(0.5)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SKELETON LOADERS — V2 Premium shimmer
// ═══════════════════════════════════════════════════════════════

class _ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const _ShimmerBox({
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = Tween<double>(begin: -1.5, end: 1.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(-1.0 + _anim.value, 0),
            end: Alignment(1.0 + _anim.value, 0),
            colors: [
              AppColors.surface,
              AppColors.surfaceElevated,
              AppColors.surfaceHover,
              AppColors.surfaceElevated,
              AppColors.surface,
            ],
            stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
          ),
        ),
      ),
    );
  }
}

class SkeletonLine extends StatelessWidget {
  final double height;
  final double? width;
  final double widthFactor;
  final double borderRadius;

  const SkeletonLine({
    super.key,
    this.height = 14,
    this.width,
    this.widthFactor = 1.0,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width -
        (AppSizes.screenPadding * 2);
    final w = width ?? (screenWidth * widthFactor);
    return _ShimmerBox(width: w, height: height, borderRadius: borderRadius);
  }
}

class SkeletonTransactionTile extends StatelessWidget {
  const SkeletonTransactionTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            _ShimmerBox(width: 40, height: 40, borderRadius: 10),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ShimmerBox(
                      width: double.infinity, height: 13, borderRadius: 6),
                  const SizedBox(height: 6),
                  _ShimmerBox(width: 100, height: 11, borderRadius: 6),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.md),
            _ShimmerBox(width: 64, height: 16, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}

class SkeletonStatCard extends StatelessWidget {
  const SkeletonStatCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ShimmerBox(width: 36, height: 36, borderRadius: 8),
              const Spacer(),
              _ShimmerBox(width: 50, height: 20, borderRadius: 99),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          _ShimmerBox(width: 120, height: 22, borderRadius: 6),
          const SizedBox(height: 6),
          _ShimmerBox(width: 80, height: 12, borderRadius: 6),
        ],
      ),
    );
  }
}

class SkeletonCard extends StatelessWidget {
  final double height;
  const SkeletonCard({super.key, this.height = 80});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Container(
        height: height,
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            _ShimmerBox(width: 40, height: 40, borderRadius: 10),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ShimmerBox(
                      width: double.infinity, height: 13, borderRadius: 6),
                  const SizedBox(height: 8),
                  _ShimmerBox(
                      width: double.infinity, height: 6, borderRadius: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// NEON BADGE — V2
// ═══════════════════════════════════════════════════════════════

class NeonBadge extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;

  const NeonBadge({
    super.key,
    required this.text,
    this.color = AppColors.neonCyan,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.15), blurRadius: 6),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// NEON INFO ROW
// ═══════════════════════════════════════════════════════════════

class NeonInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final IconData? icon;

  const NeonInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.textMuted),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: valueColor ?? AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
