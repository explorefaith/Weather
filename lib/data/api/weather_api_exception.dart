/// Categories of failures the weather data layer can report.
enum ApiErrorKind { network, timeout, server, format, canceled }

/// Error raised by the API client or the response mapper.
class WeatherApiException implements Exception {
  const WeatherApiException(this.kind, {this.statusCode, this.message});

  final ApiErrorKind kind;
  final int? statusCode;
  final String? message;

  /// Localisation key for the short title.
  String get titleKey => switch (kind) {
    ApiErrorKind.network => 'err.network',
    ApiErrorKind.timeout => 'err.timeout',
    ApiErrorKind.server => 'err.server',
    ApiErrorKind.format => 'err.format',
    ApiErrorKind.canceled => 'err.canceled',
  };

  /// Localisation key for the supporting line.
  String get bodyKey => switch (kind) {
    ApiErrorKind.network => 'err.networkBody',
    ApiErrorKind.timeout => 'err.timeoutBody',
    ApiErrorKind.server => 'err.serverBody',
    ApiErrorKind.format => 'err.formatBody',
    ApiErrorKind.canceled => 'err.canceled',
  };

  @override
  String toString() =>
      'WeatherApiException(${kind.name}${statusCode == null ? '' : ', $statusCode'}${message == null ? '' : ', $message'})';
}
