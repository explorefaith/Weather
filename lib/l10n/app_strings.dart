import 'package:flutter/widgets.dart';

/// Languages the interface can be shown in.
enum AppLanguage {
  english('en'),
  bangla('bn');

  const AppLanguage(this.code);

  final String code;

  String get labelKey => 'lang.$name';

  static AppLanguage parse(String? raw) => AppLanguage.values.firstWhere(
    (l) => l.code == raw,
    orElse: () => AppLanguage.english,
  );
}

/// Lightweight string table. Use `context.s('key')`, optionally with [params]
/// to fill `{placeholders}`.
@immutable
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  static const AppStrings english = AppStrings(AppLanguage.english);
  static const AppStrings bangla = AppStrings(AppLanguage.bangla);

  /// Callable: `strings('key')` or `strings('key', {'n': '3'})`.
  String call(String key, [Map<String, String>? params]) {
    final table = language == AppLanguage.bangla ? _bn : _en;
    var value = table[key] ?? _en[key] ?? '«$key»';
    if (params != null) {
      params.forEach((name, replacement) {
        value = value.replaceAll('{$name}', replacement);
      });
    }
    return value;
  }

  static AppStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StringsScope>()?.strings ??
      english;

  /// Raw tables, exposed for completeness tests.
  static Map<String, String> get englishTable => _en;
  static Map<String, String> get banglaTable => _bn;
}

/// Provides the active string table to the widget tree below it.
class StringsScope extends InheritedWidget {
  const StringsScope({super.key, required this.strings, required super.child});

  final AppStrings strings;

  @override
  bool updateShouldNotify(StringsScope oldWidget) =>
      oldWidget.strings.language != strings.language;
}

extension StringsContextX on BuildContext {
  AppStrings get s => AppStrings.of(this);
}

const Map<String, String> _en = {
  'app.name': 'Weather',
  'app.tagline': 'Live Weather. Always.',
  'common.retry': 'Try again',
  'common.cancel': 'Cancel',
  'common.close': 'Close',
  'common.done': 'Done',
  'common.on': 'On',
  'common.off': 'Off',
  'common.back': 'Back',
  'common.allow': 'Allow',
  'common.notNow': 'Not Now',

  // Conditions
  'cond.clear': 'Clear',
  'cond.mainlyClear': 'Mostly Clear',
  'cond.partlyCloudy': 'Partly Cloudy',
  'cond.overcast': 'Cloudy',
  'cond.fog': 'Foggy',
  'cond.drizzle': 'Drizzle',
  'cond.freezingDrizzle': 'Freezing Drizzle',
  'cond.rain': 'Rainy',
  'cond.freezingRain': 'Freezing Rain',
  'cond.snow': 'Snowy',
  'cond.snowGrains': 'Snow Grains',
  'cond.rainShowers': 'Rain Showers',
  'cond.snowShowers': 'Snow Showers',
  'cond.thunderstorm': 'Thunderstorm',
  'cond.thunderstormHail': 'Thunderstorm & Hail',
  'cond.unknown': 'Unsettled',

  // Parts of day
  'period.dawn': 'Dawn',
  'period.morning': 'Morning',
  'period.afternoon': 'Afternoon',
  'period.evening': 'Evening',
  'period.sunset': 'Sunset',
  'period.night': 'Night',

  // Contextual messages
  'msg.clear': 'Clear sky. Enjoy the sunshine!',
  'msg.clearNight': 'Clear skies. A calm night ahead.',
  'msg.mainlyClear': 'Mostly clear. A gentle day ahead.',
  'msg.partlyCloudy': 'Sun and clouds share the sky today.',
  'msg.overcast': 'Mostly cloudy. Soft light all day.',
  'msg.fog': 'Low visibility. Take it slow on the road.',
  'msg.drizzle': 'Light drizzle. A light jacket is enough.',
  'msg.freezingDrizzle': 'Freezing drizzle. Watch your step outside.',
  'msg.rain': 'Take an umbrella!',
  'msg.freezingRain': 'Icy rain. Roads may be slippery.',
  'msg.snow': 'Snowfall expected. Dress warmly.',
  'msg.snowGrains': 'Snow grains are falling. Stay warm.',
  'msg.rainShowers': 'Passing showers. Keep an umbrella close.',
  'msg.snowShowers': 'Snow showers on and off. Stay warm.',
  'msg.thunderstorm': 'Thunderstorms. Stay indoors if you can.',
  'msg.thunderstormHail': 'Thunderstorms with hail. Stay indoors.',
  'msg.unknown': 'Conditions are unsettled. Check again soon.',

  // Home
  'home.feelsLike': 'Feels like {t}',
  'home.humidity': 'Humidity',
  'home.wind': 'Wind',
  'home.visibility': 'Visibility',
  'home.hourly': 'Hourly forecast',
  'home.now': 'Now',
  'home.sunMoon': 'Sun & Moon',
  'home.sunrise': 'Sunrise',
  'home.sunset': 'Sunset',
  'home.daylight': 'Daylight',
  'home.updatedJustNow': 'Updated just now',
  'home.updatedMinutes': 'Updated {n} min ago',
  'home.updatedHours': 'Updated {n} h ago',
  'home.offlineCache': 'Offline · showing saved data from {time}',
  'home.searchCity': 'Search city',
  'home.selectLocation': 'Change location',
  'home.openSettings': 'Open settings',
  'home.alerts': 'Weather alert',
  'home.defaultLocationNote': 'Location off · showing {city}',

  'alert.rain.title': 'Rain ahead',
  'alert.rain.body': 'Rain is likely around {time}. Keep an umbrella nearby.',
  'alert.storm.title': 'Thunderstorms ahead',
  'alert.storm.body': 'Thunderstorms are expected today. Plan indoor breaks.',
  'alert.snow.title': 'Snow ahead',
  'alert.snow.body': 'Snow is expected today. Roads may be slippery.',
  'alert.heat.title': 'High UV index',
  'alert.heat.body': 'UV reaches {uv} today. Use sun protection at midday.',
  'alert.fog.title': 'Low visibility',
  'alert.fog.body': 'Fog is likely. Allow extra travel time.',
  'alert.air.title': 'Weather watch',
  'alert.air.body': 'A noticeable weather change is coming. Check again later.',

  // Details
  'details.title': 'Weather Details',
  'details.more': 'More details',
  'details.pressure': 'Pressure',
  'details.uv': 'UV Index',
  'details.dewPoint': 'Dew Point',
  'details.gusts': 'Wind gusts',
  'details.cloudCover': 'Cloud cover',
  'details.precipitation': 'Precipitation',
  'details.windDirection': 'Wind direction',
  'details.sunMoon': 'Sun & Moon',
  'details.localTime': 'Local time',
  'details.rainChance': 'Chance of rain',

  // Search
  'search.title': 'Search Location',
  'search.hint': 'Search city or country…',
  'search.popular': 'Popular Cities',
  'search.popularSub': 'Quick picks',
  'search.recent': 'Recent searches',
  'search.clearRecent': 'Clear',
  'search.noResults': 'No places found',
  'search.noResultsBody': 'Check the spelling or try a nearby city.',
  'search.error': 'Could not search right now',
  'search.errorBody': 'Check your connection and try again.',
  'search.clear': 'Clear search',

  // Navigation
  'nav.home': 'Home',
  'nav.map': 'Map',
  'nav.forecast': 'Forecast',
  'nav.settings': 'Settings',

  // Forecast
  'forecast.title': '7-Day Forecast',
  'forecast.today': 'Today',
  'forecast.hourlyFor': 'Hourly · {day}',
  'forecast.noHourly': 'No hourly data for this day.',
  'forecast.tapHint': 'Tap a day to see its hours',
  'forecast.high': 'High',
  'forecast.low': 'Low',

  // Map
  'map.title': 'Weather Map',
  'map.subtitle': 'Schematic overview · not a navigation map',
  'map.you': 'Your location',
  'map.overview': 'Location overview',
  'map.wind': 'Wind',
  'map.tapHint': 'Tap a marker to view its weather',
  'map.noSaved': 'No saved cities yet. Search a city to add it here.',
  'map.addCity': 'Add a city',
  'map.saved': 'Saved cities',
  'map.updated': 'Updated {time}',
  'map.dayNight': 'Day & night',
  'map.day': 'Day',
  'map.night': 'Night',
  'map.remove': 'Remove',

  // Settings
  'settings.title': 'Settings',
  'settings.general': 'General',
  'settings.forecast': 'Forecast',
  'settings.aboutSection': 'About',
  'settings.appearance': 'Appearance',
  'settings.alerts': 'Weather alerts',
  'settings.alertsSub': 'In-app forecast alerts',
  'settings.unit': 'Temperature Unit',
  'settings.location': 'Location',
  'settings.language': 'Language',
  'settings.aboutApp': 'About App',
  'settings.privacy': 'Data & Privacy',
  'settings.privacySub': 'Cache & permissions',
  'settings.version': 'Version {v}',
  'settings.locationOn': 'Current location is on',
  'settings.locationOff': 'Location access is off',
  'settings.locationDefault': 'Using {city}',

  // Appearance
  'appearance.title': 'Appearance',
  'appearance.responsive': 'Weather responsive',
  'appearance.responsiveBody': 'The sky follows live weather and local time.',
  'appearance.light': 'Always light',
  'appearance.lightBody': 'A calm white look with softened weather scenes.',
  'appearance.motion': 'Reduce motion',
  'appearance.motionBody': 'Calm scenes with fewer moving effects.',
  'appearance.preview': 'Live preview',
  'appearance.groupScene': 'Scene',
  'appearance.groupMotion': 'Motion & accessibility',

  // Permission
  'perm.title': 'Allow Location Access',
  'perm.body': 'Get accurate weather for your current location.',
  'perm.note': 'You can still search for any city manually.',
  'perm.denied': 'Location access is off',
  'perm.deniedBody': 'Turn on location permission in system settings to use your current location.',
  'perm.serviceOff': 'Location services are off on this device.',
  'perm.openSettings': 'Open settings',
  'perm.allowAgain': 'Try again',

  // Splash
  'splash.loading': 'Preparing your sky',

  // About
  'about.title': 'About App',
  'about.version': 'Version {v}',
  'about.body': 'A calm weather experience with live conditions, hourly and 7-day forecasts. Weather data comes from Open-Meteo.',
  'about.weatherData': 'Weather data: Open-Meteo.com (CC BY 4.0)',
  'about.geocoding': 'Place search: Open-Meteo Geocoding',
  'about.builtWith': 'Built with Flutter',
  'about.licenses': 'Open-source licenses',

  // Privacy
  'privacy.title': 'Data & Privacy',
  'privacy.intro': 'Your location stays on this device. It is only sent to Open-Meteo to fetch the forecast for the place you are viewing.',
  'privacy.storageTitle': 'Stored on this device',
  'privacy.storageBody': 'Settings, saved places, recent searches and the latest forecast are cached locally so the app works offline.',
  'privacy.clear': 'Clear cached data',
  'privacy.cleared': 'Cached data cleared',
  'privacy.permissionsTitle': 'Permissions',
  'privacy.permissionsBody': 'Location is optional and only used while you use the app. You can revoke it in system settings at any time.',
  'privacy.locationStatus': 'Location access',
  'privacy.openSettings': 'Open system settings',

  // Sheets & toasts
  'sheet.unit': 'Temperature Unit',
  'sheet.language': 'Language',
  'sheet.location': 'Location',
  'sheet.useCurrent': 'Use my current location',
  'sheet.chooseCity': 'Choose a city',
  'sheet.currentLocation': 'Current location',
  'toast.locationUpdated': 'Location updated',
  'toast.locationFailed': 'Could not update location',
  'toast.usingCity': 'Using {city}',

  // Units & languages
  'unit.celsius': 'Celsius (°C)',
  'unit.fahrenheit': 'Fahrenheit (°F)',
  'lang.english': 'English',
  'lang.bangla': 'বাংলা',

  // Compass
  'compass.N': 'North',
  'compass.NE': 'North-East',
  'compass.E': 'East',
  'compass.SE': 'South-East',
  'compass.S': 'South',
  'compass.SW': 'South-West',
  'compass.W': 'West',
  'compass.NW': 'North-West',

  // UV
  'uv.low': 'Low',
  'uv.moderate': 'Moderate',
  'uv.high': 'High',
  'uv.veryHigh': 'Very high',
  'uv.extreme': 'Extreme',
  'uv.unknown': 'Unknown',

  // Errors
  'err.title': 'Weather unavailable',
  'err.network': 'Could not reach the weather service.',
  'err.networkBody': 'Check your internet connection, then try again.',
  'err.timeout': 'The weather service took too long to respond.',
  'err.timeoutBody': 'The connection is slow. Try again in a moment.',
  'err.server': 'The weather service is unavailable right now.',
  'err.serverBody': 'Try again shortly.',
  'err.format': 'The weather data could not be read.',
  'err.formatBody': 'The service sent an unexpected response. Try again.',
  'err.canceled': 'The request was cancelled.',
  'err.locationDenied': 'Location permission was denied.',
  'err.locationOff': 'Location services are off.',
  'err.locationUnavailable': 'Could not get your current location.',
  'err.noData': 'No weather data yet',
  'err.noDataBody': 'Connect to the internet and try again. Your last forecast will be kept here.',
  'err.stale': 'Could not update · showing saved data',
};

const Map<String, String> _bn = {
  'app.name': 'Weather',
  'app.tagline': 'লাইভ আবহাওয়া। সবসময়।',
  'common.retry': 'আবার চেষ্টা করুন',
  'common.cancel': 'বাতিল',
  'common.close': 'বন্ধ করুন',
  'common.done': 'হয়ে গেছে',
  'common.on': 'চালু',
  'common.off': 'বন্ধ',
  'common.back': 'পেছনে',
  'common.allow': 'অনুমতি দিন',
  'common.notNow': 'এখন নয়',

  'cond.clear': 'পরিষ্কার',
  'cond.mainlyClear': 'বেশিরভাগ পরিষ্কার',
  'cond.partlyCloudy': 'আংশিক মেঘলা',
  'cond.overcast': 'মেঘলা',
  'cond.fog': 'কুয়াশা',
  'cond.drizzle': 'গুঁড়ি গুঁড়ি বৃষ্টি',
  'cond.freezingDrizzle': 'হিমশীতল গুঁড়ি বৃষ্টি',
  'cond.rain': 'বৃষ্টি',
  'cond.freezingRain': 'হিমশীতল বৃষ্টি',
  'cond.snow': 'তুষারপাত',
  'cond.snowGrains': 'তুষারকণা',
  'cond.rainShowers': 'বৃষ্টির ঝাপটা',
  'cond.snowShowers': 'তুষারঝাপটা',
  'cond.thunderstorm': 'বজ্রঝড়',
  'cond.thunderstormHail': 'বজ্রঝড় ও শিলাবৃষ্টি',
  'cond.unknown': 'অনিশ্চিত',

  'period.dawn': 'ভোর',
  'period.morning': 'সকাল',
  'period.afternoon': 'দুপুর',
  'period.evening': 'বিকেল',
  'period.sunset': 'সূর্যাস্ত',
  'period.night': 'রাত',

  'msg.clear': 'পরিষ্কার আকাশ। রোদ উপভোগ করুন!',
  'msg.clearNight': 'পরিষ্কার আকাশ। শান্ত এক রাত।',
  'msg.mainlyClear': 'বেশিরভাগ পরিষ্কার। আরামদায়ক দিন।',
  'msg.partlyCloudy': 'আজ রোদ আর মেঘ একসঙ্গে।',
  'msg.overcast': 'বেশিরভাগ মেঘলা। সারাদিন নরম আলো।',
  'msg.fog': 'দৃশ্যমানতা কম। রাস্তায় ধীরে চলুন।',
  'msg.drizzle': 'হালকা গুঁড়ি বৃষ্টি। হালকা জ্যাকেট যথেষ্ট।',
  'msg.freezingDrizzle': 'হিমশীতল গুঁড়ি বৃষ্টি। সাবধানে চলুন।',
  'msg.rain': 'ছাতা নিয়ে বের হন!',
  'msg.freezingRain': 'হিমশীতল বৃষ্টি। রাস্তা পিচ্ছিল হতে পারে।',
  'msg.snow': 'তুষারপাতের সম্ভাবনা। গরম পোশাক পরুন।',
  'msg.snowGrains': 'তুষারকণা পড়ছে। গরম থাকুন।',
  'msg.rainShowers': 'মাঝেমধ্যে বৃষ্টির ঝাপটা। ছাতা কাছে রাখুন।',
  'msg.snowShowers': 'মাঝেমধ্যে তুষারঝাপটা। গরম থাকুন।',
  'msg.thunderstorm': 'বজ্রঝড়। সম্ভব হলে ঘরে থাকুন।',
  'msg.thunderstormHail': 'বজ্রঝড় ও শিলাবৃষ্টি। ঘরে থাকুন।',
  'msg.unknown': 'আবহাওয়া অনিশ্চিত। কিছুক্ষণ পর আবার দেখুন।',

  'home.feelsLike': 'অনুভূত হয় {t}',
  'home.humidity': 'আর্দ্রতা',
  'home.wind': 'বাতাস',
  'home.visibility': 'দৃশ্যমানতা',
  'home.hourly': 'ঘণ্টাভিত্তিক পূর্বাভাস',
  'home.now': 'এখন',
  'home.sunMoon': 'সূর্য ও চাঁদ',
  'home.sunrise': 'সূর্যোদয়',
  'home.sunset': 'সূর্যাস্ত',
  'home.daylight': 'দিনের দৈর্ঘ্য',
  'home.updatedJustNow': 'এখনই হালনাগাদ হয়েছে',
  'home.updatedMinutes': '{n} মিনিট আগে হালনাগাদ',
  'home.updatedHours': '{n} ঘণ্টা আগে হালনাগাদ',
  'home.offlineCache': 'অফলাইন · {time}-এর সংরক্ষিত তথ্য',
  'home.searchCity': 'শহর খুঁজুন',
  'home.selectLocation': 'অবস্থান পরিবর্তন করুন',
  'home.openSettings': 'সেটিংস খুলুন',
  'home.alerts': 'আবহাওয়া সতর্কতা',
  'home.defaultLocationNote': 'লোকেশন বন্ধ · {city} দেখানো হচ্ছে',

  'alert.rain.title': 'বৃষ্টির সম্ভাবনা',
  'alert.rain.body': '{time}-এর দিকে বৃষ্টির সম্ভাবনা। ছাতা কাছে রাখুন।',
  'alert.storm.title': 'বজ্রঝড়ের পূর্বাভাস',
  'alert.storm.body': 'আজ বজ্রঝড় হতে পারে। ঘরের ভেতরের পরিকল্পনা রাখুন।',
  'alert.snow.title': 'তুষারপাতের পূর্বাভাস',
  'alert.snow.body': 'আজ তুষারপাত হতে পারে। রাস্তা পিচ্ছিল হতে পারে।',
  'alert.heat.title': 'উচ্চ UV সূচক',
  'alert.heat.body':
      'আজ UV {uv} পর্যন্ত পৌঁছাতে পারে। দুপুরে সুরক্ষা ব্যবহার করুন।',
  'alert.fog.title': 'কম দৃশ্যমানতা',
  'alert.fog.body': 'কুয়াশা বেশি হতে পারে। যাতায়াতে বেশি সময় রাখুন।',
  'alert.air.title': 'আবহাওয়ার সতর্কতা',
  'alert.air.body': 'আবহাওয়ায় বড় পরিবর্তন আসছে। পরে আবার দেখুন।',

  'details.title': 'আবহাওয়ার বিস্তারিত',
  'details.more': 'আরও তথ্য',
  'details.pressure': 'বায়ুচাপ',
  'details.uv': 'UV সূচক',
  'details.dewPoint': 'শিশিরাঙ্ক',
  'details.gusts': 'দমকা বাতাস',
  'details.cloudCover': 'মেঘের পরিমাণ',
  'details.precipitation': 'বৃষ্টিপাত',
  'details.windDirection': 'বাতাসের দিক',
  'details.sunMoon': 'সূর্য ও চাঁদ',
  'details.localTime': 'স্থানীয় সময়',
  'details.rainChance': 'বৃষ্টির সম্ভাবনা',

  'search.title': 'অবস্থান খুঁজুন',
  'search.hint': 'শহর বা দেশ খুঁজুন…',
  'search.popular': 'জনপ্রিয় শহর',
  'search.popularSub': 'দ্রুত বেছে নিন',
  'search.recent': 'সাম্প্রতিক খোঁজ',
  'search.clearRecent': 'মুছুন',
  'search.noResults': 'কোনো জায়গা পাওয়া যায়নি',
  'search.noResultsBody': 'বানান দেখুন বা কাছের কোনো শহর চেষ্টা করুন।',
  'search.error': 'এখন খোঁজা যাচ্ছে না',
  'search.errorBody': 'সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
  'search.clear': 'খোঁজ মুছুন',

  'nav.home': 'হোম',
  'nav.map': 'ম্যাপ',
  'nav.forecast': 'পূর্বাভাস',
  'nav.settings': 'সেটিংস',

  'forecast.title': '৭ দিনের পূর্বাভাস',
  'forecast.today': 'আজ',
  'forecast.hourlyFor': 'ঘণ্টাভিত্তিক · {day}',
  'forecast.noHourly': 'এই দিনের ঘণ্টাভিত্তিক তথ্য নেই।',
  'forecast.tapHint': 'ঘণ্টাভিত্তিক দেখতে দিনে ট্যাপ করুন',
  'forecast.high': 'সর্বোচ্চ',
  'forecast.low': 'সর্বনিম্ন',

  'map.title': 'আবহাওয়া ম্যাপ',
  'map.subtitle': 'পরিকল্পিত চিত্র · নেভিগেশন ম্যাপ নয়',
  'map.you': 'আপনার অবস্থান',
  'map.overview': 'অবস্থানের সারসংক্ষেপ',
  'map.wind': 'বাতাস',
  'map.tapHint': 'আবহাওয়া দেখতে মার্কারে ট্যাপ করুন',
  'map.noSaved': 'এখনো কোনো সংরক্ষিত শহর নেই। যোগ করতে একটি শহর খুঁজুন।',
  'map.addCity': 'শহর যোগ করুন',
  'map.saved': 'সংরক্ষিত শহর',
  'map.updated': 'হালনাগাদ {time}',
  'map.dayNight': 'দিন ও রাত',
  'map.day': 'দিন',
  'map.night': 'রাত',
  'map.remove': 'সরান',

  'settings.title': 'সেটিংস',
  'settings.general': 'সাধারণ',
  'settings.forecast': 'পূর্বাভাস',
  'settings.aboutSection': 'অ্যাপ',
  'settings.appearance': 'চেহারা',
  'settings.alerts': 'আবহাওয়া সতর্কতা',
  'settings.alertsSub': 'অ্যাপের ভেতরে পূর্বাভাস সতর্কতা',
  'settings.unit': 'তাপমাত্রার একক',
  'settings.location': 'অবস্থান',
  'settings.language': 'ভাষা',
  'settings.aboutApp': 'অ্যাপ সম্পর্কে',
  'settings.privacy': 'তথ্য ও গোপনীয়তা',
  'settings.privacySub': 'ক্যাশে ও অনুমতি',
  'settings.version': 'সংস্করণ {v}',
  'settings.locationOn': 'বর্তমান অবস্থান চালু আছে',
  'settings.locationOff': 'অবস্থানের অনুমতি বন্ধ',
  'settings.locationDefault': '{city} ব্যবহার হচ্ছে',

  'appearance.title': 'চেহারা',
  'appearance.responsive': 'আবহাওয়া-অনুযায়ী',
  'appearance.responsiveBody': 'আকাশ লাইভ আবহাওয়া ও স্থানীয় সময় অনুসরণ করে।',
  'appearance.light': 'সবসময় হালকা',
  'appearance.lightBody': 'শান্ত সাদা চেহারা, নরম আবহাওয়া দৃশ্য।',
  'appearance.motion': 'গতি কমান',
  'appearance.motionBody': 'কম চলমান প্রভাবসহ শান্ত দৃশ্য।',
  'appearance.preview': 'লাইভ প্রিভিউ',
  'appearance.groupScene': 'দৃশ্য',
  'appearance.groupMotion': 'গতি ও অ্যাক্সেসিবিলিটি',

  'perm.title': 'অবস্থানের অনুমতি দিন',
  'perm.body': 'আপনার বর্তমান অবস্থানের সঠিক আবহাওয়া পান।',
  'perm.note': 'অনুমতি না দিলেও যেকোনো শহর খুঁজে দেখতে পারবেন।',
  'perm.denied': 'অবস্থানের অনুমতি বন্ধ আছে',
  'perm.deniedBody':
      'বর্তমান অবস্থান ব্যবহার করতে সিস্টেম সেটিংস থেকে অনুমতি চালু করুন।',
  'perm.serviceOff': 'ডিভাইসে লোকেশন পরিষেবা বন্ধ আছে।',
  'perm.openSettings': 'সেটিংস খুলুন',
  'perm.allowAgain': 'আবার চেষ্টা করুন',

  'splash.loading': 'আপনার আকাশ প্রস্তুত হচ্ছে',

  'about.title': 'অ্যাপ সম্পর্কে',
  'about.version': 'সংস্করণ {v}',
  'about.body': 'লাইভ অবস্থা, ঘণ্টাভিত্তিক ও ৭ দিনের পূর্বাভাসসহ একটি শান্ত আবহাওয়ার অভিজ্ঞতা। তথ্য Open-Meteo থেকে আসে।',
  'about.weatherData': 'আবহাওয়ার তথ্য: Open-Meteo.com (CC BY 4.0)',
  'about.geocoding': 'শহর খোঁজ: Open-Meteo Geocoding',
  'about.builtWith': 'Flutter দিয়ে তৈরি',
  'about.licenses': 'ওপেন-সোর্স লাইসেন্স',

  'privacy.title': 'তথ্য ও গোপনীয়তা',
  'privacy.intro': 'আপনার অবস্থান এই ডিভাইসেই থাকে। শুধু আপনি যে স্থানের পূর্বাভাস দেখছেন তার জন্য Open-Meteo-তে পাঠানো হয়।',
  'privacy.storageTitle': 'ডিভাইসে সংরক্ষিত',
  'privacy.storageBody': 'সেটিংস, সংরক্ষিত শহর, সাম্প্রতিক খোঁজ ও সর্বশেষ পূর্বাভাস অফলাইনে কাজ করার জন্য ডিভাইসে রাখা হয়।',
  'privacy.clear': 'ক্যাশে তথ্য মুছুন',
  'privacy.cleared': 'ক্যাশে মুছে ফেলা হয়েছে',
  'privacy.permissionsTitle': 'অনুমতি',
  'privacy.permissionsBody': 'অবস্থান অনুমতি ঐচ্ছিক এবং অ্যাপ ব্যবহারের সময়েই ব্যবহৃত হয়। যেকোনো সময় সিস্টেম সেটিংস থেকে বন্ধ করতে পারেন।',
  'privacy.locationStatus': 'অবস্থানের অনুমতি',
  'privacy.openSettings': 'সিস্টেম সেটিংস খুলুন',

  'sheet.unit': 'তাপমাত্রার একক',
  'sheet.language': 'ভাষা',
  'sheet.location': 'অবস্থান',
  'sheet.useCurrent': 'আমার বর্তমান অবস্থান ব্যবহার করুন',
  'sheet.chooseCity': 'শহর বেছে নিন',
  'sheet.currentLocation': 'বর্তমান অবস্থান',
  'toast.locationUpdated': 'অবস্থান হালনাগাদ হয়েছে',
  'toast.locationFailed': 'অবস্থান পাওয়া যায়নি',
  'toast.usingCity': '{city} ব্যবহার হচ্ছে',

  'unit.celsius': 'সেলসিয়াস (°C)',
  'unit.fahrenheit': 'ফারেনহাইট (°F)',
  'lang.english': 'English',
  'lang.bangla': 'বাংলা',

  'compass.N': 'উত্তর',
  'compass.NE': 'উত্তর-পূর্ব',
  'compass.E': 'পূর্ব',
  'compass.SE': 'দক্ষিণ-পূর্ব',
  'compass.S': 'দক্ষিণ',
  'compass.SW': 'দক্ষিণ-পশ্চিম',
  'compass.W': 'পশ্চিম',
  'compass.NW': 'উত্তর-পশ্চিম',

  'uv.low': 'নিম্ন',
  'uv.moderate': 'মাঝারি',
  'uv.high': 'উচ্চ',
  'uv.veryHigh': 'খুব উচ্চ',
  'uv.extreme': 'চরম',
  'uv.unknown': 'অজানা',

  'err.title': 'আবহাওয়া পাওয়া যায়নি',
  'err.network': 'আবহাওয়া পরিষেবায় পৌঁছানো যায়নি।',
  'err.networkBody': 'ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
  'err.timeout': 'পরিষেবা সময়মতো উত্তর দেয়নি।',
  'err.timeoutBody': 'সংযোগ ধীর। কিছুক্ষণ পর আবার চেষ্টা করুন।',
  'err.server': 'পরিষেবা এখন উপলব্ধ নয়।',
  'err.serverBody': 'একটু পরে আবার চেষ্টা করুন।',
  'err.format': 'আবহাওয়ার তথ্য পড়া যায়নি।',
  'err.formatBody': 'পরিষেবা অপ্রত্যাশিত উত্তর দিয়েছে। আবার চেষ্টা করুন।',
  'err.canceled': 'অনুরোধ বাতিল হয়েছে।',
  'err.locationDenied': 'অবস্থানের অনুমতি দেওয়া হয়নি।',
  'err.locationOff': 'লোকেশন পরিষেবা বন্ধ আছে।',
  'err.locationUnavailable': 'বর্তমান অবস্থান পাওয়া যায়নি।',
  'err.noData': 'এখনো কোনো তথ্য নেই',
  'err.noDataBody': 'ইন্টারনেটে যুক্ত হয়ে আবার চেষ্টা করুন। পরের পূর্বাভাস এখানে সংরক্ষিত থাকবে।',
  'err.stale': 'হালনাগাদ হয়নি · সংরক্ষিত তথ্য দেখানো হচ্ছে',
};
