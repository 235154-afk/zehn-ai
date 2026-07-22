import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Soft blurred color orbs on an off-white canvas — the airy, modern
/// backdrop used behind hero/splash content, echoing the light
/// reference screens (soft peach/blue/gold blobs, heavily blurred).
class HeroBackground extends StatelessWidget {
  final Widget child;
  const HeroBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: AppColors.background),
        Positioned(
          top: -60,
          left: -40,
          child: _Orb(color: AppColors.heroOrbOne, size: 220),
        ),
        Positioned(
          top: 40,
          right: -60,
          child: _Orb(color: AppColors.heroOrbTwo, size: 260),
        ),
        Positioned(
          bottom: -80,
          left: 20,
          child: _Orb(color: AppColors.heroOrbThree, size: 200),
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
          child: const SizedBox.expand(),
        ),
        child,
      ],
    );
  }
}

class _Orb extends StatelessWidget {
  final Color color;
  final double size;
  const _Orb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(0.55), color.withOpacity(0)],
        ),
      ),
    );
  }
}
