import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

/// Reads and writes [AppSettings] as a single JSON entry in shared preferences.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const String storageKey = 'app_settings_v1';

  final SharedPreferences _prefs;

  AppSettings load() {
    final raw = _prefs.getString(storageKey);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) =>
      _prefs.setString(storageKey, jsonEncode(settings.toJson()));
}
