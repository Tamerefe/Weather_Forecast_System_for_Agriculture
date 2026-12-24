import 'package:farmweatherapp/main.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('saving data does not restyle the whole app', (t) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await AppStorage.init();
    await t.pumpWidget(const FarmWeatherApp());
    await t.pump(const Duration(seconds: 1));
    final before = Theme.of(t.element(find.byType(HomePage)));

    await AppStorage.saveSelectedCrop('Tomato');
    var frames = 0;
    for (; frames < 40; frames++) {
      await t.pump(const Duration(milliseconds: 16));
      if (!identical(Theme.of(t.element(find.byType(HomePage))), before)) break;
    }
    expect(frames, 40, reason: 'the theme changed after a save');

    // The theme and language still follow their settings at once.
    await AppStorage.saveThemeMode('dark');
    await AppStorage.saveLanguage('tr');
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(
      Theme.of(t.element(find.byType(HomePage))).brightness,
      Brightness.dark,
    );
    expect(find.text('Ana sayfa'), findsOneWidget);
  });

  testWidgets('garden names still follow the crops', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
    selectedCity.value = 'geo:35.20,33.00';
    addTearDown(() => selectedCity.value = 'Izmir');
    await t.pumpWidget(const FarmWeatherApp());
    await t.pump(const Duration(seconds: 1));
    expect(find.text('📍 My location'), findsOneWidget);
    await AppStorage.saveGardenPlace('Olive', 'geo:35.20,33.00');
    await t.pump();
    expect(find.text('📍 Olive garden'), findsOneWidget);
    expect(find.textContaining('(Olive garden)'), findsOneWidget);
  });
}
