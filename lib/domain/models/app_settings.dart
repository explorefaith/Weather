import 'package:flutter/foundation.dart';

import '../../core/utils/temperature.dart';
import 'place.dart';

/// How the weather scene responds to the live weather.
enum DisplayMode {
  /// Sky follows weather and local time.
  weatherResponsive,

  /// Calm white look with softened scenes.
  light;

  String get labelKey => this == DisplayMode.weatherResponsive
      ? 'appearance.responsive'
      : 'appearance.light';
}

/// User settings persisted on the device.
@immutable
class AppSettings {
  const AppSettings({
    this.unit = TemperatureUnit.celsius,
    this.displayMode = DisplayMode.weatherResponsive,
    this.alertsEnabled = true,
    this.language = 'en',
    this.reduceMotion = false,
    this.onboardingDone = false,
    this.locationAllowed = false,
    this.manualPlace,
    this.savedPlaces = const [],
    this.recentSearches = const [],
  });

  final TemperatureUnit unit;
  final DisplayMode displayMode;
  final bool alertsEnabled;
  final String language;
  final bool reduceMotion;
  final bool onboardingDone;
  final bool locationAllowed;

  /// City chosen by the user. `null` means "use device location when allowed,
  /// otherwise the default city".
  final Place? manualPlace;
  final List<Place> savedPlaces;
  final List<Place> recentSearches;

  /// Fallback city when location is unavailable.
  static const Place defaultPlace = Place(
    name: 'Dhaka',
    latitude: 23.8103,
    longitude: 90.4125,
    admin1: 'Dhaka Division',
    country: 'Bangladesh',
    countryCode: 'BD',
    timezone: 'Asia/Dhaka',
  );

  static const Object _unset = Object();

  AppSettings copyWith({
    TemperatureUnit? unit,
    DisplayMode? displayMode,
    bool? alertsEnabled,
    String? language,
    bool? reduceMotion,
    bool? onboardingDone,
    bool? locationAllowed,
    Object? manualPlace = _unset,
    List<Place>? savedPlaces,
    List<Place>? recentSearches,
  }) {
    return AppSettings(
      unit: unit ?? this.unit,
      displayMode: displayMode ?? this.displayMode,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      language: language ?? this.language,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      locationAllowed: locationAllowed ?? this.locationAllowed,
      manualPlace: identical(manualPlace, _unset)
          ? this.manualPlace
          : manualPlace as Place?,
      savedPlaces: savedPlaces ?? this.savedPlaces,
      recentSearches: recentSearches ?? this.recentSearches,
    );
  }

  Map<String, dynamic> toJson() => {
    'unit': unit.name,
    'displayMode': displayMode.name,
    'alertsEnabled': alertsEnabled,
    'language': language,
    'reduceMotion': reduceMotion,
    'onboardingDone': onboardingDone,
    'locationAllowed': locationAllowed,
    'manualPlace': manualPlace?.toJson(),
    'savedPlaces': savedPlaces.map((p) => p.toJson()).toList(),
    'recentSearches': recentSearches.map((p) => p.toJson()).toList(),
  };

  static AppSettings fromJson(Object? raw) {
    if (raw is! Map) return const AppSettings();
    List<Place> places(Object? value) {
      if (value is! List) return const [];
      return value
          .map(Place.fromJson)
          .whereType<Place>()
          .toList(growable: false);
    }

    return AppSettings(
      unit: TemperatureUnit.parse(
        raw['unit'] is String ? raw['unit'] as String : null,
      ),
      displayMode: DisplayMode.values.firstWhere(
        (m) => m.name == raw['displayMode'],
        orElse: () => DisplayMode.weatherResponsive,
      ),
      alertsEnabled: raw['alertsEnabled'] is bool
          ? raw['alertsEnabled'] as bool
          : true,
      language: raw['language'] == 'bn' ? 'bn' : 'en',
      reduceMotion: raw['reduceMotion'] == true,
      onboardingDone: raw['onboardingDone'] == true,
      locationAllowed: raw['locationAllowed'] == true,
      manualPlace: Place.fromJson(raw['manualPlace']),
      savedPlaces: places(raw['savedPlaces']),
      recentSearches: places(raw['recentSearches']),
    );
  }
}
