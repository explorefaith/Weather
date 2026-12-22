import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/temperature.dart';
import '../../core/utils/weather_copy.dart';
import '../../domain/models/place.dart';
import '../../domain/models/weather_report.dart';
import '../../l10n/app_strings.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../shared/app_snack.dart';
import '../shared/circular_glass_button.dart';
import '../shared/paper_background.dart';
import '../shared/pressable.dart';
import '../shared/section_header.dart';
import '../shared/tone.dart';
import '../shared/tone_card.dart';
import '../shared/weather_glyph.dart';

/// Map tab. An honest schematic overview: saved and active places are plotted
/// on a soft latitude / longitude grid with a day-night terminator computed
/// from the current UTC hour. It is not a navigation map and does not pretend
/// to be one.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, required this.onOpenSearch});

  final VoidCallback onOpenSearch;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  Future<void> _selectPlace(Place place) async {
    if (place == ref.read(weatherProvider).place && !place.isDeviceLocation) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final strings = ref.read(stringsProvider);
    await ref.read(weatherProvider.notifier).selectPlace(place);
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          icon: Icons.check_rounded,
          title: strings('toast.locationUpdated'),
          subtitle: localizedPlaceName(place, strings),
        ),
      );
  }

  Future<void> _removePlace(Place place) async {
    await ref.read(weatherProvider.notifier).forgetPlace(place);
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
    final media = MediaQuery.of(context);
    final page = AppSpacing.page(media.size.width);

    final activePlace = weather.place;
    final marked = <Place>[
      activePlace,
      ...settings.savedPlaces.where((p) => p != activePlace),
    ].take(8).toList(growable: false);

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: PaperBackground(
        atmosphere: atmosphere,
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              page,
              10,
              page,
              media.padding.bottom + AppSpacing.xl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings('map.title'),
                                style: AppTypography.screenTitle.copyWith(
                                  color: AppColors.ink,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                strings('map.subtitle'),
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.slate,
                                ),
                                maxLines: 2,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircularGlassButton(
                          icon: Icons.add_location_alt_outlined,
                          semanticLabel: strings('map.addCity'),
                          onTap: widget.onOpenSearch,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Schematic map.
                    ToneCard(
                      padding: const EdgeInsets.all(10),
                      child: _SchematicMap(
                        marked: marked,
                        active: activePlace,
                        strings: strings,
                        utcNow: DateTime.now().toUtc(),
                        onSelect: _selectPlace,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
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
                              strings('map.tapHint'),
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

                    // Active place overview.
                    _OverviewCard(
                      place: activePlace,
                      report: report,
                      atmosphere: atmosphere,
                      strings: strings,
                      unit: settings.unit,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Saved cities.
                    ToneCard(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: strings('map.saved'),
                            fontSize: 17,
                            trailing: Pressable(
                              onTap: widget.onOpenSearch,
                              semanticLabel: strings('map.addCity'),
                              excludeChildSemantics: true,
                              pressedScale: 0.95,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.add_rounded,
                                      size: 16,
                                      color: AppColors.accent,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      strings('map.addCity'),
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (settings.savedPlaces.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                strings('map.noSaved'),
                                style: AppTypography.body.copyWith(
                                  color: AppColors.slate,
                                ),
                              ),
                            )
                          else
                            for (final place in settings.savedPlaces)
                              _SavedRow(
                                place: place,
                                active: place == activePlace,
                                cached: ref
                                    .watch(weatherCacheStoreProvider)
                                    .read(place),
                                strings: strings,
                                onTap: () => _selectPlace(place),
                                onRemove: () => _removePlace(place),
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

// ---------------------------------------------------------------------------
// Schematic map
// ---------------------------------------------------------------------------

Offset projectPlace(Place place, Size size) {
  final x = ((place.longitude + 180) / 360).clamp(0.04, 0.96) * size.width;
  final y = ((84 - place.latitude) / 140).clamp(0.10, 0.92) * size.height;
  return Offset(x, y);
}

class _SchematicMap extends StatelessWidget {
  const _SchematicMap({
    required this.marked,
    required this.active,
    required this.strings,
    required this.utcNow,
    required this.onSelect,
  });

  final List<Place> marked;
  final Place active;
  final AppStrings strings;
  final DateTime utcNow;
  final ValueChanged<Place> onSelect;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.22,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final utcHours =
                utcNow.hour + utcNow.minute / 60 + utcNow.second / 3600;
            final positions = [
              for (final place in marked) projectPlace(place, size),
            ];
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MapPainter(
                      positions: positions,
                      activeIndex: 0,
                      utcHours: utcHours,
                    ),
                  ),
                ),
                // Day / night legend.
                Positioned(
                  left: 10,
                  top: 10,
                  child: _MapLegend(strings: strings),
                ),
                for (var i = marked.length - 1; i >= 0; i--)
                  Positioned(
                    left: positions[i].dx,
                    top: positions[i].dy,
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -1.0),
                      child: _Marker(
                        name: localizedPlaceName(marked[i], strings),
                        active: marked[i] == active,
                        isDevice: marked[i].isDeviceLocation,
                        semanticLabel: marked[i] == active
                            ? '${localizedPlaceName(marked[i], strings)} · ${strings('map.you')}'
                            : localizedPlaceName(marked[i], strings),
                        onTap: marked[i] == active
                            ? null
                            : () => onSelect(marked[i]),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({
    required this.name,
    required this.active,
    required this.isDevice,
    required this.semanticLabel,
    required this.onTap,
  });

  final String name;
  final bool active;
  final bool isDevice;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      constraints: const BoxConstraints(maxWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppColors.accent : AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? AppColors.accent : AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: -3,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDevice ? Icons.my_location_rounded : Icons.place_rounded,
            size: 12,
            color: active ? AppColors.white : AppColors.accent,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.micro.copyWith(
                color: active ? AppColors.white : AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    final pointer = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: active ? AppColors.accent : AppColors.white,
          border: Border.all(color: active ? AppColors.accent : AppColors.line),
        ),
      ),
    );
    final marker = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        pill,
        Transform.translate(offset: const Offset(0, -4), child: pointer),
      ],
    );
    return Semantics(
      button: onTap != null,
      selected: active,
      label: semanticLabel,
      excludeSemantics: true,
      child: onTap == null
          ? marker
          : Pressable(
              onTap: onTap,
              semanticLabel: semanticLabel,
              excludeChildSemantics: true,
              pressedScale: 0.94,
              child: marker,
            ),
    );
  }
}

class _MapLegend extends StatelessWidget {
  const _MapLegend({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    Widget dot(Color color) => Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.white),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dot(const Color(0xFFF6C453)),
          const SizedBox(width: 5),
          Text(
            strings('map.day'),
            style: AppTypography.micro.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          dot(const Color(0xFF3B4C74)),
          const SizedBox(width: 5),
          Text(
            strings('map.night'),
            style: AppTypography.micro.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.positions,
    required this.activeIndex,
    required this.utcHours,
  });

  final List<Offset> positions;
  final int activeIndex;
  final double utcHours;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Soft sky backdrop.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE9F2FF), Color(0xFFF6FAFF), Color(0xFFEEF5FF)],
        ).createShader(rect),
    );

    // Day / night shading from the current UTC hour (approx. subsolar longitude).
    final subLon = ((180 - utcHours * 15 + 540) % 360) - 180;
    final strip = w / 120;
    for (var i = 0; i < 120; i++) {
      final lon = -180 + (i + 0.5) * 3;
      final delta = ((lon - subLon + 540) % 360) - 180;
      final darkness = ((delta.abs() - 84) / 14).clamp(0.0, 1.0);
      if (darkness <= 0) continue;
      canvas.drawRect(
        Rect.fromLTWH(i * strip, 0, strip + 0.6, h),
        Paint()
          ..color = const Color(0xFF1A2A52).withValues(alpha: 0.13 * darkness),
      );
    }
    // Warm sun glow at the subsolar longitude.
    final sunX = ((subLon + 180) / 360) * w;
    canvas.drawCircle(
      Offset(sunX, h * 0.14),
      46,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFFFD97A).withValues(alpha: 0.50),
                const Color(0xFFFFD97A).withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(sunX, h * 0.14), radius: 46),
            ),
    );

    // Latitude / longitude grid.
    final grid = Paint()
      ..color = const Color(0xFFCFDFF5).withValues(alpha: 0.85)
      ..strokeWidth = 1;
    for (var lon = -150; lon <= 150; lon += 30) {
      final x = ((lon + 180) / 360) * w;
      canvas.drawLine(Offset(x, 0), Offset(x, h), grid);
    }
    for (final lat in [60.0, 30.0, 0.0, -30.0, -60.0]) {
      final y = ((84 - lat) / 140) * h;
      final strong = lat == 0;
      canvas.drawLine(
        Offset(0, y),
        Offset(w, y),
        Paint()
          ..color = strong
              ? const Color(0xFFBCD3F2)
              : const Color(0xFFCFDFF5).withValues(alpha: 0.85)
          ..strokeWidth = strong ? 1.4 : 1,
      );
    }

    // Soft halo around markers.
    for (var i = 0; i < positions.length; i++) {
      final p = positions[i];
      final isActive = i == activeIndex;
      final radius = isActive ? 16.0 : 11.0;
      canvas.drawCircle(
        p,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF3978DB).withValues(alpha: isActive ? 0.30 : 0.18),
              const Color(0xFF3978DB).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: p, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.utcHours != utcHours ||
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.positions.length != positions.length;
}

// ---------------------------------------------------------------------------
// Overview and saved rows
// ---------------------------------------------------------------------------

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.place,
    required this.report,
    required this.atmosphere,
    required this.strings,
    required this.unit,
  });

  final Place place;
  final WeatherReport? report;
  final Atmosphere atmosphere;
  final AppStrings strings;
  final TemperatureUnit unit;

  String get _coords {
    final lat = place.latitude;
    final lon = place.longitude;
    final latText = '${lat.abs().toStringAsFixed(2)}°${lat >= 0 ? 'N' : 'S'}';
    final lonText = '${lon.abs().toStringAsFixed(2)}°${lon >= 0 ? 'E' : 'W'}';
    return '$latText, $lonText';
  }

  @override
  Widget build(BuildContext context) {
    final current = report?.current;
    final name = localizedPlaceName(place, strings);
    final subtitle = localizedPlaceSubtitle(place, strings);
    final cachedNote = report != null && report!.place != place
        ? strings('home.offlineCache', {'time': formatClock(report!.fetchedAt)})
        : null;

    return ToneCard(
      child: _OverviewBody(
        place: place,
        name: name,
        subtitle: subtitle,
        coords: _coords,
        current: current,
        strings: strings,
        unit: unit,
        note: cachedNote,
      ),
    );
  }
}

class _OverviewBody extends StatelessWidget {
  const _OverviewBody({
    required this.place,
    required this.name,
    required this.subtitle,
    required this.coords,
    required this.current,
    required this.strings,
    required this.unit,
    required this.note,
  });

  final Place place;
  final String name;
  final String subtitle;
  final String coords;
  final CurrentWeather? current;
  final AppStrings strings;
  final TemperatureUnit unit;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    final c = current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: strings('map.overview'), fontSize: 17),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.mist,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: c == null
                  ? const Icon(
                      Icons.place_rounded,
                      size: 28,
                      color: AppColors.accent,
                    )
                  : WeatherGlyph(
                      condition: c.condition,
                      isDay: c.isDay,
                      size: 42,
                      semanticLabel: conditionLabel(c.condition, strings),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardValue.copyWith(
                      fontSize: 17,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    coords,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                  if (c != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${conditionLabel(c.condition, strings)} · ${formatTemp(c.temperatureC, unit)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.detail.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (c != null) ...[
          const SizedBox(height: AppSpacing.md),
          Divider(color: tone.divider, height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.air_rounded,
                  label: strings('map.wind'),
                  value:
                      '${formatWindSpeed(c.windSpeedKmh, unit)} ${windUnitLabel(unit)}',
                  hint: strings('compass.${compassPoint(c.windDirectionDeg)}'),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  icon: c.isDay
                      ? Icons.wb_sunny_outlined
                      : Icons.nights_stay_outlined,
                  label: strings('map.dayNight'),
                  value: strings(c.isDay ? 'map.day' : 'map.night'),
                  hint: currentPeriodLabel(c, strings),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  icon: Icons.schedule_rounded,
                  label: strings('home.updatedJustNow').split(' ').first,
                  value: formatClock(c.time),
                  hint: strings('details.localTime'),
                ),
              ),
            ],
          ),
        ] else if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: AppTypography.caption.copyWith(color: AppColors.slate),
          ),
        ],
        if (note != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            note!,
            style: AppTypography.micro.copyWith(
              color: AppColors.slate,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  String currentPeriodLabel(CurrentWeather c, AppStrings strings) {
    final hour = c.time.hour;
    if (!c.isDay) return strings('period.night');
    if (hour < 12) return strings('period.morning');
    if (hour < 16) return strings('period.afternoon');
    if (hour < 18) return strings('period.evening');
    return strings('period.sunset');
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
    final tone = ToneScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.accent),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(color: AppColors.slate),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: AppTypography.bodyStrong.copyWith(color: tone.foreground),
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
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({
    required this.place,
    required this.active,
    required this.cached,
    required this.strings,
    required this.onTap,
    required this.onRemove,
  });

  final Place place;
  final bool active;
  final WeatherReport? cached;
  final AppStrings strings;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final name = localizedPlaceName(place, strings);
    final subtitle = localizedPlaceSubtitle(place, strings);
    final condition = cached?.current.condition;
    final removeLabel = '${strings('map.remove')} $name';
    return Semantics(
      container: true,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: subtitle.isEmpty ? name : '$name, $subtitle',
              excludeSemantics: true,
              child: Pressable(
                onTap: onTap,
                pressedScale: 0.98,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 54),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.accentSoft.withValues(alpha: 0.55)
                              : AppColors.paper,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: condition != null
                            ? WeatherGlyph(
                                condition: condition,
                                isDay: cached!.current.isDay,
                                size: 24,
                              )
                            : Icon(
                                place.isDeviceLocation
                                    ? Icons.my_location_rounded
                                    : Icons.place_rounded,
                                size: 17,
                                color: AppColors.accent,
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyStrong.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            if (subtitle.isNotEmpty)
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.slate,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (active)
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: AppColors.accent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: removeLabel,
            excludeSemantics: true,
            child: Pressable(
              onTap: onRemove,
              semanticLabel: removeLabel,
              excludeChildSemantics: true,
              pressedScale: 0.9,
              child: const SizedBox.square(
                dimension: 40,
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.slate,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
