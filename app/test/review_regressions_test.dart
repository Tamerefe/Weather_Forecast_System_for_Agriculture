import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmweatherapp/main.dart' as app;
import 'package:farmweatherapp/widgets/current_weather.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/weather_service.dart';
import 'package:farmweatherapp/pages/farmer_community_page.dart';
import 'package:farmweatherapp/services/notification_page.dart';

import 'package:farmweatherapp/widgets/forecast_card.dart';
import 'package:farmweatherapp/widgets/forecast_chart.dart';

import 'widget_test.dart' show pumpApp, openTab;

class _RejectWrites extends InMemorySharedPreferencesStore {
  _RejectWrites() : super.withData({});
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  testWidgets('Failed device write keeps the UI and committed crop unchanged', (
    t,
  ) async {
    SharedPreferencesStorePlatform.instance = _RejectWrites();
    SharedPreferences.resetStatic();
    await AppStorage.init();
    await pumpApp(t);
    await openTab(t, 'Crop');
    await t.tap(find.text('Add New Crop'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), 'Peach');
    await t.enterText(find.byType(TextField).at(1), '2.5');
    await t.tap(find.text('Add'));
    await t.pumpAndSettle();
    expect(find.textContaining('Could not save changes'), findsOneWidget);
    expect(AppStorage.farmCrops.single['name'], 'Olive');
    expect(AppStorage.loadSelectedCrop(), isNull);
    await AppStorage.init();
    expect(AppStorage.farmCrops.single['name'], 'Olive');
    expect(AppStorage.loadSelectedCrop(), isNull);
  });
  testWidgets('Rejected event and reminder writes keep the last saved state', (
    t,
  ) async {
    SharedPreferencesStorePlatform.instance = _RejectWrites();
    SharedPreferences.resetStatic();
    await AppStorage.init();
    await pumpApp(t);
    await openTab(t, 'Weather');
    await t.tap(find.text('Add Event'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Rejected event');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('Could not save changes'), findsOneWidget);
    expect(AppStorage.loadEvents(), isEmpty);
    await openTab(t, 'Profile');
    await t.tap(
      find.descendant(
        of: find.widgetWithText(SwitchListTile, 'Calendar reminders'),
        matching: find.byType(Switch),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t
          .widget<Switch>(
            find.descendant(
              of: find.widgetWithText(SwitchListTile, 'Calendar reminders'),
              matching: find.byType(Switch),
            ),
          )
          .value,
      isTrue,
    );
    await AppStorage.init();
    expect(AppStorage.loadNotificationsEnabled(), isTrue);
    expect(AppStorage.loadEvents(), isEmpty);
  });
  testWidgets(
    'Freezing outlook uses the selected city and its returned periods',
    (tester) async {
      final service = WeatherService(
        apiKeyOverride: 'test',
        client: MockClient((r) async {
          final temp = r.url.queryParameters['q'] == 'Ankara' ? -2 : 8;
          return http.Response(
            jsonEncode({
              'city': {'timezone': 10800},
              'list': [
                {
                  'dt': 1800000000,
                  'main': {'temp': temp},
                  'pop': 0.1,
                },
              ],
            }),
            200,
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ForecastCard(service: service)),
        ),
      );
      await tester.tap(find.textContaining('5-day forecast'));
      await tester.pumpAndSettle();
      expect(find.text('Below-freezing forecast'), findsNothing);
      selectedCity.value = 'Ankara';
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('5-day forecast'));
      await tester.pumpAndSettle();
      expect(find.text('Below-freezing forecast'), findsOneWidget);
      expect(find.textContaining('Izmir'), findsNothing);
      // The chart is drawn and describes the range for screen readers.
      expect(find.byType(ForecastChart), findsOneWidget);
      final label = tester
          .widget<Semantics>(
            find
                .descendant(
                  of: find.byType(ForecastChart),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .label;
      expect(label, startsWith('Temperature chart: '));
    },
  );
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
    selectedCity.value = 'Izmir';
  });
  test('Incomplete observations retry and concurrent lookups share the pending request', () async {
    var count = 0;
    final response = Completer<http.Response>();
    final service = WeatherService(
      apiKeyOverride: 'test',
      client: MockClient((_) async {
        count++;
        if (count == 1) return http.Response('{"main":{}}', 200);
        return response.future;
      }),
    );
    expect((await service.getWeather('Izmir')).success, false);
    final first = service.getWeather('Izmir');
    final second = service.getWeather('IZMIR');
    response.complete(
      http.Response(
        '{"main":{"temp":8,"humidity":65},"wind":{"speed":2}}',
        200,
      ),
    );
    expect((await first).temperature, 8);
    expect((await second).success, true);
    expect(count, 2);
  });
  test(
    'Forecast uses proxy without credentials and converts UTC to city time',
    () async {
      final service = WeatherService(
        proxyOverride: 'https://example.test/api',
        client: MockClient((r) async {
          expect(r.url.path, '/api/forecast');
          expect(r.url.queryParameters, {'q': 'Ankara', 'lang': 'en'});
          return http.Response(
            '{"list":[{"dt":75600,"main":{"temp":2.5},"pop":0.8},{}],"city":{"timezone":10800}}',
            200,
          );
        }),
      );
      final rows = await service.forecast('Ankara');
      expect(rows.single.cityTime, DateTime.utc(1970, 1, 2));
      expect(rows.single.rainChance, 80);
    },
  );
  test('Corrupt neighbours and missing notes preserve healthy records across restart', () async {
    SharedPreferences.setMockInitialValues({
      'calendar_events': jsonEncode({
        '2026-03-09': [
          {'title': 'First', 'category': 'Harvest', 'time': '08:00'},
          null,
        ],
        'broken': 17,
      }),
      'my_crops': '[null,{"name":"Fig","hectares":2.5}]',
    });
    await AppStorage.init();
    final day = DateTime.utc(2026, 3, 9);
    expect(AppStorage.loadEvents()[day]!.single['notes'], '');
    await Future.wait([
      for (final n in ['A', 'B'])
        AppStorage.addEvent(day, {
          'title': n,
          'category': 'Harvest',
          'time': '08:00',
        }),
    ]);
    await AppStorage.upsertCrop('Fig', 3);
    await AppStorage.init();
    expect(AppStorage.loadEvents()[day]!.length, 3);
    expect(AppStorage.farmCrops.single['hectares'], 3);
  });
  test(
    'Rejected crop update leaves committed data intact and the queue usable',
    () async {
      await AppStorage.upsertCrop('Olive', 3);
      for (final v in [double.infinity, double.nan, 0.0, -1.0]) {
        await expectLater(
          AppStorage.upsertCrop('Olive', v),
          throwsArgumentError,
        );
      }
      expect(AppStorage.farmCrops.single['hectares'], 3);
      await AppStorage.upsertCrop('Fig', 2);
      expect(AppStorage.loadSelectedCrop(), 'Fig');
    },
  );
  testWidgets(
    'No fabricated storm or rain probability appears without an observation',
    (t) async {
      await pumpApp(t);
      expect(find.text('API key is not configured'), findsOneWidget);
      expect(find.textContaining('Severe Weather'), findsNothing);
      expect(find.textContaining('%30-%50'), findsNothing);
      await openTab(t, 'Weather');
      await t.tap(find.textContaining('5-day forecast'));
      await t.pumpAndSettle();
      expect(find.textContaining('Forecast unavailable'), findsOneWidget);
    },
  );
  for (final kind in ['Pruning', 'Irrigation', 'Frost check', 'Harvest']) {
    testWidgets('$kind plan is persisted, shown in calendar and reminders', (
      t,
    ) async {
      await pumpApp(t);
      await openTab(t, 'Crop');
      await t.tap(find.text('Plan ${kind.toLowerCase()}'));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      if (kind == 'Irrigation') {
        await t.tap(find.byType(Slider));
        await t.pumpAndSettle();
        await t.tap(find.text('Save'));
        await t.pumpAndSettle();
        expect(
          AppStorage.loadEvents().values.single.single['reductionPercent'],
          greaterThan(0),
        );
      }
      await AppStorage.init();
      expect(AppStorage.loadEvents().values.single.single['category'], kind);
      await openTab(t, 'Weather');
      expect(find.text('$kind • Olive'), findsOneWidget);
      await t.tap(find.byTooltip('Calendar reminders'));
      await t.pumpAndSettle();
      expect(find.byType(NotificationPage), findsOneWidget);
      expect(find.text('$kind • Olive'), findsOneWidget);
    });
  }
  testWidgets(
    'Alternate crop can switch back to an updated Olive on a narrow screen',
    (t) async {
      await AppStorage.upsertCrop('Olive', 3);
      await pumpApp(t);
      await openTab(t, 'Crop');
      await t.tap(find.text('Cabbage'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ChoiceChip, 'Olive'));
      await t.pumpAndSettle();
      expect(find.text('3 hectares'), findsOneWidget);
      await AppStorage.upsertCrop('Mediterranean Extra Virgin Olive', 2);
      t.view.physicalSize = const Size(360, 800);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      expect(find.text('Mediterranean Extra Virgin Olive'), findsWidgets);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Calendar format button updates the calendar', (t) async {
    await pumpApp(t);
    await openTab(t, 'Weather');
    TableCalendar calendar() =>
        t.widget<TableCalendar>(find.byType(TableCalendar));
    final originalMonth = calendar().focusedDay;
    await t.tap(find.byIcon(Icons.chevron_right));
    await t.pumpAndSettle();
    final nextMonth = DateTime(originalMonth.year, originalMonth.month + 1);
    expect(calendar().focusedDay.month, nextMonth.month);
    expect(calendar().focusedDay.year, nextMonth.year);
    await t.tap(find.byIcon(Icons.chevron_left));
    await t.pumpAndSettle();
    expect(calendar().focusedDay.month, originalMonth.month);
    await t.tap(find.text('2 weeks'));
    await t.pumpAndSettle();
    expect(calendar().calendarFormat, CalendarFormat.twoWeeks);
    expect(find.text('Week'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('An invalid saved city can start the real dashboard', (t) async {
    await AppStorage.saveSelectedCity('Obsolete city');
    selectedCity.value = 'Ankara';
    await app.restoreFarmSession();
    await pumpApp(t);
    expect(find.text('Current weather (Izmir)'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Both observations clear on city change and share one refresh', (
    t,
  ) async {
    final requests = <Completer<http.Response>>[];
    final weather = WeatherController(
      service: WeatherService(
        apiKeyOverride: 'test',
        client: MockClient((_) {
          requests.add(Completer<http.Response>());
          return requests.last.future;
        }),
      ),
    );
    addTearDown(weather.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeatherScope(
            controller: weather,
            child: const Column(children: [CurrentWeather(), CurrentWeather()]),
          ),
        ),
      ),
    );
    void reply(int temp) => requests.last.complete(
      http.Response(
        '{"main":{"temp":$temp,"humidity":50},"wind":{"speed":1}}',
        200,
      ),
    );
    reply(12);
    await t.pumpAndSettle();
    expect(find.text('12.0°C'), findsNWidgets(2));
    selectedCity.value = 'Ankara';
    await t.pump();
    expect(find.text('Current weather (Ankara)'), findsNWidgets(2));
    expect(find.text('12.0°C'), findsNothing);
    reply(7);
    await t.pumpAndSettle();
    await t.tap(find.text('Refresh Weather').first);
    await t.pump();
    reply(9);
    await t.pumpAndSettle();
    expect(find.text('9.0°C'), findsNWidgets(2));
    expect(requests.length, 3);
  });
  testWidgets(
    'Calendar and reminders format structural time and retain legacy rows',
    (t) async {
      final today = DateTime.now();
      for (final year in [today.year - 100, today.year + 100]) {
        await AppStorage.addEvent(
          DateTime.utc(
            year,
            year < today.year ? 1 : 12,
            year < today.year ? 1 : 31,
          ),
          {'title': 'Boundary', 'category': 'Harvest', 'minutes': 0},
        );
      }
      await AppStorage.addEvent(today, {
        'title': 'Legacy',
        'category': 'Harvest',
        'time': 'old time',
      });
      await AppStorage.addEvent(today, {
        'title': 'New',
        'category': 'Harvest',
        'minutes': 825,
        'time': 'obsolete format',
      });
      await pumpApp(t);
      await openTab(t, 'Weather');
      final calendar = t.widget<TableCalendar>(find.byType(TableCalendar));
      expect(calendar.eventLoader!(calendar.firstDay), hasLength(1));
      expect(calendar.eventLoader!(calendar.lastDay), hasLength(1));
      expect(find.textContaining('old time'), findsOneWidget);
      expect(find.textContaining('obsolete format'), findsNothing);
      final clock = const TimeOfDay(
        hour: 13,
        minute: 45,
      ).format(t.element(find.text('New')));
      expect(find.textContaining(clock), findsOneWidget);
      await t.tap(find.byTooltip('Calendar reminders'));
      await t.pumpAndSettle();
      expect(find.textContaining(clock), findsOneWidget);
      expect(find.textContaining('old time'), findsOneWidget);
    },
  );
  testWidgets(
    'Crop edits distinguish updates and profile totals follow saved records',
    (t) async {
      await pumpApp(t);
      await openTab(t, 'Crop');
      for (final name in ['Olive', 'Fig']) {
        await t.tap(find.text('Add New Crop'));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField).at(0), name);
        await t.enterText(find.byType(TextField).at(1), '3');
        await t.tap(find.text('Add'));
        await t.pumpAndSettle();
        expect(
          find.text(name == 'Fig' ? 'Crop added' : 'Crop area updated'),
          findsOneWidget,
        );
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
      }
      await openTab(t, 'Profile');
      expect(find.widgetWithText(ListTile, '6 hectares'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Crops'),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      await AppStorage.addEvent(DateTime.now(), {
        'title': 'Harvest',
        'category': 'Harvest',
        'minutes': 630,
      });
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Calendar entries'),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Saved local note survives route close and profile switch controls reminders',
    (t) async {
      await pumpApp(t);
      await t.tap(find.byTooltip('Farm notes'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Water meter checked');
      await t.tap(find.byIcon(Icons.send));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Farm notes'));
      await t.pumpAndSettle();
      expect(find.byType(FarmerCommunityPage), findsOneWidget);
      expect(find.text('Water meter checked'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await openTab(t, 'Profile');
      await t.tap(
        find.descendant(
          of: find.widgetWithText(SwitchListTile, 'Calendar reminders'),
          matching: find.byType(Switch),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Calendar reminders'));
      await t.pumpAndSettle();
      expect(find.text('In-app reminders are turned off.'), findsOneWidget);
    },
  );
  testWidgets('Profile name and Turkish locale persist across launch', (
    t,
  ) async {
    await pumpApp(t);
    await openTab(t, 'Profile');
    await t.tap(find.byTooltip('Edit profile'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Deniz');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    await t.tap(find.text('Türkçe').last);
    await t.pumpAndSettle();
    expect(find.text('Profil'), findsOneWidget);
    await AppStorage.init();
    expect(AppStorage.language, 'tr');
    expect(AppStorage.profileName, 'Deniz');
    await openTab(t, 'Hava');
    expect(find.text('Etkinlik ekle'), findsOneWidget);
  });
}
