import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_radius.dart';
import '../../core/design/app_spacing.dart';
import '../../theme_engine/atmosphere.dart';
import 'glass_surface.dart';
import 'pressable.dart';
import 'tone.dart';

/// Standard content card. Pass an [atmosphere] to frost the card over a
/// weather scene; leave it null for a plain white card on paper backgrounds.
class ToneCard extends StatelessWidget {
  const ToneCard({
    super.key,
    required this.child,
    this.atmosphere,
    this.padding = AppSpacing.cardPadding,
    this.radius = AppRadius.card,
    this.onTap,
    this.semanticLabel,
    this.margin,
    this.color,
    this.blur = 0,
  });

  final Widget child;
  final Atmosphere? atmosphere;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final atm = atmosphere;
    final tone = atm == null ? Tone.paper : Tone.fromAtmosphere(atm);
    final surfaceColor = color ?? tone.surface;
    final borderColor = atm == null
        ? AppColors.line
        : (atm.isDark
              ? AppColors.white.withValues(alpha: 0.22)
              : AppColors.white.withValues(alpha: 0.92));
    final shadowOpacity = atm == null ? 0.06 : (atm.isDark ? 0.10 : 0.05);

    Widget content = ToneScope(
      tone: tone,
      child: GlassSurface(
        radius: radius,
        color: surfaceColor,
        borderColor: borderColor,
        blur: blur,
        padding: padding,
        shadowOpacity: shadowOpacity,
        child: child,
      ),
    );
    if (onTap != null) {
      content = Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        pressedScale: 0.985,
        excludeChildSemantics: semanticLabel != null,
        child: content,
      );
    }
    if (margin != null) content = Padding(padding: margin!, child: content);
    return content;
  }
}
