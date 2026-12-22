import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/system_ui.dart';
import '../../core/utils/weather_alerts.dart';
import '../../l10n/app_strings.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../atmosphere/sky_scene.dart';
import '../shared/circular_glass_button.dart';
import '../shared/pressable.dart';
import 'home_sections.dart';

/// Home tab: live weather hero over the dynamic sky, metrics, contextual
/// message, hourly strip and sun info. Pull down to refresh.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenSearch,
    required this.onOpenDetails,
    required this.onSelectTab,
  });

  final VoidCallback onOpenSearch;
  final VoidCallback onOpenDetails;
  final ValueChanged<int> onSelectTab;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Pause the scene animations once the hero has scrolled away.
  static const double _scenePauseOffset = 620;

  final ScrollController _scrollController = ScrollController();
  bool _sceneActive = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final active =
        !_scrollController.hasClients ||
        _scrollController.offset < _scenePauseOffset;
    if (active != _sceneActive && mounted) {
      setState(() => _sceneActive = active);
    }
  }

  @override
  Widget build(BuildContext context) {
    final weather = ref.watch(weatherProvider);
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final report = weather.report;
    final media = MediaQuery.of(context);
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) || settings.reduceMotion;

    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);

    final bottomInset = media.padding.bottom;
    final pagePadding = AppSpacing.page(media.size.width);
    final heroGap = (media.size.height * 0.125).clamp(44.0, 120.0).toDouble();
    final placeName = localizedPlaceName(weather.place, strings);

    final Widget body;
    if (report == null && weather.loading) {
      body = HomeSkeleton(atmosphere: atmosphere, heroGap: heroGap);
    } else if (report == null) {
      final error = weather.error;
      body = HomeErrorCard(
        atmosphere: atmosphere,
        title: error == null ? strings('err.title') : strings(error.titleKey),
        message: error == null
            ? strings('err.noDataBody')
            : strings(error.bodyKey),
        retryLabel: strings('common.retry'),
        onRetry: () => ref.read(weatherProvider.notifier).refresh(),
      );
    } else {
      final current = report.current;
      final alert = settings.alertsEnabled ? deriveWeatherAlert(report) : null;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: heroGap),
          HomeHero(
            atmosphere: atmosphere,
            current: current,
            unit: settings.unit,
            strings: strings,
          ),
          const SizedBox(height: AppSpacing.xl),
          HomeMetricsCard(
            atmosphere: atmosphere,
            current: current,
            unit: settings.unit,
            strings: strings,
            onTap: widget.onOpenDetails,
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          if (alert != null) ...[
            HomeAlertCard(
              atmosphere: atmosphere,
              alert: alert,
              strings: strings,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          HomeMessageCard(
            atmosphere: atmosphere,
            condition: current.condition,
            isDay: current.isDay,
            strings: strings,
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          HomeHourlyCard(
            atmosphere: atmosphere,
            report: report,
            unit: settings.unit,
            strings: strings,
          ),
          if (report.today?.sunrise != null &&
              report.today?.sunset != null) ...[
            const SizedBox(height: AppSpacing.sectionGap),
            HomeSunMoonCard(
              atmosphere: atmosphere,
              report: report,
              strings: strings,
            ),
          ],
          if (weather.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            HomeStaleNotice(
              atmosphere: atmosphere,
              report: report,
              strings: strings,
              onRetry: () => ref.read(weatherProvider.notifier).refresh(),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          HomeUpdatedLabel(
            report: report,
            strings: strings,
            color: atmosphere.heroForegroundSoft,
          ),
        ],
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlayFor(atmosphere),
      child: Scaffold(
        backgroundColor: atmosphere.skyColors.last,
        body: Stack(
          children: [
            Positioned.fill(
              child: SkyScene(
                atmosphere: atmosphere,
                animate: _sceneActive && !reduceMotion,
                bottomFade: 0.14,
                fadeColor: AppColors.paper,
              ),
            ),
            SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: () => ref.read(weatherProvider.notifier).refresh(),
                color: AppColors.accent,
                backgroundColor: AppColors.white,
                edgeOffset: media.padding.top + 6,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontal = constraints.maxWidth >= 700
                        ? 28.0
                        : pagePadding;
                    return SingleChildScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        10,
                        horizontal,
                        bottomInset + 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _HomeHeader(
                                atmosphere: atmosphere,
                                placeName: placeName,
                                strings: strings,
                                onOpenSearch: widget.onOpenSearch,
                                onOpenSettings: () => widget.onSelectTab(3),
                              ),
                              if (weather.needsLocationHint &&
                                  settings.manualPlace == null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.md,
                                  ),
                                  child: LocationHintPill(
                                    atmosphere: atmosphere,
                                    message: strings(
                                      'home.defaultLocationNote',
                                      {'city': placeName},
                                    ),
                                    onTap: widget.onOpenSearch,
                                  ),
                                ),
                              body,
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.atmosphere,
    required this.placeName,
    required this.strings,
    required this.onOpenSearch,
    required this.onOpenSettings,
  });

  final Atmosphere atmosphere;
  final String placeName;
  final AppStrings strings;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final foreground = atmosphere.heroForeground;
    final soft = atmosphere.heroForegroundSoft;
    return Row(
      children: [
        CircularGlassButton(
          icon: Icons.search_rounded,
          semanticLabel: strings('home.searchCity'),
          atmosphere: atmosphere,
          onTap: onOpenSearch,
        ),
        Expanded(
          child: Pressable(
            onTap: onOpenSearch,
            semanticLabel: '${strings('home.selectLocation')}: $placeName',
            excludeChildSemantics: true,
            pressedScale: 0.97,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_rounded, size: 16, color: soft),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        placeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardValue.copyWith(
                          fontSize: 15,
                          color: foreground,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 19,
                      color: foreground,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        CircularGlassButton(
          icon: Icons.settings_outlined,
          semanticLabel: strings('home.openSettings'),
          atmosphere: atmosphere,
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}
