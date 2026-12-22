import '../../domain/models/place.dart';
import '../api/open_meteo_client.dart';

/// Searches places through the geocoding API and keeps a small in-memory memo
/// so repeated keystrokes do not hit the network twice for the same query.
class PlacesRepository {
  PlacesRepository(this._client);

  final OpenMeteoClient _client;
  final Map<String, List<Place>> _memo = {};

  static const int _maxEntries = 24;

  Future<List<Place>> search(String query) async {
    final key = query.trim().toLowerCase();
    if (key.isEmpty) return const [];
    final cached = _memo[key];
    if (cached != null) return cached;
    final results = List<Place>.unmodifiable(
      await _client.searchPlaces(key, language: 'en'),
    );
    if (_memo.length >= _maxEntries) {
      _memo.remove(_memo.keys.first);
    }
    _memo[key] = results;
    return results;
  }

  void clearMemo() => _memo.clear();
}
