import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_motion.dart';
import '../../state/providers.dart';
import '../shared/glass_nav_bar.dart';
import 'shell_routes.dart';
import 'forecast_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

/// Main frame: four tabs with a floating glass navigation bar.
///
/// The bar height is added to the bottom padding of the active tab so no
/// content is ever hidden behind it.
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  static const double _navBarInset = 96;

  int _index = 0;

  void _selectTab(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  Future<void> _openSearch() => ShellRoutes.openSearch(context);

  Future<void> _openDetails() => ShellRoutes.openDetails(context);

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final media = MediaQuery.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final destinations = [
      NavDestination(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: strings('nav.home'),
      ),
      NavDestination(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: strings('nav.map'),
      ),
      NavDestination(
        icon: Icons.bar_chart_rounded,
        activeIcon: Icons.bar_chart_rounded,
        label: strings('nav.forecast'),
      ),
      NavDestination(
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: strings('nav.settings'),
      ),
    ];

    // Extend the bottom inset so tab content scrolls clear of the floating bar.
    final tabMedia = media.copyWith(
      padding: media.padding.copyWith(
        bottom: media.padding.bottom + _navBarInset,
      ),
      viewPadding: media.viewPadding.copyWith(
        bottom: media.viewPadding.bottom + _navBarInset,
      ),
    );

    final Widget tab = switch (_index) {
      0 => HomeScreen(
        onOpenSearch: _openSearch,
        onOpenDetails: _openDetails,
        onSelectTab: _selectTab,
      ),
      1 => MapScreen(onOpenSearch: _openSearch),
      2 => ForecastScreen(embedded: true, onOpenSearch: _openSearch),
      _ => const SettingsScreen(embedded: true),
    };

    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: tabMedia,
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : AppMotion.short,
              switchInCurve: AppMotion.emphasized,
              switchOutCurve: AppMotion.gentle,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.014),
                    end: Offset.zero,
                  ).animate(animation),
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.992,
                      end: 1,
                    ).animate(animation),
                    child: child,
                  ),
                ),
              ),
              layoutBuilder: (currentChild, previousChildren) => Stack(
                fit: StackFit.expand,
                children: [...previousChildren, ?currentChild],
              ),
              child: KeyedSubtree(key: ValueKey<int>(_index), child: tab),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 0,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: GlassNavBar(
                  destinations: destinations,
                  currentIndex: _index,
                  onSelect: _selectTab,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
