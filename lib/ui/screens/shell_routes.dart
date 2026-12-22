import 'package:material_ui/material_ui.dart';

/// Named routes of the application.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String permission = '/permission';
  static const String shell = '/shell';
  static const String search = '/search';
  static const String details = '/details';
  static const String forecast = '/forecast';
  static const String appearance = '/appearance';
  static const String about = '/about';
  static const String privacy = '/privacy';
  static const String settings = '/settings';
}

/// Navigation helpers used by screens.
abstract final class ShellRoutes {
  static Future<T?> pushNamed<T extends Object?>(
    BuildContext context,
    String name,
  ) {
    return Navigator.of(context).pushNamed<T>(name);
  }

  static Future<T?> replaceNamed<T extends Object?, TO extends Object?>(
    BuildContext context,
    String name,
  ) {
    return Navigator.of(context).pushReplacementNamed<T, TO>(name);
  }

  static Future<void> openSearch(BuildContext context) =>
      pushNamed<void>(context, AppRoutes.search);

  static Future<void> openDetails(BuildContext context) =>
      pushNamed<void>(context, AppRoutes.details);

  static Future<void> openForecast(BuildContext context) =>
      pushNamed<void>(context, AppRoutes.forecast);
}
