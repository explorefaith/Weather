import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../theme_engine/atmosphere.dart';

/// Clean white / soft blue background used on sub-screens. The top tint follows
/// the current weather atmosphere so every page feels part of the same sky.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child, this.atmosphere});

  final Widget child;
  final Atmosphere? atmosphere;

  @override
  Widget build(BuildContext context) {
    final atm = atmosphere;
    final topTint = atm == null
        ? AppColors.mist
        : Color.lerp(
            atm.skyColors[1],
            AppColors.white,
            atm.isDark ? 0.86 : 0.74,
          )!;
    final glow = atm == null
        ? AppColors.accentSoft
        : Color.lerp(atm.accent, AppColors.accentSoft, 0.5)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topTint, AppColors.white, AppColors.paper],
          stops: const [0.0, 0.46, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -110,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      glow.withValues(alpha: 0.30),
                      glow.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 120,
            left: -120,
            child: IgnorePointer(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.mist.withValues(alpha: 0.85),
                      AppColors.mist.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
