import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/system_ui.dart';
import '../../l10n/app_strings.dart';
import '../../theme_engine/atmosphere.dart';
import 'circular_glass_button.dart';
import 'paper_background.dart';

/// Layout for pushed sub-screens: circular glass back button on the left,
/// centred title and the clean paper background tinted by the weather.
class SubPageScaffold extends StatelessWidget {
  const SubPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.atmosphere,
    this.actions = const [],
  });

  final String title;
  final Widget child;
  final Atmosphere? atmosphere;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final strings = context.s;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: paperOverlay,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        body: PaperBackground(
          atmosphere: atmosphere,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    children: [
                      CircularGlassButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: strings('common.back'),
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.screenTitle.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (actions.isEmpty)
                        const SizedBox(width: 44)
                      else
                        Row(mainAxisSize: MainAxisSize.min, children: actions),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Standard scroll padding for sub-page content.
EdgeInsets subPagePadding(BuildContext context, {double extraBottom = 0}) {
  final media = MediaQuery.of(context);
  return EdgeInsets.fromLTRB(
    AppSpacing.page(media.size.width),
    AppSpacing.sm,
    AppSpacing.page(media.size.width),
    media.padding.bottom + extraBottom + AppSpacing.xl,
  );
}
