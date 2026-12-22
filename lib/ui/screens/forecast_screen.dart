import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_motion.dart';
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
import '../shared/circular_glass_button.dart';
import '../shared/paper_background.dart';
import '../shared/pressable.dart';
import '../shared/section_header.dart';
import '../shared/shimmer.dart';
import '../shared/status_views.dart';
import '../shared/sub_page_scaffold.dart';
import '../shared/tone_card.dart';
import '../shared/weather_glyph.dart';
import 'home_sections.dart';

/// 7-day forecast. Works as the Forecast tab (`embedded`) and as a pushed page.
/// Tap a day to see its hourly forecast.
class ForecastScreen extends ConsumerStatefulWidget {
  const ForecastScreen({super.key, this.embedded = false, this.onOpenSearch});

  final bool embedded;
  final VoidCallback? onOpenSearch;

  @override
  ConsumerState<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends ConsumerState<ForecastScreen> {
  int _selectedDay = 0;

  void _selectDay(int index) {
    if (index == _selectedDay) return;
    setState(() => _selectedDay = index);
  }

  @override
  Widget build(BuildContext context) {
    final weather = ref.watch(weatherProvider);
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final report = weather.report;
    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);

    final dayCount = report?.daily.length ?? 0;
    final selected = dayCount == 0 ? 0 : _selectedDay.clamp(0, dayCount - 1);

    final Widget body;
    if (report == null && weather.loading) {
      body = _ForecastSkeleton(embedded: widget.embedded);
    } else if (report == null) {
      body = Center(
        child: ToneCard(
          margin: EdgeInsets.symmetric(
            horizontal: AppSpacing.page(MediaQuery.sizeOf(context).width),
          ),
          child: StateMessage(
            icon: Icons.cloud_off_rounded,
            title: strings('err.title'),
            message: strings('err.noDataBody'),
            actionLabel: strings('common.retry'),
            onAction: () => ref.read(weatherProvider.notifier).refresh(),
          ),
        ),
      );
    } else {
      body = _ForecastBody(
        report: report,
        atmosphere: atmosphere,
        strings: strings,
        unit: settings.unit,
        selectedIndex: selected,
        onSelect: _selectDay,
        embedded: widget.embedded,
        onOpenSearch: widget.onOpenSearch,
      );
    }

    if (widget.embedded) {
      return Scaffold(
        backgroundColor: AppColors.paper,
        body: PaperBackground(
          atmosphere: atmosphere,
          child: SafeArea(bottom: false, child: body),
        ),
      );
    }
    return SubPageScaffold(
      title: strings('forecast.title'),
      atmosphere: atmosphere,
      child: body,
    );
  }
}

class _ForecastBody extends StatelessWidget {
  const _ForecastBody({
    required this.report,
    required this.atmosphere,
    required this.strings,
    required this.unit,
    required this.selectedIndex,
    required this.onSelect,
    required this.embedded,
    required this.onOpenSearch,
  });

  final WeatherReport report;
  final Atmosphere atmosphere;
  final AppStrings strings;
  final TemperatureUnit unit;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool embedded;
  final VoidCallback? onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final page = AppSpacing.page(media.size.width);
    final placeName = localizedPlaceName(report.place, strings);
    final subtitle = localizedPlaceSubtitle(report.place, strings);
    final days = report.daily;
    final selectedDay = days.isEmpty ? null : days[selectedIndex];
    final hours = selectedDay == null
        ? const <HourlyForecast>[]
        : report.hoursForDay(selectedDay.date);
    final selectedLabel = selectedDay == null
        ? ''
        : selectedIndex == 0 && isSameDate(selectedDay.date, report.localDate)
        ? strings('forecast.today')
        : '${formatWeekday(selectedDay.date)}, ${formatShortDate(selectedDay.date)}';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        page,
        AppSpacing.xs,
        page,
        media.padding.bottom + AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (embedded)
                            Text(
                              strings('forecast.title'),
                              style: AppTypography.screenTitle.copyWith(
                                color: AppColors.ink,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (embedded) const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  subtitle.isEmpty
                                      ? placeName
                                      : '$placeName, $subtitle',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.slate,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (embedded && onOpenSearch != null) ...[
                      const SizedBox(width: 8),
                      CircularGlassButton(
                        icon: Icons.search_rounded,
                        semanticLabel: strings('home.searchCity'),
                        onTap: onOpenSearch!,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Seven day rows.
              ToneCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: days.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(
                          strings('err.noData'),
                          style: AppTypography.body.copyWith(
                            color: AppColors.slate,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < days.length; i++)
                            _DayRow(
                              day: days[i],
                              label:
                                  i == 0 &&
                                      isSameDate(days[i].date, report.localDate)
                                  ? strings('forecast.today')
                                  : formatWeekday(days[i].date),
                              selected: i == selectedIndex,
                              unit: unit,
                              strings: strings,
                              onTap: () => onSelect(i),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.touch_app_outlined,
                      size: 14,
                      color: AppColors.slate,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        strings('forecast.tapHint'),
                        style: AppTypography.micro.copyWith(
                          color: AppColors.slate,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Hourly forecast of the selected day.
              ToneCard(
                padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: SectionHeader(
                        title: strings('forecast.hourlyFor', {
                          'day': selectedLabel,
                        }),
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (hours.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                        child: Text(
                          strings('forecast.noHourly'),
                          style: AppTypography.body.copyWith(
                            color: AppColors.slate,
                          ),
                        ),
                      )
                    else
                      HourlyStrip(
                        hours: hours,
                        now: report.current.time,
                        unit: unit,
                        strings: strings,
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

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.label,
    required this.selected,
    required this.unit,
    required this.strings,
    required this.onTap,
  });

  final DailyForecast day;
  final String label;
  final bool selected;
  final TemperatureUnit unit;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final condition = day.condition;
    final conditionText = conditionLabel(condition, strings);
    final high = formatTemp(day.maxC, unit);
    final low = formatTemp(day.minC, unit);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label:
          '$label, $conditionText, ${strings('forecast.high')} $high, ${strings('forecast.low')} $low',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.99,
        child: AnimatedContainer(
          duration: reduceMotion ? Duration.zero : AppMotion.micro,
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 54),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.mist
                : AppColors.white.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColors.accentSoft
                  : AppColors.white.withValues(alpha: 0.0),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.bodyStrong.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              WeatherGlyph(condition: condition, isDay: true, size: 28),
              const SizedBox(width: 8),
              Expanded(
                flex: 5,
                child: Text(
                  conditionText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.detail.copyWith(color: AppColors.slate),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    high,
                    maxLines: 1,
                    style: AppTypography.cardValue.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    low,
                    maxLines: 1,
                    style: AppTypography.cardValue.copyWith(
                      color: AppColors.slate,
                      fontWeight: FontWeight.w600,
                    ),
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

class _ForecastSkeleton extends StatelessWidget {
  const _ForecastSkeleton({required this.embedded});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final page = AppSpacing.page(MediaQuery.sizeOf(context).width);
    return Semantics(
      label: 'Loading forecast',
      liveRegion: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            page,
            embedded ? AppSpacing.xs : AppSpacing.sm,
            page,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Shimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (embedded) ...[
                      const SkeletonBox(width: 170, height: 22),
                      const SizedBox(height: 10),
                    ],
                    const SkeletonBox(width: 130, height: 12),
                    const SizedBox(height: AppSpacing.md),
                    ToneCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          for (var i = 0; i < 7; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Row(
                                children: const [
                                  SkeletonBox(width: 44, height: 14),
                                  SizedBox(width: 16),
                                  SkeletonCircle(size: 28),
                                  SizedBox(width: 14),
                                  Expanded(child: SkeletonBox(height: 12)),
                                  SizedBox(width: 16),
                                  SkeletonBox(width: 34, height: 14),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
