import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../theme_engine/atmosphere.dart';
import 'glass_surface.dart';
import 'pressable.dart';

/// Circular lightly blurred button used for back, search and settings actions.
/// Pass an [atmosphere] when the button floats over a weather scene.
class CircularGlassButton extends StatelessWidget {
  const CircularGlassButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.atmosphere,
    this.size = 44,
    this.iconSize = 20,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final Atmosphere? atmosphere;
  final double size;
  final double iconSize;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final atm = atmosphere;
    final overScene = atm != null;
    final background = overScene
        ? (atm.isDark
              ? AppColors.white.withValues(alpha: 0.20)
              : AppColors.white.withValues(alpha: 0.88))
        : AppColors.white;
    final foreground =
        iconColor ?? (overScene ? atm.heroForeground : AppColors.ink);
    final border = overScene
        ? (atm.isDark
              ? AppColors.white.withValues(alpha: 0.26)
              : AppColors.white)
        : AppColors.line;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        pressedScale: 0.92,
        excludeChildSemantics: true,
        child: SizedBox.square(
          dimension: size,
          child: GlassSurface(
            radius: size / 2,
            color: background,
            borderColor: border,
            blur: 16,
            shadowOpacity: overScene && atm.isDark ? 0.18 : 0.08,
            shadowBlur: 18,
            shadowOffset: const Offset(0, 6),
            shadowSpread: -4,
            child: Center(
              child: Icon(icon, size: iconSize, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
