import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_radius.dart';

/// Rounded translucent surface with an optional backdrop blur and soft shadow.
/// Keep [blur] at 0 for large scrolling cards; use 14–26 for floating chrome.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = AppRadius.card,
    this.color = AppColors.white,
    this.borderColor,
    this.borderWidth = 1,
    this.blur = 0,
    this.padding,
    this.shadowOpacity = 0.07,
    this.shadowBlur = 26,
    this.shadowOffset = const Offset(0, 12),
    this.shadowSpread = -6,
    this.showShadow = true,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final double radius;
  final Color color;
  final Color? borderColor;
  final double borderWidth;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final double shadowOpacity;
  final double shadowBlur;
  final Offset shadowOffset;
  final double shadowSpread;
  final bool showShadow;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    Widget content = child;
    if (padding != null) content = Padding(padding: padding!, child: content);
    if (blur > 0) {
      content = ClipRRect(
        borderRadius: borderRadius,
        clipBehavior: clipBehavior,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: content,
        ),
      );
    }
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: borderWidth),
      ),
      child: content,
    );
    if (!showShadow) return surface;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: shadowOpacity),
            blurRadius: shadowBlur,
            offset: shadowOffset,
            spreadRadius: shadowSpread,
          ),
        ],
      ),
      child: surface,
    );
  }
}
