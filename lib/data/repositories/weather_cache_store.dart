import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/place.dart';
import '../../domain/models/weather_report.dart';
import '../api/open_meteo_mapper.dart';

/// Offline cache of the latest weather report for each place.
class WeatherCacheStore {
  WeatherCacheStore(this._prefs);

  static const String _prefix = 'weather_cache_v1_';

  final SharedPreferences _prefs;

  String _key(Place place) => '$_prefix${place.cacheKey}';

  WeatherReport? read(Place place) {
    final raw = _prefs.getString(_key(place));
    if (raw == null) return null;
    try {
      return OpenMeteoMapper.parseCached(jsonDecode(raw), place: place);
    } on FormatException {
      return null;
    }
  }

  Future<void> write(WeatherReport report) =>
      _prefs.setString(_key(report.place), jsonEncode(report.toJson()));

  Future<void> remove(Place place) => _prefs.remove(_key(place));

  Future<void> clear() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}
