import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import '../app_config.dart';
import 'app_storage.dart';

final logger = Logger();

/// The city currently selected by the user. Shared by every page so that the
/// Dashboard and the Weather page always show the same location.
final ValueNotifier<String> selectedCity = ValueNotifier<String>('Izmir');

/// Device locations are stored as `geo:<lat>,<lon>`, rounded to two decimals
/// (about 1 km) so the exact position never leaves the phone.
String geoPlace(double lat, double lon) =>
    'geo:${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)}';

/// Returns `(lat, lon)` for a `geo:` place, or null for a city name.
(double, double)? parseGeoPlace(String place) {
  final match = RegExp(
    r'^geo:(-?\d{1,2}(?:\.\d{1,2})?),(-?\d{1,3}(?:\.\d{1,2})?)$',
  ).firstMatch(place);
  if (match == null) return null;
  final lat = double.parse(match.group(1)!);
  final lon = double.parse(match.group(2)!);
  if (lat.abs() > 90 || lon.abs() > 180) return null;
  return (lat, lon);
}

/// Offline copies older than this are not shown.
const Duration offlineCopyLimit = Duration(days: 7);

/// Result of a current-weather request.
class WeatherData {
  final bool success;
  final DateTime? observedAt;
  final String? condition;

  /// Human readable error message when [success] is false.
  final String? error;

  /// Set when the service could not be reached and this is the last saved
  /// observation; the time it was saved.
  final DateTime? offlineSince;

  /// Temperature in °C.
  final double? temperature;

  /// Relative humidity in %.
  final int? humidity;

  /// Wind speed in km/h (converted from the API's m/s).
  final double? windKmh;

  const WeatherData({
    required this.success,
    this.observedAt,
    this.condition,
    this.error,
    this.offlineSince,
    this.temperature,
    this.humidity,
    this.windKmh,
  });

  const WeatherData.failure(String message)
    : observedAt = null,
      condition = null,
      offlineSince = null,
      success = false,
      error = message,
      temperature = null,
      humidity = null,
      windKmh = null;

  WeatherData asOffline(DateTime savedAt) => WeatherData(
    success: success,
    observedAt: observedAt,
    condition: condition,
    offlineSince: savedAt,
    temperature: temperature,
    humidity: humidity,
    windKmh: windKmh,
  );

  String get temperatureText =>
      temperature == null ? '--' : '${temperature!.toStringAsFixed(1)}°C';

  String get humidityText => humidity == null ? '--' : '$humidity%';

  String get windText =>
      windKmh == null ? '--' : '${windKmh!.toStringAsFixed(1)} km/h';
}

class WeatherService {
  /// [client] and [apiKeyOverride] can be injected in tests.
  WeatherService({
    this._client,
    String? apiKeyOverride,
    String? proxyOverride,
    this.offlineCopies = true,
  }) : _apiKey = apiKeyOverride ?? apiKey,
       _proxy =
           proxyOverride ?? const String.fromEnvironment('WEATHER_PROXY_URL');

  /// Whether results are saved for offline use. Only a few copies fit on the
  /// device, so screens that browse many places turn this off.
  final bool offlineCopies;

  final http.Client? _client;
  final String _apiKey;
  final String _proxy;

  // Provided at build time, e.g. `flutter run --dart-define-from-file=.env`.
  // It is no longer bundled as a plain-text asset inside the app package.
  static const String apiKey = kDebugMode
      ? String.fromEnvironment('API_KEY')
      : '';
  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _cacheTimeout = Duration(minutes: 10);

  // Per-city cache; only successful responses are stored.
  final Map<String, _CacheEntry> _cache = {};

  final Map<String, Future<WeatherData>> _pending = {};

  /// Returns the current weather for [city]. A cached value younger than
  /// 10 minutes is reused unless [forceRefresh] is true.
  Future<WeatherData> getWeather(
    String city, {
    bool forceRefresh = false,
  }) async {
    // Descriptions come in the app language, so cache per language too.
    final key = '${city.toLowerCase()}|${AppStorage.language}';
    final pending = _pending[key];
    if (pending != null) return pending;
    final cached = _cache[key];
    if (!forceRefresh &&
        cached != null &&
        DateTime.now().difference(cached.time) < _cacheTimeout) {
      return cached.data;
    }

    return _pending.putIfAbsent(
      key,
      () => _fetchAndCache(city, key).whenComplete(() {
        _pending.remove(key);
      }),
    );
  }

  Future<WeatherData> _fetchAndCache(String city, String key) async {
    final data = await _fetch(city);
    if (data.success) {
      _cache[key] = _CacheEntry(data, DateTime.now());
    }
    return data;
  }

  /// Fetches [endpoint] for [place]. A successful body is saved on the
  /// device; when the request fails, the saved copy (if recent) is returned
  /// together with the time it was saved.
  Future<(dynamic, DateTime?)> _request(String place, String endpoint) async {
    final offlineKey = '$endpoint|$place';
    try {
      final body = await _fetchBody(place, endpoint);
      final data = jsonDecode(body);
      _parsers[endpoint]!(data);
      try {
        if (offlineCopies) await AppStorage.saveOfflineCopy(offlineKey, body);
      } catch (_) {
        // A full or failing device store must not hide fresh data.
      }
      return (data, null);
    } catch (error) {
      final copy = offlineCopies
          ? AppStorage.loadOfflineCopy(offlineKey)
          : null;
      if (copy != null &&
          DateTime.now().toUtc().difference(copy.savedAt) < offlineCopyLimit) {
        try {
          final data = jsonDecode(copy.body);
          _parsers[endpoint]!(data);
          return (data, copy.savedAt);
        } catch (_) {
          // Fall through to the original error.
        }
      }
      rethrow;
    }
  }

  late final Map<String, void Function(dynamic)> _parsers = {
    'weather': (data) {
      final result = _parseObservation(data);
      if (!result.success) throw _WeatherError(result.error!);
    },
    'forecast': (data) => _parseForecast(data),
  };

  Future<String> _fetchBody(String place, String endpoint) async {
    if (_proxy.isEmpty && _apiKey.isEmpty) {
      throw const _WeatherError('API key is not configured');
    }
    final geo = cityCoordinates[place] ?? parseGeoPlace(place);
    final location = {
      ...geo == null
          ? {'q': place}
          : {'lat': geo.$1.toString(), 'lon': geo.$2.toString()},
      // Weather descriptions ("clear sky" / "açık") in the app language.
      'lang': AppStorage.language,
    };
    final url = _proxy.isEmpty
        ? Uri.https('api.openweathermap.org', '/data/2.5/$endpoint', {
            ...location,
            'units': 'metric',
            'appid': _apiKey,
          })
        : Uri.parse('$_proxy/$endpoint').replace(queryParameters: location);
    final response = await (_client?.get(url) ?? http.get(url)).timeout(
      _timeout,
    );
    if (response.statusCode != 200) {
      throw _WeatherError('Weather service error (${response.statusCode})');
    }
    return utf8.decode(response.bodyBytes);
  }

  Future<List<ForecastPeriod>> forecast(String place) async =>
      (await loadForecast(place)).periods;

  /// The forecast for [place], or the last saved forecast when offline.
  Future<ForecastResult> loadForecast(String place) async {
    final (data, savedAt) = await _request(place, 'forecast');
    final latitude = data['city']?['coord']?['lat'];
    return ForecastResult(
      _parseForecast(data),
      offlineSince: savedAt,
      latitude: latitude is num && latitude.abs() <= 90
          ? latitude.toDouble()
          : null,
    );
  }

  List<ForecastPeriod> _parseForecast(dynamic data) {
    if (data is! Map) throw const FormatException('Missing forecast');
    final list = data['list'];
    final offset = data['city']?['timezone'];
    if (list is! List || offset is! int) {
      throw const FormatException('Missing forecast');
    }
    final periods = <ForecastPeriod>[];
    for (final item in list) {
      if (item is! Map || item['dt'] is! int || item['main'] is! Map) continue;
      final temp = item['main']['temp'];
      if (temp is! num || !temp.isFinite) continue;
      final time = DateTime.fromMillisecondsSinceEpoch(
        item['dt'] * 1000,
        isUtc: true,
      );
      final pop = item['pop'];
      final wind = item['wind'] is Map ? item['wind']['speed'] : null;
      final rain = item['rain'] is Map ? item['rain']['3h'] : null;
      periods.add(
        ForecastPeriod(
          time.add(Duration(seconds: offset)),
          temp.toDouble(),
          pop is num && pop >= 0 && pop <= 1 ? (pop * 100).round() : null,
          utcTime: time,
          windKmh: wind is num && wind.isFinite && wind >= 0
              ? wind * 3.6
              : null,
          rainMm: rain is num && rain.isFinite && rain > 0
              ? rain.toDouble()
              : 0,
        ),
      );
    }
    if (periods.isEmpty) throw const FormatException('Empty forecast');
    return periods;
  }

  Future<WeatherData> _fetch(String city) async {
    try {
      final (data, savedAt) = await _request(city, 'weather');
      final result = _parseObservation(data);
      return savedAt == null ? result : result.asOffline(savedAt);
    } on _WeatherError catch (e) {
      return WeatherData.failure(e.message);
    } catch (e) {
      logger.e('Weather request failed for $city (${e.runtimeType})');
      return const WeatherData.failure('Could not reach weather service');
    }
  }

  WeatherData _parseObservation(dynamic data) {
    final main = data is Map ? data['main'] : null;
    if (main is! Map) {
      return const WeatherData.failure('Unexpected weather data');
    }

    final temp = main['temp'];
    final humidity = main['humidity'];
    final windMs = data['wind']?['speed'];

    if (temp is! num ||
        !temp.isFinite ||
        humidity is! num ||
        !humidity.isFinite ||
        humidity < 0 ||
        humidity > 100 ||
        windMs is! num ||
        !windMs.isFinite ||
        windMs < 0) {
      return const WeatherData.failure('Incomplete weather observation');
    }
    final conditions = data['weather'];
    final description =
        conditions is List && conditions.isNotEmpty && conditions.first is Map
        ? conditions.first['description']
        : null;
    final seconds = data['dt'];
    return WeatherData(
      observedAt: seconds is int
          ? DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true)
          : null,
      condition: description is String ? description : null,
      success: true,
      temperature: temp.toDouble(),
      humidity: humidity.round(),
      // units=metric returns wind speed in m/s; 1 m/s = 3.6 km/h.
      windKmh: windMs * 3.6,
    );
  }
}

class _CacheEntry {
  final WeatherData data;
  final DateTime time;

  _CacheEntry(this.data, this.time);
}

class ForecastPeriod {
  const ForecastPeriod(
    this.cityTime,
    this.temperature,
    this.rainChance, {
    this._utcTime,
    this.windKmh,
    this.rainMm = 0,
  });

  /// Wall-clock time in the forecast location (stored with UTC fields).
  final DateTime cityTime;
  final DateTime? _utcTime;

  /// The actual moment of this period.
  DateTime get utcTime => _utcTime ?? cityTime;
  final double temperature;
  final int? rainChance;

  /// Wind speed in km/h, when the provider reports it.
  final double? windKmh;

  /// Expected rain in the 3 hours, in mm.
  final double rainMm;
}

class ForecastResult {
  const ForecastResult(this.periods, {this.offlineSince, this.latitude});
  final List<ForecastPeriod> periods;

  /// Latitude of the forecast location, when the provider reports it.
  final double? latitude;

  /// Set when this is the last saved forecast shown while offline.
  final DateTime? offlineSince;
}

class _WeatherError implements Exception {
  const _WeatherError(this.message);
  final String message;
}
