import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:farmweatherapp/services/app_storage.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
  });

  test('theme mode follows the phone until one is chosen', () async {
    expect(AppStorage.themeMode, 'system');
    await AppStorage.saveThemeMode('dark');
    expect(AppStorage.themeMode, 'dark');
    await AppStorage.init();
    expect(AppStorage.themeMode, 'dark');
    await AppStorage.saveThemeMode('sepia');
    expect(AppStorage.themeMode, 'system');
  });

  test('round-trips calendar events', () async {
    final day = DateTime.utc(2026, 3, 9);
    await AppStorage.saveEvents({
      day: [
        {
          'title': 'Prune olives',
          'category': 'Pruning',
          'time': '08:00',
          'notes': '',
        },
      ],
    });

    final events = AppStorage.loadEvents();
    expect(events.keys, [day]);
    expect(events[day]!.single['title'], 'Prune olives');
  });

  test('round-trips crops and the selected crop', () async {
    await AppStorage.saveCrops([
      {'name': 'Olive', 'hectares': 12.0},
      {'name': 'Fig', 'hectares': 2.5},
    ]);
    await AppStorage.saveSelectedCrop('Fig');

    expect(AppStorage.loadCrops(), [
      {'name': 'Olive', 'hectares': 12.0},
      {'name': 'Fig', 'hectares': 2.5},
    ]);
    expect(AppStorage.loadSelectedCrop(), 'Fig');
  });

  test('round-trips settings and the selected city', () async {
    expect(AppStorage.loadNotificationsEnabled(), isTrue); // default

    await AppStorage.saveNotificationsEnabled(false);
    await AppStorage.saveSelectedCity('Ankara');

    expect(AppStorage.loadNotificationsEnabled(), isFalse);
    expect(AppStorage.loadSelectedCity(), 'Ankara');
  });

  test('ignores corrupt stored data', () async {
    SharedPreferences.setMockInitialValues({
      'calendar_events': 'not json',
      'my_crops': '{"bad": true}',
    });
    await AppStorage.init();

    expect(AppStorage.loadEvents(), isEmpty);
    expect(AppStorage.loadCrops(), isNull);
  });
}
