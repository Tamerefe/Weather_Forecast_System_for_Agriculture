import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:farmweatherapp/services/weather_service.dart';

void main() {
  late List<Uri> requests;
  late int statusCode;

  WeatherService createService() {
    final client = MockClient((request) async {
      requests.add(request.url);
      return http.Response(
        jsonEncode({
          'main': {'temp': 21.456, 'humidity': 60},
          'wind': {'speed': 5},
        }),
        statusCode,
      );
    });
    return WeatherService(client: client, apiKeyOverride: 'test-key');
  }

  setUp(() {
    requests = [];
    statusCode = 200;
  });

  test('parses the response and converts wind from m/s to km/h', () async {
    final data = await createService().getWeather('Konya');

    expect(data.success, isTrue);
    expect(data.temperatureText, '21.5°C');
    expect(data.humidityText, '60%');
    expect(data.windText, '18.0 km/h'); // 5 m/s * 3.6
  });

  test('encodes the city name in the query string', () async {
    await createService().getWeather('Şanlıurfa & X');

    expect(requests.single.queryParameters['q'], 'Şanlıurfa & X');
    expect(requests.single.queryParameters['units'], 'metric');
  });

  test('caches successful responses per city', () async {
    final service = createService();

    await service.getWeather('Mersin');
    await service.getWeather('Mersin');
    expect(requests, hasLength(1));

    await service.getWeather('Mersin', forceRefresh: true);
    expect(requests, hasLength(2));

    await service.getWeather('Samsun');
    expect(requests, hasLength(3));
  });

  test('does not cache failures', () async {
    statusCode = 500;
    final service = createService();

    final first = await service.getWeather('Trabzon');
    await service.getWeather('Trabzon');

    expect(first.success, isFalse);
    expect(first.error, contains('500'));
    expect(first.temperatureText, '--');
    expect(requests, hasLength(2));
  });

  test('reports a missing API key without making a request', () async {
    final data = await WeatherService(apiKeyOverride: '').getWeather('Izmir');

    expect(data.success, isFalse);
    expect(data.error, 'API key is not configured');
  });
}
