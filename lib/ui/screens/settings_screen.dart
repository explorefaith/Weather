import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_info.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_radius.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/temperature.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/place.dart';
import '../../l10n/app_strings.dart';
import '../../services/location_service.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../shared/app_sheet.dart';
import '../shared/app_snack.dart';
import '../shared/paper_background.dart';
import '../shared/pressable.dart';
import '../shared/soft_switch.dart';
import '../shared/sub_page_scaffold.dart';
import '../shared/tone_card.dart';
import 'shell_routes.dart';

/// Settings tab / pushed page. Every control changes real app behaviour.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.embedded = false});

  final bool embedded;

  Future<void> _showUnitSheet(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    AppStrings strings,
  ) {
    final controller = ref.read(settingsProvider.notifier);
    return showAppSheet<void>(
      context: context,
      title: strings('sheet.unit'),
      builder: (sheetContext) => Column(
        children: [
          for (final unit in TemperatureUnit.values)
            SheetOption(
              title: strings(unit.labelKey),
              icon: Icons.thermostat_rounded,
              selected: settings.unit == unit,
              onTap: () {
                controller.setUnit(unit);
                Navigator.of(sheetContext).pop();
              },
            ),
        ],
      ),
    );
  }

  Future<void> _showLanguageSheet(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    AppStrings strings,
  ) {
    final controller = ref.read(settingsProvider.notifier);
    return showAppSheet<void>(
      context: context,
      title: strings('sheet.language'),
      builder: (sheetContext) => Column(
        children: [
          for (final language in AppLanguage.values)
            SheetOption(
              title: language == AppLanguage.english ? 'English' : 'বাংলা',
              subtitle: language == AppLanguage.english ? 'English' : 'Bengali',
              icon: Icons.language_rounded,
              selected: AppLanguage.parse(settings.language) == language,
              onTap: () {
                controller.setLanguage(language);
                Navigator.of(sheetContext).pop();
              },
            ),
        ],
      ),
    );
  }

  Future<void> _showLocationSheet(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    AppStrings strings,
  ) {
    return showAppSheet<void>(
      context: context,
      title: strings('sheet.location'),
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetOption(
            title: strings('sheet.useCurrent'),
            icon: Icons.my_location_rounded,
            selected: settings.locationAllowed && settings.manualPlace == null,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final messenger = ScaffoldMessenger.of(context);
              final access = await ref
                  .read(weatherProvider.notifier)
                  .useDeviceLocation();
              if (!context.mounted) return;
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  access == LocationAccess.granted
                      ? appSnackBar(
                          icon: Icons.check_rounded,
                          title: strings('toast.locationUpdated'),
                          subtitle: localizedPlaceName(
                            ref.read(weatherProvider).place,
                            strings,
                          ),
                        )
                      : appSnackBar(
                          icon: Icons.location_off_rounded,
                          title: strings(locationIssueKey(access)),
                          error: true,
                        ),
                );
            },
          ),
          SheetOption(
            title: strings('sheet.chooseCity'),
            icon: Icons.search_rounded,
            selected: false,
            onTap: () {
              Navigator.of(sheetContext).pop();
              ShellRoutes.openSearch(context);
            },
          ),
          if (settings.savedPlaces.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                strings('map.saved').toUpperCase(),
                style: AppTypography.micro.copyWith(
                  color: AppColors.slate,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            for (final place in settings.savedPlaces)
              SheetOption(
                title: localizedPlaceName(place, strings),
                subtitle: localizedPlaceSubtitle(place, strings),
                icon: Icons.place_rounded,
                selected: settings.manualPlace == place,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _selectCity(context, ref, place, strings);
                },
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _selectCity(
    BuildContext context,
    WidgetRef ref,
    Place place,
    AppStrings strings,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(weatherProvider.notifier).selectPlace(place);
    if (!context.mounted) return;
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final weather = ref.watch(weatherProvider);
    final report = weather.report;
    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);
    final media = MediaQuery.of(context);
    final page = AppSpacing.page(media.size.width);

    final manual = settings.manualPlace;
    final locationSubtitle = manual != null
        ? localizedPlaceName(manual, strings)
        : settings.locationAllowed
        ? strings('settings.locationOn')
        : strings('settings.locationOff');

    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        page,
        embedded ? 10 : AppSpacing.xs,
        page,
        media.padding.bottom + AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (embedded)
                Padding(
                  padding: const EdgeInsets.only(
                    left: 4,
                    bottom: AppSpacing.lg,
                  ),
                  child: Text(
                    strings('settings.title'),
                    style: AppTypography.screenTitle.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
              _SettingsGroup(
                title: strings('settings.general'),
                children: [
                  _SettingsRow(
                    icon: Icons.palette_outlined,
                    tint: const Color(0xFFF0A93A),
                    title: strings('settings.appearance'),
                    subtitle: strings(settings.displayMode.labelKey),
                    onTap: () => ShellRoutes.pushNamed<Object?>(
                      context,
                      AppRoutes.appearance,
                    ),
                  ),
                  _SettingsRow(
                    icon: Icons.thermostat_rounded,
                    tint: AppColors.accent,
                    title: strings('settings.unit'),
                    subtitle: settings.unit.symbol,
                    onTap: () =>
                        _showUnitSheet(context, ref, settings, strings),
                  ),
                  _SettingsRow(
                    icon: Icons.language_rounded,
                    tint: AppColors.accent,
                    title: strings('settings.language'),
                    subtitle:
                        AppLanguage.parse(settings.language) ==
                            AppLanguage.bangla
                        ? 'বাংলা'
                        : 'English',
                    onTap: () =>
                        _showLanguageSheet(context, ref, settings, strings),
                  ),
                  _SettingsRow(
                    icon: Icons.my_location_rounded,
                    tint: AppColors.positive,
                    title: strings('settings.location'),
                    subtitle: locationSubtitle,
                    onTap: () =>
                        _showLocationSheet(context, ref, settings, strings),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SettingsGroup(
                title: strings('settings.forecast'),
                children: [
                  _SettingsRow(
                    icon: Icons.notifications_active_outlined,
                    tint: const Color(0xFF5B8FE6),
                    title: strings('settings.alerts'),
                    subtitle: strings('settings.alertsSub'),
                    trailing: SoftSwitch(
                      value: settings.alertsEnabled,
                      label: strings('settings.alerts'),
                      onChanged: (value) => ref
                          .read(settingsProvider.notifier)
                          .setAlertsEnabled(value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SettingsGroup(
                title: strings('settings.aboutSection'),
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    tint: AppColors.accent,
                    title: strings('settings.aboutApp'),
                    subtitle: strings('settings.version', {'v': appVersion}),
                    onTap: () => ShellRoutes.pushNamed<Object?>(
                      context,
                      AppRoutes.about,
                    ),
                  ),
                  _SettingsRow(
                    icon: Icons.shield_outlined,
                    tint: AppColors.positive,
                    title: strings('settings.privacy'),
                    subtitle: strings('settings.privacySub'),
                    onTap: () => ShellRoutes.pushNamed<Object?>(
                      context,
                      AppRoutes.privacy,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (embedded) {
      return Scaffold(
        backgroundColor: AppColors.paper,
        body: PaperBackground(
          atmosphere: atmosphere,
          child: SafeArea(bottom: false, child: content),
        ),
      );
    }
    return SubPageScaffold(
      title: strings('settings.title'),
      atmosphere: atmosphere,
      child: content,
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.line,
            indent: 68,
            endIndent: 12,
          ),
        );
      }
      rows.add(children[i]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: AppTypography.micro.copyWith(
              color: AppColors.slate,
              letterSpacing: 0.7,
            ),
          ),
        ),
        ToneCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(children: rows),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.tint,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.xs + 2),
              ),
              child: Icon(icon, size: 20, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.slate,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppColors.slate,
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: subtitle == null ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: title,
        pressedScale: 0.99,
        excludeChildSemantics: true,
        child: row,
      ),
    );
  }
}
