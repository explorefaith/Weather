import '../../domain/models/place.dart';

/// Shown in Settings → About App.
const String appVersion = '1.0.0';

/// Default city cards on the search screen.
class PopularPlace {
  const PopularPlace({
    required this.place,
    required this.tintA,
    required this.tintB,
  });

  final Place place;
  final int tintA;
  final int tintB;
}

const List<PopularPlace> popularPlaces = [
  PopularPlace(
    place: Place(
      name: 'Dhaka',
      latitude: 23.8103,
      longitude: 90.4125,
      admin1: 'Dhaka Division',
      country: 'Bangladesh',
      countryCode: 'BD',
      timezone: 'Asia/Dhaka',
    ),
    tintA: 0xFF9CC4F5,
    tintB: 0xFFDDEBFF,
  ),
  PopularPlace(
    place: Place(
      name: 'London',
      latitude: 51.5074,
      longitude: -0.1278,
      admin1: 'England',
      country: 'United Kingdom',
      countryCode: 'GB',
      timezone: 'Europe/London',
    ),
    tintA: 0xFFB4C4E6,
    tintB: 0xFFE9EEFB,
  ),
  PopularPlace(
    place: Place(
      name: 'New York',
      latitude: 40.7128,
      longitude: -74.006,
      admin1: 'New York',
      country: 'United States',
      countryCode: 'US',
      timezone: 'America/New_York',
    ),
    tintA: 0xFFA6C3F0,
    tintB: 0xFFE1EDFF,
  ),
  PopularPlace(
    place: Place(
      name: 'Tokyo',
      latitude: 35.6762,
      longitude: 139.6503,
      admin1: 'Tokyo',
      country: 'Japan',
      countryCode: 'JP',
      timezone: 'Asia/Tokyo',
    ),
    tintA: 0xFFF1C6C2,
    tintB: 0xFFFCE9E4,
  ),
];
