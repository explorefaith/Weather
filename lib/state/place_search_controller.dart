import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/weather_api_exception.dart';
import '../domain/models/place.dart';
import 'providers.dart';

enum SearchStatus { idle, loading, success, empty, error }

@immutable
class PlaceSearchState {
  const PlaceSearchState({
    this.query = '',
    this.status = SearchStatus.idle,
    this.results = const [],
    this.error,
  });

  final String query;
  final SearchStatus status;
  final List<Place> results;
  final WeatherApiException? error;

  bool get isIdle => status == SearchStatus.idle;

  static const Object _unset = Object();

  PlaceSearchState copyWith({
    String? query,
    SearchStatus? status,
    List<Place>? results,
    Object? error = _unset,
  }) {
    return PlaceSearchState(
      query: query ?? this.query,
      status: status ?? this.status,
      results: results ?? this.results,
      error: identical(error, _unset)
          ? this.error
          : error as WeatherApiException?,
    );
  }
}

/// Debounced place search. A new keystroke cancels the previous request and
/// responses that arrive late are ignored.
class PlaceSearchController extends Notifier<PlaceSearchState> {
  static const Duration debounce = Duration(milliseconds: 380);

  Timer? _timer;
  int _requestToken = 0;
  bool _disposed = false;

  @override
  PlaceSearchState build() {
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
      _requestToken++;
    });
    return const PlaceSearchState();
  }

  void _emit(PlaceSearchState next) {
    if (_disposed) return;
    state = next;
  }

  /// Called on every text change. Empty text returns to the idle state.
  void onQueryChanged(String raw) {
    _timer?.cancel();
    final query = raw.trim();
    if (query.isEmpty) {
      _requestToken++;
      _emit(const PlaceSearchState());
      return;
    }
    _emit(
      PlaceSearchState(
        query: raw,
        status: SearchStatus.loading,
        results: state.results,
      ),
    );
    _timer = Timer(debounce, () => _run(query, raw));
  }

  /// Called when the user presses the keyboard search key.
  void submit(String raw) {
    _timer?.cancel();
    final query = raw.trim();
    if (query.isEmpty) return;
    _emit(
      PlaceSearchState(
        query: raw,
        status: SearchStatus.loading,
        results: state.results,
      ),
    );
    _run(query, raw);
  }

  Future<void> retry() async {
    final query = state.query.trim();
    if (query.isEmpty) return;
    _emit(state.copyWith(status: SearchStatus.loading, error: null));
    await _run(query, state.query);
  }

  Future<void> _run(String query, String rawQuery) async {
    final token = ++_requestToken;
    try {
      final results = await ref.read(placesRepositoryProvider).search(query);
      if (token != _requestToken) return;
      _emit(
        PlaceSearchState(
          query: rawQuery,
          status: results.isEmpty ? SearchStatus.empty : SearchStatus.success,
          results: results,
        ),
      );
    } on WeatherApiException catch (error) {
      if (token != _requestToken) return;
      _emit(
        PlaceSearchState(
          query: rawQuery,
          status: SearchStatus.error,
          error: error,
        ),
      );
    } catch (_) {
      if (token != _requestToken) return;
      _emit(
        PlaceSearchState(
          query: rawQuery,
          status: SearchStatus.error,
          error: const WeatherApiException(ApiErrorKind.network),
        ),
      );
    }
  }

  void clear() {
    _timer?.cancel();
    _requestToken++;
    _emit(const PlaceSearchState());
  }
}
