import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_radius.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/temperature.dart';
import '../../core/utils/weather_copy.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/weather_report.dart';
import '../../l10n/app_strings.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../atmosphere/sky_scene.dart';
import '../shared/soft_switch.dart';
import '../shared/sub_page_scaffold.dart';
import '../shared/temperature_display.dart';
import '../shared/tone_card.dart';
import '../shared/weather_glyph.dart';

/// Appearance options: weather-responsive scene or the always-light look, plus
/// the reduced-motion accessibility switch. The preview updates live.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final weather = ref.watch(weatherProvider);
    final report = weather.report;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) || settings.reduceMotion;

    final previewAtmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);

    final controller = ref.read(settingsProvider.notifier);

    return SubPageScaffold(
      title: strings('appearance.title'),
      atmosphere: previewAtmosphere,
      child: SingleChildScrollView(
        padding: subPagePadding(context, extraBottom: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 6, bottom: 8),
                  child: Text(
                    strings('appearance.preview').toUpperCase(),
                    style: AppTypography.micro.copyWith(
                      color: AppColors.slate,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                _LivePreview(
                  atmosphere: previewAtmosphere,
                  report: report,
                  unit: settings.unit,
                  strings: strings,
                  placeName: localizedPlaceName(weather.place, strings),
                  animate: !reduceMotion,
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.only(left: 6, bottom: 8),
                  child: Text(
                    strings('appearance.groupScene').toUpperCase(),
                    style: AppTypography.micro.copyWith(
                      color: AppColors.slate,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                for (final mode in DisplayMode.values) ...[
                  _ModeOption(
                    mode: mode,
                    selected: settings.displayMode == mode,
                    strings: strings,
                    onTap: () => controller.setDisplayMode(mode),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.only(left: 6, bottom: 8),
                  child: Text(
                    strings('appearance.groupMotion').toUpperCase(),
                    style: AppTypography.micro.copyWith(
                      color: AppColors.slate,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                ToneCard(
                  padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.motion_photos_off_outlined,
                          size: 20,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings('appearance.motion'),
                              style: AppTypography.bodyStrong.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              strings('appearance.motionBody'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.slate,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SoftSwitch(
                        value: settings.reduceMotion,
                        label: strings('appearance.motion'),
                        onChanged: controller.setReduceMotion,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LivePreview extends StatelessWidget {
  const _LivePreview({
    required this.atmosphere,
    required this.report,
    required this.unit,
    required this.strings,
    required this.placeName,
    required this.animate,
  });

  final Atmosphere atmosphere;
  final WeatherReport? report;
  final TemperatureUnit unit;
  final AppStrings strings;
  final String placeName;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final current = report?.current;
    final foreground = atmosphere.heroForeground;
    final soft = atmosphere.heroForegroundSoft;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.10),
            blurRadius: 26,
            offset: const Offset(0, 12),
            spreadRadius: -8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: SizedBox(
          height: 216,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SkyScene(
                atmosphere: atmosphere,
                animate: animate,
                bottomFade: 0.10,
                fadeColor: AppColors.paper,
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded, size: 15, color: soft),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            placeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (current != null) ...[
                      TemperatureDisplay(
                        celsius: current.temperatureC,
                        unit: unit,
                        color: foreground,
                        valueStyle: AppTypography.temperatureMedium.copyWith(
                          fontSize: 48,
                        ),
                        unitStyle: AppTypography.temperatureUnit.copyWith(
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          WeatherGlyph(
                            condition: current.condition,
                            isDay: current.isDay,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${conditionLabel(current.condition, strings)} · ${strings('home.feelsLike', {'t': formatTemp(current.feelsLikeC, unit)})}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: soft,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else
                      Text(
                        strings('err.noData'),
                        style: AppTypography.detail.copyWith(color: soft),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.mode,
    required this.selected,
    required this.strings,
    required this.onTap,
  });

  final DisplayMode mode;
  final bool selected;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = strings(mode.labelKey);
    final body = strings('${mode.labelKey}Body');
    final icon = mode == DisplayMode.weatherResponsive
        ? Icons.brightness_auto_rounded
        : Icons.light_mode_outlined;
    return ToneCard(
      onTap: onTap,
      semanticLabel:
          '$title, ${strings(selected ? 'common.on' : 'common.off')}. $body',
      padding: const EdgeInsets.all(14),
      color: selected ? const Color(0xFFF3F8FF) : null,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.accentSoft.withValues(alpha: 0.55)
                  : AppColors.paper,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 21,
              color: selected ? AppColors.accent : AppColors.slate,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyStrong.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.slate,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 22,
            color: selected ? AppColors.accent : AppColors.slate,
          ),
        ],
      ),
    );
  }
}
