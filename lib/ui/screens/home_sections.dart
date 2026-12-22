import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/temperature.dart';
import '../../core/utils/weather_alerts.dart';
import '../../core/utils/weather_copy.dart';
import '../../core/utils/wmo.dart';
import '../../domain/models/weather_report.dart';
import '../../l10n/app_strings.dart';
import '../../theme_engine/atmosphere.dart';
import '../shared/section_header.dart';
import '../shared/shimmer.dart';
import '../shared/status_views.dart';
import '../shared/temperature_display.dart';
import '../shared/tone.dart';
import '../shared/tone_card.dart';
import '../shared/weather_glyph.dart';

/// Temperature, condition label and "feels like" line on the weather scene.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.atmosphere,
    required this.current,
    required this.unit,
    required this.strings,
  });

  final Atmosphere atmosphere;
  final CurrentWeather current;
  final TemperatureUnit unit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final foreground = atmosphere.heroForeground;
    final soft = atmosphere.heroForegroundSoft;
    final condition = current.condition;
    final label = conditionLabel(condition, strings);
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final valueSize = narrow ? 56.0 : 66.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: 0.95,
          colors: [
            const Color(0xFF0A1630)
                .withValues(alpha: atmosphere.isDark ? 0.30 : 0.0),
            const Color(0xFF0A1630).withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Column(
        children: [
          TemperatureDisplay(
            celsius: current.temperatureC,
            unit: unit,
            color: foreground,
            valueStyle: AppTypography.temperature.copyWith(fontSize: valueSize),
            unitStyle: AppTypography.temperatureUnit.copyWith(
              fontSize: valueSize * 0.45,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WeatherGlyph(
                condition: condition,
                isDay: current.isDay,
                size: 26,
                semanticLabel: label,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.conditionTitle.copyWith(
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            strings('home.feelsLike', {
              't': formatTemp(current.feelsLikeC, unit),
            }),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(color: soft),
          ),
        ],
      ),
    );
  }
}

/// Humidity · Wind · Visibility in three equal columns.
class HomeMetricsCard extends StatelessWidget {
  const HomeMetricsCard({
    super.key,
    required this.atmosphere,
    required this.current,
    required this.unit,
    required this.strings,
    required this.onTap,
  });

  final Atmosphere atmosphere;
  final CurrentWeather current;
  final TemperatureUnit unit;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ToneCard(
      atmosphere: atmosphere,
      onTap: onTap,
      semanticLabel: strings('details.title'),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      child: MetricsRow(current: current, unit: unit, strings: strings),
    );
  }
}

/// Three equal metric columns (Humidity · Wind · Visibility). Works inside any
/// [ToneScope] card, including plain paper cards.
class MetricsRow extends StatelessWidget {
  const MetricsRow({
    super.key,
    required this.current,
    required this.unit,
    required this.strings,
  });

  final CurrentWeather current;
  final TemperatureUnit unit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: MetricTile(
              icon: Icons.water_drop_outlined,
              value: formatPercent(current.humidity),
              label: strings('home.humidity'),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: tone.divider,
            indent: 4,
            endIndent: 4,
          ),
          Expanded(
            child: MetricTile(
              icon: Icons.air_rounded,
              value:
                  '${formatWindSpeed(current.windSpeedKmh, unit)} ${windUnitLabel(unit)}',
              label: strings('home.wind'),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: tone.divider,
            indent: 4,
            endIndent: 4,
          ),
          Expanded(
            child: MetricTile(
              icon: Icons.visibility_outlined,
              value: formatVisibility(current.visibilityMeters),
              label: strings('home.visibility'),
            ),
          ),
        ],
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: tone.accent),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.cardValue.copyWith(color: tone.foreground),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(color: tone.soft),
          ),
        ],
      ),
    );
  }
}

/// Contextual suggestion (umbrella, sunscreen, warm clothes…).
class HomeMessageCard extends StatelessWidget {
  const HomeMessageCard({
    super.key,
    required this.atmosphere,
    required this.condition,
    required this.isDay,
    required this.strings,
  });

  final Atmosphere atmosphere;
  final WeatherCondition condition;
  final bool isDay;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return ToneCard(
      atmosphere: atmosphere,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: _MessageRow(condition: condition, isDay: isDay, strings: strings),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.condition,
    required this.isDay,
    required this.strings,
  });

  final WeatherCondition condition;
  final bool isDay;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    return Row(
      children: [
        WeatherGlyph(condition: condition, isDay: isDay, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            conditionMessage(condition, isDay: isDay, strings: strings),
            style: AppTypography.body.copyWith(color: tone.foreground),
          ),
        ),
      ],
    );
  }
}

/// In-app heads-up derived from today's forecast (when alerts are enabled).
class HomeAlertCard extends StatelessWidget {
  const HomeAlertCard({
    super.key,
    required this.atmosphere,
    required this.alert,
    required this.strings,
  });

  final Atmosphere atmosphere;
  final WeatherAlert alert;
  final AppStrings strings;

  IconData get _icon => switch (alert.kind) {
    WeatherAlertKind.storm => Icons.bolt_rounded,
    WeatherAlertKind.snow => Icons.ac_unit_rounded,
    WeatherAlertKind.heat => Icons.wb_sunny_outlined,
    WeatherAlertKind.fog => Icons.visibility_off_outlined,
    WeatherAlertKind.rain => Icons.umbrella_outlined,
    WeatherAlertKind.air => Icons.notifications_active_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return ToneCard(
      atmosphere: atmosphere,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: _AlertRow(
        icon: _icon,
        title: strings(alert.titleKey),
        body: strings(alert.bodyKey, alertParams(alert, strings)),
        label: strings('home.alerts'),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.label,
  });

  final IconData icon;
  final String title;
  final String body;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    return Semantics(
      container: true,
      label: '$label: $title. $body',
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tone.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: tone.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyStrong.copyWith(
                    color: tone.foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: AppTypography.caption.copyWith(
                    color: tone.soft,
                    height: 1.4,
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

/// Horizontal strip of the next hours.
class HomeHourlyCard extends StatelessWidget {
  const HomeHourlyCard({
    super.key,
    required this.atmosphere,
    required this.report,
    required this.unit,
    required this.strings,
  });

  final Atmosphere atmosphere;
  final WeatherReport report;
  final TemperatureUnit unit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final hours = report.upcomingHours(count: 8);
    return ToneCard(
      atmosphere: atmosphere,
      padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: SectionHeader(title: strings('home.hourly')),
          ),
          const SizedBox(height: 12),
          HourlyStrip(
            hours: hours,
            now: report.current.time,
            unit: unit,
            strings: strings,
          ),
        ],
      ),
    );
  }
}

/// Horizontally scrolling hour tiles. Reused by Home and the Forecast screen.
class HourlyStrip extends StatelessWidget {
  const HourlyStrip({
    super.key,
    required this.hours,
    required this.now,
    required this.unit,
    required this.strings,
  });

  final List<HourlyForecast> hours;
  final DateTime now;
  final TemperatureUnit unit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          for (final hour in hours)
            _HourTile(
              hour: hour,
              isNow: isSameHour(hour.time, now),
              unit: unit,
              strings: strings,
            ),
        ],
      ),
    );
  }
}

class _HourTile extends StatelessWidget {
  const _HourTile({
    required this.hour,
    required this.isNow,
    required this.unit,
    required this.strings,
  });

  final HourlyForecast hour;
  final bool isNow;
  final TemperatureUnit unit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    final label = isNow ? strings('home.now') : formatHourLabel(hour.time);
    final conditionLabelText = conditionLabel(hour.condition, strings);
    final tempText = formatTemp(hour.temperatureC, unit);
    final background = isNow
        ? (tone.isDark
              ? AppColors.white.withValues(alpha: 0.18)
              : AppColors.accentSoft.withValues(alpha: 0.40))
        : (tone.isDark
              ? AppColors.white.withValues(alpha: 0.08)
              : AppColors.mist.withValues(alpha: 0.55));
    return Semantics(
      container: true,
      label: '$label, $conditionLabelText, $tempText',
      excludeSemantics: true,
      child: Container(
        width: 64,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: tone.foreground,
                fontWeight: isNow ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            WeatherGlyph(
              condition: hour.condition,
              isDay: hour.isDay,
              size: 28,
            ),
            const SizedBox(height: 6),
            Text(
              formatTempValue(hour.temperatureC, unit),
              maxLines: 1,
              style: AppTypography.cardValue.copyWith(color: tone.foreground),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sunrise, daylight arc and sunset.
class HomeSunMoonCard extends StatelessWidget {
  const HomeSunMoonCard({
    super.key,
    this.atmosphere,
    required this.report,
    required this.strings,
  });

  final Atmosphere? atmosphere;
  final WeatherReport report;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final today = report.today;
    final sunrise = today?.sunrise;
    final sunset = today?.sunset;
    if (today == null || sunrise == null || sunset == null) {
      return const SizedBox.shrink();
    }
    return ToneCard(
      atmosphere: atmosphere,
      child: _SunMoonBody(
        report: report,
        sunrise: sunrise,
        sunset: sunset,
        strings: strings,
      ),
    );
  }
}

class _SunMoonBody extends StatelessWidget {
  const _SunMoonBody({
    required this.report,
    required this.sunrise,
    required this.sunset,
    required this.strings,
  });

  final WeatherReport report;
  final DateTime sunrise;
  final DateTime sunset;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    final now = report.current.time;
    final total = sunset.difference(sunrise).inMinutes;
    final elapsed = now.difference(sunrise).inMinutes;
    final isDaytime = elapsed >= 0 && elapsed <= total && total > 0;
    final progress = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    final activeColor = tone.isDark ? AppColors.sun : const Color(0xFFF0A93A);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.wb_twilight_rounded, size: 19, color: tone.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                strings('home.sunMoon'),
                style: AppTypography.sectionTitle.copyWith(
                  color: tone.foreground,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _SunTime(
                icon: Icons.wb_sunny_outlined,
                label: strings('home.sunrise'),
                value: formatClock(sunrise),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: 86,
                height: 44,
                child: CustomPaint(
                  painter: _SunArcPainter(
                    progress: isDaytime ? progress : 0,
                    track: tone.divider,
                    active: activeColor,
                    knob: AppColors.white,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _SunTime(
                icon: Icons.nights_stay_outlined,
                label: strings('home.sunset'),
                value: formatClock(sunset),
                alignEnd: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            '${strings('home.daylight')} · ${formatDaylight(sunrise, sunset)}',
            style: AppTypography.caption.copyWith(color: tone.soft),
          ),
        ),
      ],
    );
  }
}

class _SunTime extends StatelessWidget {
  const _SunTime({
    required this.icon,
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: tone.accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: AppTypography.caption.copyWith(color: tone.soft),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            style: AppTypography.cardValue.copyWith(color: tone.foreground),
          ),
        ),
      ],
    );
  }
}

class _SunArcPainter extends CustomPainter {
  const _SunArcPainter({
    required this.progress,
    required this.track,
    required this.active,
    required this.knob,
  });

  final double progress;
  final Color track;
  final Color active;
  final Color knob;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      4,
      size.height * 0.35,
      size.width - 8,
      (size.height - 8) * 1.7,
    );
    final center = Offset(rect.center.dx, rect.center.dy + rect.height * 0.12);
    final radius = rect.width / 2;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(arcRect, math.pi, math.pi, false, trackPaint);

    if (progress > 0) {
      final activePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = active;
      canvas.drawArc(arcRect, math.pi, math.pi * progress, false, activePaint);
      final angle = math.pi + math.pi * progress;
      final dot = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawCircle(dot, 4.6, Paint()..color = knob);
      canvas.drawCircle(
        dot,
        4.6,
        Paint()
          ..color = active
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.track != track ||
      oldDelegate.active != active;
}

/// `Updated 5 min ago` line.
class HomeUpdatedLabel extends StatelessWidget {
  const HomeUpdatedLabel({
    super.key,
    required this.report,
    required this.strings,
    required this.color,
  });

  final WeatherReport report;
  final AppStrings strings;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final diff = DateTime.now().difference(report.fetchedAt);
    final String text;
    if (diff.inMinutes < 1) {
      text = strings('home.updatedJustNow');
    } else if (diff.inMinutes < 60) {
      text = strings('home.updatedMinutes', {'n': '${diff.inMinutes}'});
    } else {
      text = strings('home.updatedHours', {
        'n': '${math.max(1, diff.inHours)}',
      });
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.schedule_rounded, size: 14, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Banner shown when a refresh failed but cached data is on screen.
class HomeStaleNotice extends StatelessWidget {
  const HomeStaleNotice({
    super.key,
    required this.atmosphere,
    required this.report,
    required this.strings,
    required this.onRetry,
  });

  final Atmosphere atmosphere;
  final WeatherReport report;
  final AppStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ToneCard(
      atmosphere: atmosphere,
      onTap: onRetry,
      semanticLabel:
          '${strings('home.offlineCache', {'time': formatClock(report.fetchedAt)})}. ${strings('common.retry')}',
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: _StaleRow(report: report, strings: strings),
    );
  }
}

class _StaleRow extends StatelessWidget {
  const _StaleRow({required this.report, required this.strings});

  final WeatherReport report;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    return Row(
      children: [
        Icon(Icons.cloud_off_rounded, size: 18, color: tone.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            strings('home.offlineCache', {
              'time': formatClock(report.fetchedAt),
            }),
            style: AppTypography.caption.copyWith(
              color: tone.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(Icons.refresh_rounded, size: 18, color: tone.accent),
      ],
    );
  }
}

/// Loading placeholder shown while the first report is on its way.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({
    super.key,
    required this.atmosphere,
    required this.heroGap,
  });

  final Atmosphere atmosphere;
  final double heroGap;

  @override
  Widget build(BuildContext context) {
    Widget metric() => Expanded(
      child: Column(
        children: const [
          SkeletonBox(width: 22, height: 22, radius: 11),
          SizedBox(height: 10),
          SkeletonBox(width: 48, height: 16),
          SizedBox(height: 8),
          SkeletonBox(width: 56, height: 11),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: heroGap),
      child: Semantics(
        label: 'Loading weather',
        liveRegion: true,
        child: ExcludeSemantics(
          child: Shimmer(
            child: Column(
              children: [
                const SkeletonBox(width: 156, height: 64, radius: 20),
                const SizedBox(height: 14),
                const SkeletonBox(width: 112, height: 20),
                const SizedBox(height: 10),
                const SkeletonBox(width: 140, height: 14),
                const SizedBox(height: AppSpacing.xl),
                ToneCard(
                  atmosphere: atmosphere,
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 12,
                  ),
                  child: Row(children: [metric(), metric(), metric()]),
                ),
                const SizedBox(height: AppSpacing.md),
                ToneCard(
                  atmosphere: atmosphere,
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: const [
                      SkeletonBox(width: 26, height: 26, radius: 13),
                      SizedBox(width: 12),
                      Expanded(child: SkeletonBox(height: 14)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ToneCard(
                  atmosphere: atmosphere,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SkeletonBox(width: 120, height: 18),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          for (var i = 0; i < 5; i++)
                            Expanded(
                              child: Column(
                                children: const [
                                  SkeletonBox(
                                    width: 26,
                                    height: 26,
                                    radius: 13,
                                  ),
                                  SizedBox(height: 10),
                                  SkeletonBox(width: 30, height: 14),
                                ],
                              ),
                            ),
                        ],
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

/// Blocking error card shown when there is no data at all.
class HomeErrorCard extends StatelessWidget {
  const HomeErrorCard({
    super.key,
    required this.atmosphere,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final Atmosphere atmosphere;
  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: ToneCard(
        atmosphere: atmosphere,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: StateMessage(
          icon: Icons.cloud_off_rounded,
          title: title,
          message: message,
          actionLabel: retryLabel,
          onAction: onRetry,
        ),
      ),
    );
  }
}

/// Small glass hint used when the app falls back to the default city.
class LocationHintPill extends StatelessWidget {
  const LocationHintPill({
    super.key,
    required this.atmosphere,
    required this.message,
    required this.onTap,
  });

  final Atmosphere atmosphere;
  final String message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ToneScope(
      tone: Tone.fromAtmosphere(atmosphere),
      child: Align(
        alignment: Alignment.center,
        child: NoticePill(
          icon: Icons.location_off_rounded,
          message: message,
          onTap: onTap,
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: atmosphere.cardForegroundSoft,
          ),
        ),
      ),
    );
  }
}
