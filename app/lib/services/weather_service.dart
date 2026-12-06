import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

final logger = Logger();

/// The city currently selected by the user. Shared by every page so that the
/// Dashboard and the Weather page always show the same location.
final ValueNotifier<String> selectedCity = ValueNotifier<String>('Izmir');

/// Result of a current-weather request.
class WeatherData {
  final bool success;

  /// Human readable error message when [success] is false.
  final String? error;

  /// Temperature in °C.
  final double? temperature;

  /// Relative humidity in %.
  final int? humidity;

  /// Wind speed in km/h (converted from the API's m/s).
  final double? windKmh;

  const WeatherData({
    required this.success,
    this.error,
    this.temperature,
    this.humidity,
    this.windKmh,
  });

  const WeatherData.failure(String message)
      : success = false,
        error = message,
        temperature = null,
        humidity = null,
        windKmh = null;

  String get temperatureText =>
      temperature == null ? '--' : '${temperature!.toStringAsFixed(1)}°C';

  String get humidityText => humidity == null ? '--' : '$humidity%';

  String get windText =>
      windKmh == null ? '--' : '${windKmh!.toStringAsFixed(1)} km/h';
}

class WeatherService {
  /// [client] and [apiKeyOverride] can be injected in tests.
  WeatherService({http.Client? client, String? apiKeyOverride})
      : _client = client,
        _apiKey = apiKeyOverride ?? apiKey;

  final http.Client? _client;
  final String _apiKey;

  // Provided at build time, e.g. `flutter run --dart-define-from-file=.env`.
  // It is no longer bundled as a plain-text asset inside the app package.
  static const String apiKey = String.fromEnvironment('API_KEY');
  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _cacheTimeout = Duration(minutes: 10);

  // Per-city cache; only successful responses are stored.
  static final Map<String, _CacheEntry> _cache = {};

  /// Returns the current weather for [city]. A cached value younger than
  /// 10 minutes is reused unless [forceRefresh] is true.
  Future<WeatherData> getWeather(String city,
      {bool forceRefresh = false}) async {
    final key = city.toLowerCase();
    final cached = _cache[key];
    if (!forceRefresh &&
        cached != null &&
        DateTime.now().difference(cached.time) < _cacheTimeout) {
      return cached.data;
    }

    final data = await _fetch(city);
    if (data.success) {
      _cache[key] = _CacheEntry(data, DateTime.now());
    }
    return data;
  }

  Future<WeatherData> _fetch(String city) async {
    if (_apiKey.isEmpty) {
      logger.w(
          '⚠️ API_KEY tanımlı değil (--dart-define-from-file=.env ile çalıştırın)');
      return const WeatherData.failure('API key is not configured');
    }

    // Uri.https encodes the query parameters (city names with spaces,
    // non-ASCII characters, '&', etc.).
    final url = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'q': city,
      'appid': _apiKey,
      'units': 'metric',
    });

    try {
      final response =
          await (_client?.get(url) ?? http.get(url)).timeout(_timeout);

      if (response.statusCode != 200) {
        logger.e('Weather API error ${response.statusCode} for $city');
        return WeatherData.failure(
            'Weather service error (${response.statusCode})');
      }

      final data = jsonDecode(response.body);
      final main = data is Map ? data['main'] : null;
      if (main is! Map) {
        return const WeatherData.failure('Unexpected weather data');
      }

      final temp = main['temp'];
      final humidity = main['humidity'];
      final windMs = data['wind']?['speed'];

      return WeatherData(
        success: true,
        temperature: temp is num ? temp.toDouble() : null,
        humidity: humidity is num ? humidity.round() : null,
        // units=metric returns wind speed in m/s; 1 m/s = 3.6 km/h.
        windKmh: windMs is num ? windMs * 3.6 : null,
      );
    } catch (e) {
      logger.e('Weather request failed for $city: $e');
      return const WeatherData.failure('Could not reach weather service');
    }
  }
}

class _CacheEntry {
  final WeatherData data;
  final DateTime time;

  _CacheEntry(this.data, this.time);
}
