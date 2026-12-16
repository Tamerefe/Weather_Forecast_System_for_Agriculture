import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:farmweatherapp/main.dart';
import 'package:farmweatherapp/pages/farmer_community_page.dart';
import 'package:farmweatherapp/pages/profile_page.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/weather_service.dart';

/// Pumps the whole app on a large surface so every section is on screen.
Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const FarmWeatherApp());
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> addEvent(WidgetTester tester, String title) async {
  await tester.tap(find.text('Add Event'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, title);
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

Future<void> selectToday(WidgetTester tester) async {
  await tester.tap(
    find.text(DateTime.now().day.toString()).hitTestable().first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
    selectedCity.value = 'Izmir';
  });

  testWidgets('starts on the dashboard and shows a clear error without an '
      'API key', (tester) async {
    await pumpApp(tester);

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('API key is not configured'), findsOneWidget);
  });

  testWidgets('the Weather page follows the city picked on the Dashboard', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Izmir').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ankara').last);
    await tester.pumpAndSettle();
    await openTab(tester, 'Weather');

    expect(find.textContaining('(Ankara)'), findsOneWidget);
    expect(AppStorage.loadSelectedCity(), 'Ankara');
  });

  testWidgets('calendar events survive tab switches and are saved', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Weather');
    await selectToday(tester);
    await addEvent(tester, 'Harvest olives');

    await openTab(tester, 'Crop');
    await openTab(tester, 'Weather');

    expect(find.text('Harvest olives').hitTestable(), findsOneWidget);
    expect(
      AppStorage.loadEvents().values.single.single['title'],
      'Harvest olives',
    );
  });

  testWidgets('deleting an event removes only that event', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Weather');
    await selectToday(tester);
    await addEvent(tester, 'Irrigate');
    await addEvent(tester, 'Irrigate');
    expect(find.text('Irrigate'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();

    expect(find.text('Irrigate'), findsOneWidget);
  });

  testWidgets('Add New Crop validates input and selects the new crop', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Crop');

    await tester.tap(find.text('Add New Crop').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a crop name'), findsOneWidget);
    expect(find.text('Please enter a valid area'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Fig');
    await tester.enterText(find.byType(TextField).at(1), '2,5');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('2.5 hectares'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
    expect(AppStorage.loadSelectedCrop(), 'Fig');
  });

  testWidgets('the notification switch toggles and is saved', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
    await tester.pumpAndSettle();

    final toggle = find.descendant(
      of: find.widgetWithText(SwitchListTile, 'In-app calendar reminders'),
      matching: find.byType(Switch),
    );
    expect(tester.widget<Switch>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(toggle).value, isFalse);
    expect(AppStorage.loadNotificationsEnabled(), isFalse);
  });

  testWidgets('chat message times are zero-padded', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FarmerCommunityPage()));
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('Hello'), findsOneWidget);
    final times = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .where((text) => RegExp(r'^\d{1,2}:\d{1,2}$').hasMatch(text));
    expect(times, everyElement(matches(RegExp(r'^\d{2}:\d{2}$'))));
  });
}
