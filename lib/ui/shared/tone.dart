import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../theme_engine/atmosphere.dart';

/// Colours for content inside a card. Either the calm paper tone or the
/// frosted tone that sits over a weather scene.
@immutable
class Tone {
  const Tone({
    required this.foreground,
    required this.soft,
    required this.divider,
    required this.accent,
    required this.surface,
    required this.surfaceStrong,
    required this.isDark,
  });

  final Color foreground;
  final Color soft;
  final Color divider;
  final Color accent;
  final Color surface;
  final Color surfaceStrong;
  final bool isDark;

  static const Tone paper = Tone(
    foreground: AppColors.ink,
    soft: AppColors.slate,
    divider: AppColors.line,
    accent: AppColors.accent,
    surface: AppColors.white,
    surfaceStrong: AppColors.mist,
    isDark: false,
  );

  factory Tone.fromAtmosphere(Atmosphere atmosphere) => Tone(
    foreground: atmosphere.cardForeground,
    soft: atmosphere.cardForegroundSoft,
    divider: atmosphere.isDark
        ? AppColors.white.withValues(alpha: 0.18)
        : AppColors.ink.withValues(alpha: 0.06),
    accent: atmosphere.sceneAccent,
    surface: atmosphere.surface,
    surfaceStrong: atmosphere.surfaceStrong,
    isDark: atmosphere.isDark,
  );

  @override
  bool operator ==(Object other) =>
      other is Tone &&
      other.foreground == foreground &&
      other.soft == soft &&
      other.divider == divider &&
      other.accent == accent &&
      other.surface == surface &&
      other.isDark == isDark;

  @override
  int get hashCode =>
      Object.hash(foreground, soft, divider, accent, surface, isDark);
}

/// Makes the active [Tone] available to descendants.
class ToneScope extends InheritedWidget {
  const ToneScope({super.key, required this.tone, required super.child});

  final Tone tone;

  static Tone of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ToneScope>()?.tone ??
      Tone.paper;

  @override
  bool updateShouldNotify(ToneScope oldWidget) => oldWidget.tone != tone;
}
