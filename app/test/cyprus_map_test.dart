import 'dart:convert';

import 'package:farmweatherapp/app_config.dart';
import 'package:farmweatherapp/i18n.dart';
import 'package:farmweatherapp/pages/crop_page.dart';
import 'package:farmweatherapp/pages/cyprus_map_page.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/crop_seasons.dart';
import 'package:farmweatherapp/services/cyprus_regions.dart';
import 'package:farmweatherapp/services/farm_advice.dart';
import 'package:farmweatherapp/services/weather_service.dart';
import 'package:farmweatherapp/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ray-casting point-in-polygon test on the coastline.
bool onIsland(double lon, double lat) {
  var inside = false;
  for (
    var i = 0, j = cyprusOutline.length - 1;
    i < cyprusOutline.length;
    j = i++
  ) {
    final (xi, yi) = cyprusOutline[i];
    final (xj, yj) = cyprusOutline[j];
    if ((yi > lat) != (yj > lat) &&
        lon < (xj - xi) * (lat - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

Widget mapApp(String lang, {Widget home = const CyprusMapPage()}) =>
    MaterialApp(
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: farmTheme(Brightness.light),
      home: home,
    );

/// Answers with [temperature] for each requested latitude.
WeatherService fakeWeather(
  double Function(String lat) temperature, {
  List<Uri>? requests,
}) => WeatherService(
  apiKeyOverride: 'test',
  proxyOverride: '',
  offlineCopies: false,
  client: MockClient((request) async {
    requests?.add(request.url);
    final temp = temperature(request.url.queryParameters['lat']!);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return http.Response(
      jsonEncode(
        request.url.path.endsWith('forecast')
            ? {
                'city': {'timezone': 7200},
                'list': [
                  for (var i = 0; i < 16; i++)
                    {
                      'dt': now + i * 10800,
                      'main': {'temp': temp},
                    },
                ],
              }
            : {
                'main': {'temp': temp, 'humidity': 60},
                'wind': {'speed': 2},
              },
      ),
      200,
    );
  }),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
  });

  test('every region marker is on the island', () {
    for (final r in cyprusRegions) {
      expect(onIsland(r.lon, r.lat), isTrue, reason: r.name);
    }
    expect(onIsland(33.5, 34.3), isFalse, reason: 'open sea');
  });

  test('every region and crop has Turkish text and a frost threshold', () {
    for (final r in cyprusRegions) {
      expect(translate('tr', r.name), isNot(r.name));
      expect(translate('tr', r.summary), isNot(r.summary));
      expect(r.crops, isNotEmpty);
      for (final c in r.crops) {
        final turkish = translate('tr', c.name);
        expect(turkish, isNot(c.name), reason: c.name);
        expect(
          frostThresholds.containsKey(c.name.toLowerCase()),
          isTrue,
          reason: c.name,
        );
        expect(
          frostThresholds[turkish.toLowerCase()],
          frostThresholds[c.name.toLowerCase()],
          reason: turkish,
        );
      }
    }
  });

  testWidgets('choosing a region lists its crops and adds one to the farm', (
    t,
  ) async {
    // A phone-sized screen.
    t.view.physicalSize = const Size(393 * 3, 852 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(mapApp('tr'));
    await t.pumpAndSettle();
    expect(find.text('Güzelyurt ovası'), findsWidgets);
    expect(find.text('Portakal'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Baf sahili'));
    await t.pumpAndSettle();
    expect(find.text('Muz'), findsOneWidget);
    expect(find.text('Portakal'), findsNothing);
    expect(find.text('Çok su ister'), findsNWidgets(2));

    final bananaRow = find.ancestor(
      of: find.text('Muz'),
      matching: find.byType(ListTile),
    );
    await t.ensureVisible(bananaRow);
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: bananaRow, matching: find.text('Ekle')));
    await t.pumpAndSettle();
    // The dialog opens with the crop name filled in.
    expect(find.widgetWithText(TextField, 'Muz'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, '1,5');
    await t.tap(find.widgetWithText(ElevatedButton, 'Ekle'));
    await t.pumpAndSettle();

    // Saved under the English name, so thresholds and translations still work.
    expect(
      AppStorage.farmCrops.any(
        (c) => c['name'] == 'Banana' && c['hectares'] == 1.5,
      ),
      isTrue,
    );
    expect(find.byTooltip('Çiftliğinizde'), findsOneWidget);
  });

  testWidgets('the Crop page opens the Cyprus crop map', (t) async {
    await t.pumpWidget(mapApp('en', home: const Scaffold(body: CropPage())));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Cyprus crop map'), 200);
    await t.tap(find.text('Cyprus crop map'));
    await t.pumpAndSettle();
    expect(find.byType(CyprusMapPage), findsOneWidget);
    expect(find.text('Morphou plain'), findsWidgets);
  });

  testWidgets('a region shows its own weather and frost risk per crop', (
    t,
  ) async {
    t.view.physicalSize = const Size(393 * 3, 1600 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final requests = <Uri>[];
    // -1.5 °C in Morphou, 9 °C elsewhere.
    final service = fakeWeather(
      (lat) => lat == '35.19' ? -1.5 : 9,
      requests: requests,
    );
    await t.pumpWidget(mapApp('tr', home: CyprusMapPage(service: service)));
    await t.pumpAndSettle();
    expect(find.text('-1.5°C'), findsOneWidget);
    // Lemon (0) and mandarin (-1) are at risk; orange and grapefruit (-2) are
    // only close to their threshold.
    expect(find.textContaining('Don riski · eşik'), findsNWidgets(2));
    expect(find.textContaining('Don eşiğine yakın'), findsNWidgets(2));

    await t.tap(find.bySemanticsLabel('Mesarya ovası'));
    await t.pumpAndSettle();
    expect(find.text('9.0°C'), findsOneWidget);
    expect(find.text('-1.5°C'), findsNothing);
    expect(find.text('Don riski yok · eşik -8 °C'), findsNWidgets(2));

    // Going back to a region reuses its weather.
    final count = requests.length;
    await t.tap(find.bySemanticsLabel('Güzelyurt ovası'));
    await t.pumpAndSettle();
    expect(find.text('-1.5°C'), findsOneWidget);
    expect(requests, hasLength(count));
  });

  testWidgets('region weather can be retried and crops stay usable', (t) async {
    t.view.physicalSize = const Size(393 * 3, 1600 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    var online = false;
    final service = fakeWeather(
      (_) => online ? 12 : throw http.ClientException('offline'),
    );
    await t.pumpWidget(mapApp('en', home: CyprusMapPage(service: service)));
    await t.pumpAndSettle();
    expect(find.text('Orange'), findsOneWidget);
    expect(find.textContaining('threshold'), findsNothing);
    online = true;
    await t.tap(find.text('Region weather unavailable · Retry'));
    await t.pumpAndSettle();
    expect(find.text('12.0°C'), findsOneWidget);
  });

  test(
    'every Cyprus city is on the island and requested by position',
    () async {
      final requests = <Uri>[];
      final service = fakeWeather((_) => 10, requests: requests);
      expect(cityCoordinates.keys, cyprusCities);
      for (final city in cyprusCities) {
        final (lat, lon) = cityCoordinates[city]!;
        expect(supportedCities, contains(city));
        // Coastal towns may fall just outside the simplified outline.
        expect(
          [
            for (final d in [-0.03, 0.0, 0.03]) onIsland(lon, lat + d),
          ],
          contains(true),
          reason: city,
        );
        await service.getWeather(city);
        expect(requests.last.queryParameters['q'], isNull);
        expect(double.parse(requests.last.queryParameters['lat']!), lat);
        expect(double.parse(requests.last.queryParameters['lon']!), lon);
      }
    },
  );

  test('the default profile name follows the app language', () async {
    expect(AppStorage.profileName, 'Farmer');
    await AppStorage.saveLanguage('tr');
    expect(AppStorage.profileName, 'Çiftçi');
    await AppStorage.saveName('Deniz');
    expect(AppStorage.profileName, 'Deniz');
  });

  test('every map crop has a season and ranges may pass the new year', () {
    for (final r in cyprusRegions) {
      for (final c in r.crops) {
        expect(cropSeasons, contains(c.name));
      }
    }
    final orange = cropSeasons['Orange']!; // November to May
    expect(
      [
        for (var m = 1; m <= 12; m++)
          if (orange.harvestsIn(m)) m,
      ],
      [
        1, 2, 3, 4, 5, 11, 12, //
      ],
    );
    final wheat = cropSeasons['Wheat']!;
    expect(
      [
        for (var m = 1; m <= 12; m++)
          if (wheat.plantsIn(m)) m,
      ],
      [11, 12],
    );
  });

  testWidgets('the season card shows a month and moves past December', (
    t,
  ) async {
    t.view.physicalSize = const Size(393 * 3, 2000 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      mapApp(
        'tr',
        home: CyprusMapPage(service: fakeWeather((_) => 9), month: 12),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Hasat: Kas–May'), findsOneWidget); // orange
    expect(find.text('Aralık'), findsOneWidget);
    expect(find.text('Arpa, Buğday, Patates'), findsOneWidget);
    await t.tap(find.byTooltip('Sonraki ay'));
    await t.pumpAndSettle();
    expect(find.text('Ocak'), findsOneWidget);
    await t.tap(find.byTooltip('Önceki ay'));
    await t.pumpAndSettle();
    expect(find.text('Aralık'), findsOneWidget);
  });
}
