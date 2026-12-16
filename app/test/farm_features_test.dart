import 'dart:convert';

import 'package:farmweatherapp/main.dart' as app;
import 'package:farmweatherapp/pages/dashboard_page.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/farm_advice.dart';
import 'package:farmweatherapp/services/frost_alerts.dart';
import 'package:farmweatherapp/services/location_service.dart';
import 'package:farmweatherapp/services/weather_service.dart';
import 'package:farmweatherapp/widgets/current_weather.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final now = () {
  final t = DateTime.now().toUtc();
  return DateTime.utc(t.year, t.month, t.day, t.hour);
}();

/// Eight 3-hour periods starting at [now], in a UTC+3 city.
Map<String, dynamic> forecastJson({
  List<double>? temps,
  List<double>? pops,
  double windMs = 2,
}) => {
  'city': {'timezone': 10800},
  'list': [
    for (var i = 0; i < 16; i++)
      {
        'dt': now.millisecondsSinceEpoch ~/ 1000 + i * 10800,
        'main': {'temp': temps == null ? 12.0 : temps[i % temps.length]},
        'pop': pops == null ? 0.0 : pops[i % pops.length],
        'wind': {'speed': windMs},
      },
  ],
};

const observationJson = {
  'main': {'temp': 11.0, 'humidity': 70},
  'wind': {'speed': 2},
};

List<ForecastPeriod> periods({
  List<double>? temps,
  List<double>? pops,
  double windMs = 2,
}) {
  final data = forecastJson(temps: temps, pops: pops, windMs: windMs);
  return [
    for (final item in data['list'])
      ForecastPeriod(
        DateTime.fromMillisecondsSinceEpoch(
          item['dt'] * 1000,
          isUtc: true,
        ).add(const Duration(hours: 3)),
        item['main']['temp'],
        ((item['pop'] as double) * 100).round(),
        utcTime: DateTime.fromMillisecondsSinceEpoch(
          item['dt'] * 1000,
          isUtc: true,
        ),
        windKmh: windMs * 3.6,
      ),
  ];
}

Advice adviceFor(String activity, List<Advice> items) =>
    items.singleWhere((a) => a.activity == activity);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
    selectedCity.value = 'Izmir';
  });

  group('offline copies', () {
    test('the last good observation is shown when the service fails', () async {
      var fail = false;
      WeatherService service() => WeatherService(
        apiKeyOverride: 'k',
        client: MockClient(
          (r) async => fail
              ? http.Response('{}', 503)
              : http.Response(jsonEncode(observationJson), 200),
        ),
      );
      final fresh = await service().getWeather('Konya');
      expect(fresh.offlineSince, isNull);
      fail = true;
      final offline = await service().getWeather('Konya');
      expect(offline.success, isTrue);
      expect(offline.temperatureText, '11.0°C');
      expect(offline.offlineSince, isNotNull);
      // Other places have no copy.
      expect((await service().getWeather('Bursa')).success, isFalse);
    });

    test('the forecast falls back too, and old copies expire', () async {
      var fail = false;
      final service = WeatherService(
        apiKeyOverride: 'k',
        client: MockClient(
          (r) async => fail
              ? throw http.ClientException('offline')
              : http.Response(jsonEncode(forecastJson()), 200),
        ),
      );
      expect((await service.loadForecast('Adana')).offlineSince, isNull);
      fail = true;
      final offline = await service.loadForecast('Adana');
      expect(offline.offlineSince, isNotNull);
      expect(offline.periods, hasLength(16));

      // Age the saved copy past the limit.
      final key = 'offline_weather';
      final copies = jsonDecode(
        (await SharedPreferences.getInstance()).getString(key)!,
      );
      copies['forecast|Adana']['at'] = DateTime.now()
          .toUtc()
          .subtract(offlineCopyLimit + const Duration(hours: 1))
          .toIso8601String();
      SharedPreferences.setMockInitialValues({key: jsonEncode(copies)});
      await AppStorage.init();
      await expectLater(service.loadForecast('Adana'), throwsA(anything));
    });

    test('only the newest copies are kept', () async {
      for (var i = 0; i < 14; i++) {
        await AppStorage.saveOfflineCopy('weather|place$i', '{}');
      }
      expect(AppStorage.loadOfflineCopy('weather|place13'), isNotNull);
      final kept = [
        for (var i = 0; i < 14; i++)
          if (AppStorage.loadOfflineCopy('weather|place$i') != null) i,
      ];
      expect(kept, hasLength(12));
    });

    test('works without initialized storage', () async {
      final service = WeatherService(
        apiKeyOverride: 'k',
        client: MockClient(
          (r) async => http.Response(jsonEncode(observationJson), 200),
        ),
      );
      expect((await service.getWeather('Hatay')).success, isTrue);
    });
  });

  group('device location', () {
    test('geo places are rounded and validated', () {
      expect(geoPlace(38.41899, 27.12871), 'geo:38.42,27.13');
      expect(parseGeoPlace('geo:38.42,27.13'), (38.42, 27.13));
      expect(parseGeoPlace('geo:-33.9,-70.66'), (-33.9, -70.66));
      expect(parseGeoPlace('Izmir'), isNull);
      expect(parseGeoPlace('geo:95,10'), isNull);
      expect(parseGeoPlace('geo:38.4211,27'), isNull);
    });

    test('a geo place is requested by coordinates', () async {
      final urls = <Uri>[];
      final service = WeatherService(
        apiKeyOverride: 'k',
        client: MockClient((r) async {
          urls.add(r.url);
          return http.Response(jsonEncode(observationJson), 200);
        }),
      );
      await service.getWeather('geo:38.42,27.13');
      expect(urls.single.queryParameters['lat'], '38.42');
      expect(urls.single.queryParameters['lon'], '27.13');
      expect(urls.single.queryParameters.containsKey('q'), isFalse);
    });

    test('a saved location is restored at startup', () async {
      await AppStorage.saveSelectedCity('geo:38.42,27.13');
      await app.restoreFarmSession();
      expect(selectedCity.value, 'geo:38.42,27.13');
    });

    testWidgets('Use my location selects and saves the device place', (
      t,
    ) async {
      final original = deviceLocator;
      addTearDown(() => deviceLocator = original);
      deviceLocator = () async => 'geo:38.42,27.13';
      await pumpDashboard(t);
      await t.tap(find.text('Izmir').first);
      await t.pumpAndSettle();
      await t.tap(find.text('📍 Use my location').last);
      await t.pumpAndSettle();
      expect(selectedCity.value, 'geo:38.42,27.13');
      expect(AppStorage.loadSelectedCity(), 'geo:38.42,27.13');
      expect(find.text('Current weather (My location)'), findsOneWidget);
    });

    testWidgets('a refused permission keeps the city and explains why', (
      t,
    ) async {
      final original = deviceLocator;
      addTearDown(() => deviceLocator = original);
      deviceLocator = () async =>
          throw const LocationFailure('Location permission was denied');
      await pumpDashboard(t);
      await t.tap(find.text('Izmir').first);
      await t.pumpAndSettle();
      await t.tap(find.text('📍 Use my location').last);
      await t.pumpAndSettle();
      expect(selectedCity.value, 'Izmir');
      expect(find.text('Location permission was denied'), findsOneWidget);
    });
  });

  group('advice', () {
    test('calm, dry weather is good for everything', () {
      final items = farmAdvice(periods: periods(), now: now, crop: 'Olive');
      expect(items.map((a) => a.level), everyElement(AdviceLevel.good));
    });

    test('rain soon blocks spraying and field work, postpones irrigation', () {
      final items = farmAdvice(
        periods: periods(pops: [0.8]),
        now: now,
        crop: 'Olive',
      );
      expect(adviceFor('Spraying', items).level, AdviceLevel.bad);
      expect(adviceFor('Irrigation', items).level, AdviceLevel.bad);
      expect(adviceFor('Field work', items).level, AdviceLevel.bad);
      expect(adviceFor('Spraying', items).values['p'], '80');
    });

    test('strong wind blocks spraying', () {
      final items = farmAdvice(
        periods: periods(),
        now: now,
        currentWindKmh: 30,
      );
      expect(adviceFor('Spraying', items).level, AdviceLevel.bad);
      expect(adviceFor('Spraying', items).values['w'], '30');
    });

    test('heat asks for early or late irrigation', () {
      final items = farmAdvice(
        periods: periods(temps: [33]),
        now: now,
      );
      expect(adviceFor('Irrigation', items).level, AdviceLevel.caution);
    });

    test('frost depends on the crop threshold', () {
      final cold = periods(temps: [5, 1, -1, 4]);
      expect(
        adviceFor(
          'Frost',
          farmAdvice(periods: cold, now: now, crop: 'Tomato'),
        ).level,
        AdviceLevel.bad,
      );
      expect(
        adviceFor(
          'Frost',
          farmAdvice(periods: cold, now: now, crop: 'Olive'),
        ).level,
        AdviceLevel.caution,
      );
      expect(frostThresholdFor('Zeytin'), -3);
      expect(frostThresholdFor('Unknown'), defaultFrostThreshold);
    });

    test('a stale forecast gives no advice', () {
      expect(
        farmAdvice(periods: periods(), now: now.add(const Duration(days: 4))),
        isEmpty,
      );
    });

    testWidgets('the Dashboard shows advice for the active crop', (t) async {
      await pumpDashboard(t, forecast: forecastJson(pops: [0.9]));
      expect(find.text('Is today suitable?'), findsOneWidget);
      expect(
        find.text('For Olive · frost threshold -3 °C (approx.)'),
        findsOneWidget,
      );
      expect(find.text('Rain likely within 6 hours (90%)'), findsOneWidget);
      expect(find.byIcon(Icons.cancel), findsWidgets);
    });
  });

  group('frost alerts', () {
    Future<List<String>> check({
      required Map<String, dynamic> forecast,
      bool fail = false,
    }) async {
      final sent = <String>[];
      await runFrostCheck(
        service: WeatherService(
          apiKeyOverride: 'k',
          client: MockClient(
            (r) async => fail
                ? http.Response('{}', 503)
                : http.Response(jsonEncode(forecast), 200),
          ),
        ),
        now: now,
        notify: (title, body) async => sent.add('$title|$body'),
      );
      return sent;
    }

    test('nothing is sent while alerts are off', () async {
      expect(await check(forecast: forecastJson(temps: [-5])), isEmpty);
    });

    test('frost is announced once per place and day', () async {
      await AppStorage.saveFrostAlertsEnabled(true);
      await AppStorage.saveSelectedCity('Konya');
      final cold = forecastJson(temps: [4, -4, 3]);
      final first = await check(forecast: cold);
      expect(first, hasLength(1));
      expect(first.single, startsWith('Frost risk · Konya|-4.0 °C expected'));
      expect(first.single, contains('for Olive (threshold -3 °C)'));
      expect(await check(forecast: cold), isEmpty);
    });

    test('mild weather and offline copies send nothing', () async {
      await AppStorage.saveFrostAlertsEnabled(true);
      expect(await check(forecast: forecastJson(temps: [2])), isEmpty);
      // Save a cold forecast, then go offline: the old copy must not alert.
      await AppStorage.saveCrops([
        {'name': 'Tomato', 'hectares': 1.0},
      ]);
      await AppStorage.saveSelectedCrop('Tomato');
      await AppStorage.saveLastFrostAlert('');
      expect(
        await check(forecast: forecastJson(temps: [1]), fail: true),
        isEmpty,
      );
    });

    test('the Turkish notification text is filled in', () async {
      await AppStorage.saveFrostAlertsEnabled(true);
      await AppStorage.saveLanguage('tr');
      await AppStorage.saveSelectedCity('geo:38.42,27.13');
      final sent = await check(forecast: forecastJson(temps: [-6]));
      expect(sent.single, startsWith('Don riski · Konumum|'));
      expect(sent.single, contains('Zeytin için'));
      expect(sent.single, isNot(contains('{')));
    });
  });
}

Future<void> pumpDashboard(
  WidgetTester t, {
  Map<String, dynamic>? forecast,
}) async {
  t.view.physicalSize = const Size(1200, 2400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final controller = WeatherController(
    service: WeatherService(
      apiKeyOverride: 'k',
      client: MockClient(
        (r) async => http.Response(
          jsonEncode(
            r.url.path.endsWith('forecast')
                ? forecast ?? forecastJson()
                : observationJson,
          ),
          200,
        ),
      ),
    ),
  );
  addTearDown(controller.dispose);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: WeatherScope(
          controller: controller,
          child: const DashboardPage(),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}
