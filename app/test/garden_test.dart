import 'dart:convert';

import 'package:farmweatherapp/main.dart' as app;
import 'package:farmweatherapp/pages/crop_page.dart';
import 'package:farmweatherapp/pages/farmer_community_page.dart';
import 'package:farmweatherapp/pages/weather_page.dart';
import 'package:farmweatherapp/pages/profile_page.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/area_unit.dart';
import 'package:farmweatherapp/services/frost_alerts.dart';
import 'package:farmweatherapp/services/gardens.dart';
import 'package:farmweatherapp/services/irrigation_alerts.dart';
import 'package:farmweatherapp/services/location_service.dart';
import 'package:farmweatherapp/services/water_budget.dart';
import 'package:farmweatherapp/services/weather_service.dart';
import 'package:farmweatherapp/widgets/current_weather.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const olives = 'geo:35.20,32.99';
const lemons = 'geo:35.34,33.32';

/// Five days of 3-hour periods starting at [from].
Map<String, dynamic> forecast(
  DateTime from, {
  double min = 10,
  double max = 20,
  double pop = 0,
  double rain = 0,
}) => {
  'city': {
    'timezone': 0,
    'coord': {'lat': 35.2, 'lon': 33.0},
  },
  'list': [
    for (var i = 0; i < 40; i++)
      {
        'dt': from.millisecondsSinceEpoch ~/ 1000 + i * 10800,
        'main': {'temp': i.isEven ? min : max},
        'pop': pop,
        if (rain > 0) 'rain': {'3h': rain},
      },
  ],
};

/// Answers with the body that [body] returns for a latitude; null is an error.
WeatherService service(Map<String, dynamic>? Function(String? lat) body) =>
    WeatherService(
      apiKeyOverride: 'k',
      client: MockClient((r) async {
        final data = body(r.url.queryParameters['lat']);
        return data == null
            ? http.Response('{}', 503)
            : http.Response(jsonEncode(data), 200);
      }),
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
    selectedCity.value = 'Izmir';
    await AppStorage.saveCrops([
      {'name': 'Olive', 'hectares': 2.0},
      {'name': 'Lemon', 'hectares': 1.0},
    ]);
  });

  group('gardens', () {
    test('choosing a crop moves the forecast to its garden', () async {
      await selectCrop('Olive');
      await setGardenPlace('Lemon', lemons);
      // The garden of a crop that is not active changes nothing yet.
      expect(selectedCity.value, 'Izmir');
      await selectCrop('Lemon');
      expect(selectedCity.value, lemons);
      expect(savedPlace, lemons);
      // Olive has no place of its own, so the place stays.
      await selectCrop('Olive');
      expect(selectedCity.value, lemons);
    });

    test('places survive a restart, a new area and can be removed', () async {
      await setGardenPlace('Olive', olives);
      await AppStorage.upsertCrop('Olive', 5);
      await AppStorage.init();
      expect(gardenPlace('Olive'), olives);
      await setGardenPlace('Olive', null);
      expect(gardenPlace('Olive'), isNull);
      expect(AppStorage.farmCrops.first['hectares'], 5);
    });

    test('an unreadable place is ignored', () async {
      await AppStorage.saveGardenPlace('Olive', 'geo:999,1');
      expect(gardenPlace('Olive'), isNull);
    });

    testWidgets('the Crop page saves the garden location', (t) async {
      t.view.physicalSize = const Size(1200, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      deviceLocator = () async => olives;
      addTearDown(() => deviceLocator = locateDevice);
      final now = DateTime.now().toUtc();
      final controller = WeatherController(
        service: service(
          (_) => forecast(DateTime.utc(now.year, now.month, now.day + 1)),
        ),
      );
      addTearDown(controller.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeatherScope(controller: controller, child: CropPage()),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.text('Not set · uses the place on the Dashboard'),
        findsOneWidget,
      );
      expect(find.text('irrigation for 7 days with drip'), findsOneWidget);
      await t.tap(find.text('Garden location'));
      await t.pumpAndSettle();
      await t.tap(find.textContaining('Use my current location'));
      await t.pumpAndSettle();
      expect(find.text('35.20, 32.99'), findsOneWidget);
      expect(selectedCity.value, olives);
      expect(find.text('irrigation for 7 days with drip'), findsOneWidget);
    });

    test('frost is checked for every garden with its own threshold', () async {
      await setGardenPlace('Olive', olives);
      await setGardenPlace('Lemon', lemons);
      await AppStorage.saveFrostAlertsEnabled(true);
      final now = DateTime.now().toUtc();
      final sent = <String>[];
      Future<void> check(double? oliveMin) => runFrostCheck(
        service: service(
          (lat) => lat == '35.2'
              ? (oliveMin == null ? null : forecast(now, min: oliveMin))
              : forecast(now, min: -1),
        ),
        now: now,
        notify: (title, body) async => sent.add('$title|$body'),
      );
      // The olive garden cannot be reached; the lemons are still announced.
      await check(null);
      expect(sent.single, startsWith('Frost risk · Lemon garden|'));
      await check(-5);
      expect(sent, hasLength(2));
      expect(sent.last, startsWith('Frost risk · Olive garden|'));
      await check(-5);
      expect(sent, hasLength(2));
    });
  });

  group('water budget', () {
    test('radiation matches FAO-56 example 8', () {
      expect(extraterrestrialRadiation(-20, 246), closeTo(13.1, 0.05));
    });

    Future<WaterBudget?> budget(
      String crop, {
      int month = 7,
      double rain = 0,
      double hectares = 1,
    }) async {
      final from = DateTime.utc(2026, month, 1);
      final result = await service(
        (_) => forecast(from, min: 20, max: 34, rain: rain),
      ).loadForecast('Izmir');
      return weeklyWaterBudget(
        forecast: result,
        now: from,
        crop: crop,
        hectares: hectares,
      );
    }

    test('follows crop, area and rain', () async {
      final olive = (await budget('Olive'))!;
      // Hand calculation: Ra 16.9 mm, ET0 6.5 mm/day, x 7 days x 0.70.
      expect(olive.cropMm, closeTo(32, 1));
      expect(olive.irrigation, closeTo(olive.cropMm * 10 / 0.9, 0.01));
      final large = (await budget('Zeytin', hectares: 3))!;
      expect(large.irrigation, closeTo(olive.irrigation * 3, 0.01));
      final tomato = (await budget('Tomato'))!;
      expect(tomato.cropMm / olive.cropMm, closeTo(1.15 / 0.70, 0.001));

      final some = (await budget('Olive', rain: 0.5))!; // 20 mm
      expect(some.rainMm, closeTo(20, 0.01));
      expect(
        some.irrigation + some.savedByRain,
        closeTo(olive.irrigation, 0.01),
      );
      expect(some.savedByRain, closeTo(16 * 10 / 0.9, 0.01));
      final wet = (await budget('Olive', rain: 5))!;
      expect(wet.irrigation, 0);
      expect(wet.savedByRain, closeTo(olive.irrigation, 0.01));
    });

    test('has no figure for unknown crops or a short forecast', () async {
      expect(await budget('Carob'), isNull);
      expect(
        weeklyWaterBudget(
          forecast: const ForecastResult([], latitude: 35),
          now: DateTime.utc(2026, 7),
          crop: 'Olive',
          hectares: 1,
        ),
        isNull,
      );
    });

    test('a leafless vine needs nothing in winter', () async {
      expect((await budget('Grape', month: 1))!.irrigation, 0);
      expect((await budget('Grape'))!.irrigation, greaterThan(0));
    });
  });

  group('irrigation alerts', () {
    final now = DateTime(2026, 3, 10, 8);

    Future<void> plan(int day, int hour, {String crop = 'Olive'}) =>
        AppStorage.addEvent(DateTime(2026, 3, day), {
          'title': 'Irrigation • $crop',
          'category': 'Irrigation',
          'crop': crop,
          'minutes': hour * 60,
          'notes': '',
        });

    Future<List<String>> check(
      Map<String, dynamic>? Function(String? lat) body,
    ) async {
      final sent = <String>[];
      await runIrrigationCheck(
        service: service(body),
        now: now,
        notify: (id, title, text) async => sent.add('$title|$text'),
      );
      return sent;
    }

    Map<String, dynamic> wet(String? _) =>
        forecast(now.toUtc(), pop: 0.8, rain: 1);

    test('rain before planned irrigation is announced once', () async {
      await plan(10, 18);
      expect(await check(wet), isEmpty); // still switched off
      await AppStorage.saveRainAlertsEnabled(true);
      final sent = await check(wet);
      expect(sent.single, startsWith('Rain expected: postpone irrigation|'));
      expect(sent.single, contains('Olive · planned 10.03 18:00'));
      expect(sent.single, contains('80%'));
      expect(await check(wet), isEmpty);
    });

    test('dry weather and irrigation far ahead stay quiet', () async {
      await AppStorage.saveRainAlertsEnabled(true);
      await plan(10, 18);
      expect(await check((_) => forecast(now.toUtc(), pop: 0.3)), isEmpty);
      await AppStorage.saveEvents({});
      await plan(12, 18);
      await plan(10, 7); // already started
      expect(await check(wet), isEmpty);
    });

    test('uses the garden of the crop and retries after an error', () async {
      await AppStorage.saveRainAlertsEnabled(true);
      await AppStorage.saveLanguage('tr');
      await setGardenPlace('Olive', olives);
      await setGardenPlace('Lemon', lemons);
      await plan(10, 18);
      await plan(10, 19, crop: 'Lemon');
      // Rain only at the lemons, and the olive garden cannot be reached.
      final sent = await check((lat) => lat == '35.34' ? wet(lat) : null);
      expect(sent.single, startsWith('Yağmur bekleniyor: sulamayı erteleyin|'));
      expect(sent.single, contains('Limon · plan 10.03 19:00'));
      expect(await check(wet), hasLength(1));
    });
  });

  test('the saved garden is restored at startup', () async {
    await setGardenPlace('Olive', olives);
    await selectCrop('Olive');
    selectedCity.value = 'Izmir';
    await app.restoreFarmSession();
    expect(selectedCity.value, olives);
  });

  group('deleting', () {
    test('a deleted crop is no longer active or checked for frost', () async {
      await setGardenPlace('Olive', olives);
      await setGardenPlace('Lemon', lemons);
      await selectCrop('Olive');
      await deleteCrop('Olive');
      expect(AppStorage.activeCropName, 'Lemon');
      expect(selectedCity.value, lemons);
      await AppStorage.saveFrostAlertsEnabled(true);
      final now = DateTime.now().toUtc();
      final sent = <String>[];
      await runFrostCheck(
        service: service((_) => forecast(now, min: -9)),
        now: now,
        notify: (title, body) async => sent.add(title),
      );
      expect(sent, ['Frost risk · Lemon garden']);
    });

    test('the last crop can go and stays gone after a restart', () async {
      await deleteCrop('Lemon');
      await deleteCrop('Olive');
      await AppStorage.init();
      expect(AppStorage.farmCrops, isEmpty);
      expect(AppStorage.activeCropName, isNull);
    });

    testWidgets('the Crop page asks before deleting', (t) async {
      t.view.physicalSize = const Size(1200, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: Scaffold(body: CropPage())));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Delete crop'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(AppStorage.farmCrops, hasLength(2));
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byTooltip('Delete crop'));
        await t.pumpAndSettle();
        await t.tap(find.text('Delete'));
        await t.pumpAndSettle();
      }
      expect(AppStorage.farmCrops, isEmpty);
      expect(find.byTooltip('Delete crop'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('only the chosen note is deleted', (t) async {
      await AppStorage.addNote('first', '08:00');
      await AppStorage.addNote('second', '09:00');
      await t.pumpWidget(const MaterialApp(home: FarmerCommunityPage()));
      await t.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'first'),
          matching: find.byTooltip('Delete note'),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(AppStorage.notes.map((n) => n['message']), ['second']);
      expect(find.text('first'), findsNothing);
    });
  });

  testWidgets('an event added on the calendar keeps its crop', (t) async {
    t.view.physicalSize = const Size(1200, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final controller = WeatherController(
      service: service((_) => forecast(DateTime.now().toUtc())),
    );
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: WeatherScope(
            controller: controller,
            child: const WeatherPage(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Add Event'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Drip');
    await t.tap(find.text('Olive')); // the active crop is preselected
    await t.pumpAndSettle();
    await t.tap(find.text('Lemon').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final event = AppStorage.loadEvents().values.single.single;
    expect(irrigationCrop(event), 'Lemon');
    expect(find.textContaining('Harvest · Lemon · '), findsOneWidget);
  });

  test('planned work is titled in the app language, typed titles stay', () {
    String title(String text) =>
        AppStorage.eventTitle('tr', {'title': text, 'category': 'Irrigation'});
    expect(title('Irrigation • Olive'), 'Sulama • Zeytin');
    expect(title('Irrigation • My fig'), 'Sulama • My fig');
    expect(title('Check the pump'), 'Check the pump');
  });

  testWidgets('new notes show their date, older notes only the time', (
    t,
  ) async {
    await AppStorage.addNote('older', '08:00');
    await AppStorage.addNote('newer', '09:00', day: DateTime(2026, 3, 10));
    await t.pumpWidget(const MaterialApp(home: FarmerCommunityPage()));
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('Tue, Mar 10 · 09:00'), findsOneWidget);
  });

  group('area unit', () {
    test('areas convert and an unknown unit means hectares', () async {
      expect(AreaUnit.current.format(12, 'en'), '12 hectares');
      expect(AreaUnit.donumCyprus.toHectares(1) * 10000, closeTo(1337.8, 0.01));
      expect(AreaUnit.donumTurkiye.format(1.25, 'tr'), '12,5 dönüm');
      await AppStorage.saveAreaUnit('acre');
      expect(AreaUnit.current, AreaUnit.hectare);
    });

    testWidgets('a crop typed in donums is stored in hectares', (t) async {
      t.view.physicalSize = const Size(1200, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: ProfilePage())),
      );
      await t.tap(find.text('Area unit'));
      await t.pumpAndSettle();
      await t.tap(find.text('Donum, Cyprus (1,338 m²)'));
      await t.pumpAndSettle();
      await t.pumpWidget(const MaterialApp(home: Scaffold(body: CropPage())));
      await t.tap(find.text('Add New Crop'));
      await t.pumpAndSettle();
      expect(find.text('Donums'), findsOneWidget);
      await t.enterText(find.byType(TextField).at(0), 'Orange');
      await t.enterText(find.byType(TextField).at(1), '5');
      await t.tap(find.text('Add'));
      await t.pumpAndSettle();
      expect(find.text('5 donums'), findsOneWidget);
      expect(AppStorage.farmCrops.last['hectares'], closeTo(0.6689, 0.0001));
      // The unit is only a view: the same crop in hectares.
      await AppStorage.saveAreaUnit(AreaUnit.hectare.name);
      await t.pumpAndSettle();
      expect(find.text('0.669 hectares'), findsOneWidget);
    });
  });
}
