import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide DayPeriod;

import '../../core/design/app_colors.dart';
import '../../core/design/app_motion.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/day_period.dart';
import '../../core/utils/wmo.dart';
import '../../l10n/app_strings.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere.dart';
import '../../theme_engine/atmosphere_resolver.dart';
import '../atmosphere/sky_scene.dart';
import '../shared/logo.dart';
import 'shell_routes.dart';

/// Opening screen: logo, drifting clouds, a soft loading indicator, then a
/// smooth fade-and-scale hand-over to the permission screen or the shell.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static final Atmosphere _splashAtmosphere = AtmosphereResolver.soften(
    AtmosphereResolver.resolve(
      condition: WeatherCondition.partlyCloudy,
      period: DayPeriod.morning,
      precipitationIntensity: 0,
    ),
  );

  late final AnimationController _intro;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    Future<void>.microtask(_start);
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    // Make sure the weather controller starts loading right away.
    ref.read(weatherProvider);
    final minimumShow = Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );
    // Wait for the first weather request, but never longer than ~4.8 seconds.
    for (var i = 0; i < 80; i++) {
      if (!mounted || !ref.read(weatherProvider).loading) break;
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
    await minimumShow;
    if (!mounted || _navigated) return;
    _navigated = true;
    final settings = ref.read(settingsProvider);
    final target = settings.onboardingDone
        ? AppRoutes.shell
        : AppRoutes.permission;
    await ShellRoutes.replaceNamed<void, void>(context, target);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        ref.watch(settingsProvider.select((s) => s.reduceMotion));
    final introCurve = CurvedAnimation(
      parent: _intro,
      curve: AppMotion.emphasized,
    );

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SkyScene(
            atmosphere: _splashAtmosphere,
            animate: !reduceMotion,
            bottomFade: 0.72,
            fadeColor: AppColors.white,
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _intro,
                    curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
                  ),
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.92,
                      end: 1.0,
                    ).animate(introCurve),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLogo(size: 136),
                        const SizedBox(height: AppSpacing.md),
                        BrandWordmark(
                          fontSize: 48,
                          tagline: strings('app.tagline'),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 4),
                const _LoadingBar(),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings('splash.loading'),
                  style: AppTypography.caption.copyWith(color: AppColors.slate),
                ),
                const SizedBox(height: AppSpacing.x3l),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Elegant indeterminate bar: a soft blue segment gliding on a white track.
class _LoadingBar extends StatefulWidget {
  const _LoadingBar();

  @override
  State<_LoadingBar> createState() => _LoadingBarState();
}

class _LoadingBarState extends State<_LoadingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const trackWidth = 132.0;
    const barWidth = 46.0;
    final bar = Container(
      width: barWidth,
      height: 5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: const LinearGradient(
          colors: [AppColors.accentSoft, AppColors.accent],
        ),
      ),
    );
    return Semantics(
      label: context.s('splash.loading'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          width: trackWidth,
          height: 5,
          child: ColoredBox(
            color: AppColors.white.withValues(alpha: 0.82),
            child: reduceMotion
                ? Center(child: bar)
                : AnimatedBuilder(
                    animation: _controller,
                    child: bar,
                    builder: (context, child) {
                      final eased = Curves.easeInOutCubic.transform(
                        _controller.value,
                      );
                      final left = eased * (trackWidth - barWidth);
                      return Stack(
                        children: [
                          Positioned(
                            left: math.max(0, left),
                            top: 0,
                            child: child!,
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
