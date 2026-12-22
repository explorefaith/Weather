import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide DayPeriod;

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/day_period.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/wmo.dart';
import '../../services/location_service.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere.dart';
import '../../theme_engine/atmosphere_resolver.dart';
import '../atmosphere/sky_scene.dart';
import '../shared/buttons.dart';
import 'shell_routes.dart';

/// First-launch explanation of the location permission with an animated pin,
/// soft clouds, Allow and Not Now. Denying never blocks the app.
class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({super.key});

  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen> {
  static final Atmosphere _atmosphere = AtmosphereResolver.soften(
    AtmosphereResolver.resolve(
      condition: WeatherCondition.partlyCloudy,
      period: DayPeriod.morning,
      precipitationIntensity: 0,
    ),
  );

  bool _busy = false;
  LocationAccess? _issue;

  bool get _needsSettings =>
      _issue == LocationAccess.deniedForever ||
      _issue == LocationAccess.serviceDisabled;

  Future<void> _allow() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _issue = null;
    });
    final access = await ref.read(weatherProvider.notifier).useDeviceLocation();
    if (!mounted) return;
    if (access == LocationAccess.granted) {
      await ref
          .read(settingsProvider.notifier)
          .completeOnboarding(locationAllowed: true);
      if (!mounted) return;
      await ShellRoutes.replaceNamed<void, void>(context, AppRoutes.shell);
      return;
    }
    setState(() {
      _busy = false;
      _issue = access;
    });
  }

  Future<void> _openSettings() async {
    await ref.read(locationServiceProvider).openSystemSettings();
    if (!mounted) return;
    setState(() => _issue = null);
  }

  Future<void> _skip() async {
    if (_busy) return;
    setState(() => _busy = true);
    await ref
        .read(settingsProvider.notifier)
        .completeOnboarding(locationAllowed: false);
    if (!mounted) return;
    await ShellRoutes.replaceNamed<void, void>(context, AppRoutes.shell);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        ref.watch(settingsProvider.select((s) => s.reduceMotion));
    final media = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SkyScene(
            atmosphere: _atmosphere,
            animate: !reduceMotion,
            bottomFade: 0.78,
            fadeColor: AppColors.white,
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    media.padding.bottom + AppSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        0,
                        constraints.maxHeight - AppSpacing.x2l,
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: _PinIllustration(animate: !reduceMotion),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              strings('perm.title'),
                              textAlign: TextAlign.center,
                              style: AppTypography.sectionTitle.copyWith(
                                fontSize: 23,
                                color: AppColors.ink,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              strings('perm.body'),
                              textAlign: TextAlign.center,
                              style: AppTypography.body.copyWith(
                                color: AppColors.slate,
                                height: 1.55,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.white),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.lock_outline_rounded,
                                    size: 16,
                                    color: AppColors.slate,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      strings('perm.note'),
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.slate,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_issue != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Semantics(
                                liveRegion: true,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.white.withValues(
                                      alpha: 0.9,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: AppColors.danger.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        size: 17,
                                        color: AppColors.danger,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _needsSettings
                                              ? strings('perm.deniedBody')
                                              : strings(
                                                  locationIssueKey(_issue!),
                                                ),
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.ink,
                                            height: 1.4,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xl),
                            if (_needsSettings)
                              PrimaryButton(
                                label: strings('perm.openSettings'),
                                icon: Icons.settings_rounded,
                                onTap: _openSettings,
                                enabled: !_busy,
                              )
                            else
                              PrimaryButton(
                                label: strings(
                                  _issue == null
                                      ? 'common.allow'
                                      : 'perm.allowAgain',
                                ),
                                icon: Icons.my_location_rounded,
                                onTap: _allow,
                                enabled: !_busy,
                              ),
                            const SizedBox(height: AppSpacing.sm),
                            SecondaryButton(
                              label: strings('common.notNow'),
                              onTap: _skip,
                              enabled: !_busy || _issue == null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated location pin floating between two soft clouds.
class _PinIllustration extends StatefulWidget {
  const _PinIllustration({required this.animate});

  final bool animate;

  @override
  State<_PinIllustration> createState() => _PinIllustrationState();
}

class _PinIllustrationState extends State<_PinIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(_PinIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 230,
        height: 190,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = widget.animate ? _controller.value : 0.25;
            final bob = math.sin(t * math.pi * 2) * 6;
            final driftLeft = math.sin(t * math.pi * 2) * 7;
            final driftRight = math.cos(t * math.pi * 2) * 6;
            return Stack(
              alignment: Alignment.center,
              children: [
                // Soft halo.
                Container(
                  width: 156,
                  height: 156,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.accentSoft.withValues(alpha: 0.55),
                        AppColors.accentSoft.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
                // Left cloud.
                Transform.translate(
                  offset: Offset(-66 + driftLeft, 26),
                  child: Container(
                    width: 74,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.10),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                  ),
                ),
                // Right cloud.
                Transform.translate(
                  offset: Offset(64 + driftRight, 48),
                  child: Container(
                    width: 58,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                  ),
                ),
                // Pin.
                Transform.translate(
                  offset: Offset(0, -8 + bob),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: 0.22),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                              spreadRadius: -4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          size: 34,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: 30,
                        height: 7,
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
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
