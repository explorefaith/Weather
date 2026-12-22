import 'package:flutter/foundation.dart';

/// A geographic place the user can view weather for.
@immutable
class Place {
  const Place({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.admin1,
    this.country,
    this.countryCode,
    this.timezone,
    this.isDeviceLocation = false,
  });

  final String name;
  final String? admin1;

  /// Fallback label used when reverse geocoding returns no name. The UI localises it.
  static const String deviceFallbackName = 'My location';
  final String? country;
  final String? countryCode;
  final double latitude;
  final double longitude;
  final String? timezone;
  final bool isDeviceLocation;

  /// `Dhaka, Bangladesh`
  String get subtitle {
    final parts = <String>[];
    if (admin1 != null && admin1!.isNotEmpty && admin1 != name) {
      parts.add(admin1!);
    }
    if (country != null && country!.isNotEmpty) parts.add(country!);
    if (parts.isEmpty && countryCode != null) parts.add(countryCode!);
    return parts.join(', ');
  }

  /// Full label used in confirmations: `Dhaka, Bangladesh`.
  String get fullName =>
      subtitle.isEmpty ? name : '$name, ${subtitle.split(',').last.trim()}';

  String get cacheKey =>
      '${latitude.toStringAsFixed(2)}_${longitude.toStringAsFixed(2)}';

  /// Regional-indicator flag emoji for the country code, or empty string.
  String get flagEmoji {
    final code = countryCode?.toUpperCase();
    if (code == null || code.length != 2) return '';
    final first = code.codeUnitAt(0);
    final second = code.codeUnitAt(1);
    if (first < 65 || first > 90 || second < 65 || second > 90) return '';
    return String.fromCharCodes([0x1F1E6 + first - 65, 0x1F1E6 + second - 65]);
  }

  Place copyWith({bool? isDeviceLocation, String? name}) => Place(
    name: name ?? this.name,
    latitude: latitude,
    longitude: longitude,
    admin1: admin1,
    country: country,
    countryCode: countryCode,
    timezone: timezone,
    isDeviceLocation: isDeviceLocation ?? this.isDeviceLocation,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'admin1': admin1,
    'country': country,
    'countryCode': countryCode,
    'timezone': timezone,
    'isDeviceLocation': isDeviceLocation,
  };

  static Place? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final lat = raw['latitude'];
    final lon = raw['longitude'];
    if (name is! String || name.isEmpty || lat is! num || lon is! num) {
      return null;
    }
    return Place(
      name: name,
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      admin1: raw['admin1'] as String?,
      country: raw['country'] as String?,
      countryCode: raw['countryCode'] as String?,
      timezone: raw['timezone'] as String?,
      isDeviceLocation: raw['isDeviceLocation'] == true,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Place &&
        other.name == name &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.isDeviceLocation == isDeviceLocation;
  }

  @override
  int get hashCode => Object.hash(name, latitude, longitude, isDeviceLocation);

  @override
  String toString() => 'Place($name, $latitude, $longitude)';
}
