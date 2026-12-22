import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../l10n/app_strings.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../shared/app_snack.dart';
import '../shared/buttons.dart';
import '../shared/sub_page_scaffold.dart';
import '../shared/tone_card.dart';

/// Data & Privacy: explains what is stored, lets the user clear cached data
/// and open system settings to manage location permission.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  Future<void> _clearData(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final settingsController = ref.read(settingsProvider.notifier);
    await ref.read(weatherProvider.notifier).clearCache();
    await settingsController.clearRecentSearches();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          icon: Icons.check_rounded,
          title: strings('privacy.cleared'),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final report = ref.watch(weatherProvider).report;
    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);

    return SubPageScaffold(
      title: strings('privacy.title'),
      atmosphere: atmosphere,
      child: SingleChildScrollView(
        padding: subPagePadding(context, extraBottom: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ToneCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft.withValues(
                                alpha: 0.45,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shield_outlined,
                              size: 21,
                              color: AppColors.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              strings('privacy.intro'),
                              style: AppTypography.detail.copyWith(
                                color: AppColors.ink,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ToneCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CardTitle(
                        icon: Icons.schedule_rounded,
                        text: strings('privacy.storageTitle'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        strings('privacy.storageBody'),
                        style: AppTypography.body.copyWith(
                          color: AppColors.slate,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryButton(
                        label: strings('privacy.clear'),
                        icon: Icons.delete_sweep_outlined,
                        height: 50,
                        onTap: () => _clearData(context, ref, strings),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ToneCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CardTitle(
                        icon: Icons.my_location_rounded,
                        text: strings('privacy.permissionsTitle'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        strings('privacy.permissionsBody'),
                        style: AppTypography.body.copyWith(
                          color: AppColors.slate,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              settings.locationAllowed
                                  ? Icons.check_circle_rounded
                                  : Icons.location_off_rounded,
                              size: 20,
                              color: settings.locationAllowed
                                  ? AppColors.positive
                                  : AppColors.slate,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${strings('privacy.locationStatus')}: ${strings(settings.locationAllowed ? 'settings.locationOn' : 'settings.locationOff')}',
                                style: AppTypography.detail.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SecondaryButton(
                        label: strings('privacy.openSettings'),
                        icon: Icons.open_in_new_rounded,
                        height: 50,
                        onTap: () => ref
                            .read(locationServiceProvider)
                            .openSystemSettings(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Text(
                    strings('about.weatherData'),
                    textAlign: TextAlign.center,
                    style: AppTypography.micro.copyWith(
                      color: AppColors.slate,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTypography.cardValue.copyWith(
              fontSize: 16,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
