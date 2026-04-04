import 'package:flutter/material.dart';
import 'evil_logo.dart';

/// BrandLogo — shows a custom PNG logo if available, falls back to EvilLogo.
///
/// To use a custom logo: drop `assets/branding/logo.png` in that folder.
/// No code changes needed — the widget handles the fallback automatically.
class BrandLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final Color? color;

  const BrandLogo({
    super.key,
    this.size = 56,
    this.showText = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return _PngLogoOrFallback(
      size: size,
      showText: showText,
      fallbackColor: color ?? Theme.of(context).colorScheme.primary,
    );
  }
}

class _PngLogoOrFallback extends StatelessWidget {
  final double size;
  final bool showText;
  final Color fallbackColor;

  const _PngLogoOrFallback({
    required this.size,
    required this.showText,
    required this.fallbackColor,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => EvilLogo(
        size: size,
        color: fallbackColor,
        showText: showText,
      ),
    );
  }
}
