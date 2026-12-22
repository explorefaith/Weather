import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_radius.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/temperature.dart';
import '../../core/utils/weather_copy.dart';
import '../../domain/models/weather_report.dart';
import '../../l10n/app_strings.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../shared/section_header.dart';
import '../shared/status_views.dart';
import '../shared/sub_page_scaffold.dart';
import '../shared/temperature_display.dart';
import '../shared/tone_card.dart';
import '../shared/weather_glyph.dart';
import 'home_sections.dart';
import 'shell_routes.dart';

/// Detailed conditions for the active place: current weather, full metric
/// grid, sun times and a shortcut to the 7-day forecast.
class WeatherDetailsScreen extends ConsumerWidget {
  const WeatherDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final report = weather.report;
    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);

    final Widget body;
    if (report == null) {
      body = weather.loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            )
          : ToneCard(
              margin: EdgeInsets.all(
                AppSpacing.page(MediaQuery.sizeOf(context).width),
              ),
              child: StateMessage(
                icon: Icons.cloud_off_rounded,
                title: strings('err.title'),
                message: strings('err.noDataBody'),
                actionLabel: strings('common.retry'),
                onAction: () => ref.read(weatherProvider.notifier).refresh(),
              ),
            );
    } else {
      body = _DetailsBody(
        report: report,
        atmosphere: atmosphere,
        strings: strings,
        unit: settings.unit,
      );
    }

    return SubPageScaffold(
      title: strings('details.title'),
      atmosphere: atmosphere,
      child: body,
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({
    required this.report,
    required this.atmosphere,
    required this.strings,
    required this.unit,
  });

  final WeatherReport report;
  final Atmosphere atmosphere;
  final AppStrings strings;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final current = report.current;
    final today = report.today;
    final page = AppSpacing.page(MediaQuery.sizeOf(context).width);
    final placeName = localizedPlaceName(report.place, strings);
    final subtitle = localizedPlaceSubtitle(report.place, strings);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        page,
        AppSpacing.xs,
        page,
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl + 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero card: illustration + temperature.
              ToneCard(
                padding: const EdgeInsets.fromLTRB(16, 18, 20, 18),
                child: _HeroRow(current: current, unit: unit, strings: strings),
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 15,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        subtitle.isEmpty ? placeName : '$placeName, $subtitle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatClock(current.time),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Humidity · Wind · Visibility.
              ToneCard(
                padding: const EdgeInsets.symmetric(
                  vertical: 18,
                  horizontal: 6,
                ),
                child: MetricsRow(
                  current: current,
                  unit: unit,
                  strings: strings,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Extra metrics.
              ToneCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(title: strings('details.more'), fontSize: 17),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columnWidth =
                            (constraints.maxWidth - AppSpacing.sm) / 2;
                        return Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.speed_rounded,
                                label: strings('details.pressure'),
                                value: formatPressure(current.pressureHpa),
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.wb_sunny_outlined,
                                label: strings('details.uv'),
                                value: formatUv(current.uvIndex),
                                hint: strings(uvBandKey(current.uvIndex)),
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.water_drop_outlined,
                                label: strings('details.dewPoint'),
                                value: formatDewPoint(current.dewPointC, unit),
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.air_rounded,
                                label: strings('details.gusts'),
                                value: current.windGustsKmh == null
                                    ? '—'
                                    : '${formatWindSpeed(current.windGustsKmh, unit)} ${windUnitLabel(unit)}',
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.cloud_outlined,
                                label: strings('details.cloudCover'),
                                value: formatPercent(current.cloudCover),
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.grain_rounded,
                                label: strings('details.precipitation'),
                                value: formatPrecip(current.precipitationMm),
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.explore_outlined,
                                label: strings('details.windDirection'),
                                value: strings(
                                  'compass.${compassPoint(current.windDirectionDeg)}',
                                ),
                                hint: current.windDirectionDeg == null
                                    ? null
                                    : '${current.windDirectionDeg!.round()}°',
                              ),
                            ),
                            SizedBox(
                              width: columnWidth,
                              child: _DetailTile(
                                icon: Icons.umbrella_outlined,
                                label: strings('details.rainChance'),
                                value: formatPercent(
                                  today?.precipitationProbabilityMax,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Sun & Moon.
              if (today?.sunrise != null && today?.sunset != null) ...[
                HomeSunMoonCard(report: report, strings: strings),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Shortcut to the 7-day forecast.
              ToneCard(
                onTap: () => ShellRoutes.openForecast(context),
                semanticLabel: '${strings('forecast.title')}, $placeName',
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.mist,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.bar_chart_rounded,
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
                            strings('forecast.title'),
                            style: AppTypography.bodyStrong.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings('forecast.tapHint'),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.slate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: AppColors.slate,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Text(
                  '${strings('about.weatherData')} · ${strings('details.localTime')}: ${report.timezone ?? '—'}',
                  textAlign: TextAlign.center,
                  style: AppTypography.micro.copyWith(
                    color: AppColors.slate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroRow extends StatelessWidget {
  const _HeroRow({
    required this.current,
    required this.unit,
    required this.strings,
  });

  final CurrentWeather current;
  final TemperatureUnit unit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final condition = current.condition;
    final label = conditionLabel(condition, strings);
    return LayoutBuilder(
      builder: (context, constraints) {
        final glyphSize = constraints.maxWidth < 320 ? 88.0 : 112.0;
        final text = Column(
          crossAxisAlignment: constraints.maxWidth < 320
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            TemperatureDisplay(
              celsius: current.temperatureC,
              unit: unit,
              color: AppColors.ink,
              valueStyle: AppTypography.temperatureMedium,
              unitStyle: AppTypography.temperatureUnitMedium,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WeatherGlyph(
                  condition: condition,
                  isDay: current.isDay,
                  size: 22,
                  semanticLabel: label,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              strings('home.feelsLike', {
                't': formatTemp(current.feelsLikeC, unit),
              }),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(color: AppColors.slate),
            ),
          ],
        );
        final illustration = SizedBox(
          width: glyphSize + 12,
          height: glyphSize + 12,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: glyphSize + 12,
                height: glyphSize + 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accentSoft.withValues(alpha: 0.45),
                      AppColors.mist.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              WeatherGlyph(
                condition: condition,
                isDay: current.isDay,
                size: glyphSize,
                semanticLabel: label,
              ),
            ],
          ),
        );
        if (constraints.maxWidth < 300) {
          return Column(
            children: [illustration, const SizedBox(height: 8), text],
          );
        }
        return Row(
          children: [
            illustration,
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: text),
          ],
        );
      },
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(color: AppColors.slate),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: AppTypography.bodyStrong.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.micro.copyWith(
                      color: AppColors.slate,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
