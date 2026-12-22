import '../../domain/models/place.dart';
import '../../l10n/app_strings.dart';
import '../../services/location_service.dart';

/// User facing place name. The device location fallback label is localised.
String localizedPlaceName(Place place, AppStrings strings) {
  if (place.isDeviceLocation && place.name == Place.deviceFallbackName) {
    return strings('sheet.currentLocation');
  }
  return place.name;
}

/// Localised subtitle (`Division, Country`), empty when no region is known.
String localizedPlaceSubtitle(Place place, AppStrings strings) {
  if (place.isDeviceLocation && place.name == Place.deviceFallbackName) {
    return place.country ?? '';
  }
  return place.subtitle;
}

/// Localisation key for a failed location request. Empty for `granted`.
String locationIssueKey(LocationAccess access) => switch (access) {
  LocationAccess.granted => '',
  LocationAccess.denied || LocationAccess.deniedForever => 'err.locationDenied',
  LocationAccess.serviceDisabled => 'err.locationOff',
  LocationAccess.unavailable => 'err.locationUnavailable',
};
