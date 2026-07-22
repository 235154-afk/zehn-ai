import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Renders the actual ZehnAI logo (assets/images/app_logo.png) inside a
/// rounded app-icon-style frame. Falls back to the old drawn "Z" mark
/// if the asset can't be loaded (e.g. not yet declared in pubspec.yaml),
/// so the app never crashes on a missing asset.
class BrandMark extends StatelessWidget {
  final double size;
  final double radiusFactor;
  const BrandMark({super.key, this.size = 56, this.radiusFactor = 0.28});

  @override
  Widget build(BuildContext context) {
    final radius = size * radiusFactor;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentStart.withOpacity(0.18),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(size * 0.14),
        child: Image.asset(
          'assets/images/app_logo.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _FallbackMark(size: size),
        ),
      ),
    );
  }
}

class _FallbackMark extends StatelessWidget {
  final double size;
  const _FallbackMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.accentGradient),
      child: Center(
        child: Text(
          'Z',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
      ),
    );
  }
}
