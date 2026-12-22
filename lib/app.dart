import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/design/app_motion.dart';
import 'core/design/app_theme.dart';
import 'l10n/app_strings.dart';
import 'state/providers.dart';
import 'ui/screens/about_screen.dart';
import 'ui/screens/appearance_screen.dart';
import 'ui/screens/forecast_screen.dart';
import 'ui/screens/permission_screen.dart';
import 'ui/screens/privacy_screen.dart';
import 'ui/screens/search_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/shell_routes.dart';
import 'ui/screens/shell_screen.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/screens/weather_details_screen.dart';

/// Root widget: injects localized strings, theme and routes.
class WeatherApp extends ConsumerWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    return StringsScope(
      strings: strings,
      child: MaterialApp(
        title: 'Weather',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRouter.onGenerateRoute,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          // Keep large system font sizes readable without breaking layouts.
          final scaler = media.textScaler.clamp(
            minScaleFactor: 0.9,
            maxScaleFactor: 1.35,
          );
          return MediaQuery(
            data: media.copyWith(textScaler: scaler),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

/// Builds every route with one consistent fade + slide + scale transition.
abstract final class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    return _AppPageRoute<dynamic>(
      settings: settings,
      builder: (context) => switch (settings.name) {
        AppRoutes.permission => const PermissionScreen(),
        AppRoutes.shell => const ShellScreen(),
        AppRoutes.search => const SearchScreen(),
        AppRoutes.details => const WeatherDetailsScreen(),
        AppRoutes.forecast => const ForecastScreen(),
        AppRoutes.appearance => const AppearanceScreen(),
        AppRoutes.about => const AboutScreen(),
        AppRoutes.privacy => const PrivacyScreen(),
        AppRoutes.settings => const SettingsScreen(),
        _ => const SplashScreen(),
      },
    );
  }
}

class _AppPageRoute<T> extends PageRouteBuilder<T> {
  _AppPageRoute({required super.settings, required WidgetBuilder builder})
    : super(
        transitionDuration: AppMotion.page,
        reverseTransitionDuration: AppMotion.pageReverse,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.emphasized,
            reverseCurve: AppMotion.gentle,
          );
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
            ),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.035),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          );
        },
      );
}
