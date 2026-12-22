import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_info.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../shared/buttons.dart';
import '../shared/logo.dart';
import '../shared/sub_page_scaffold.dart';
import '../shared/tone_card.dart';

/// About page: logo, brand, version, data credits and open-source licenses.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final report = ref.watch(weatherProvider).report;
    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);

    return SubPageScaffold(
      title: strings('about.title'),
      atmosphere: atmosphere,
      child: SingleChildScrollView(
        padding: subPagePadding(context, extraBottom: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.sm),
                const Center(child: AppLogo(size: 112, showTile: true)),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: BrandWordmark(
                    fontSize: 38,
                    tagline: strings('app.tagline'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      strings('about.version', {'v': appVersion}),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  strings('about.body'),
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.slate,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ToneCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.cloud_outlined,
                        text: strings('about.weatherData'),
                      ),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.line,
                      ),
                      _InfoRow(
                        icon: Icons.place_rounded,
                        text: strings('about.geocoding'),
                      ),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.line,
                      ),
                      _InfoRow(
                        icon: Icons.favorite_outline_rounded,
                        text: strings('about.builtWith'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SecondaryButton(
                  label: strings('about.licenses'),
                  icon: Icons.info_outline_rounded,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Weather',
                    applicationVersion: 'v$appVersion',
                    applicationIcon: const Padding(
                      padding: EdgeInsets.all(8),
                      child: AppLogo(size: 72, showTile: true),
                    ),
                    applicationLegalese:
                        'Weather data by Open-Meteo.com (CC BY 4.0)',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTypography.detail.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
