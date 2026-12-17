import 'package:farmweatherapp/i18n.dart';
import 'package:farmweatherapp/pages/crop_page.dart';
import 'package:farmweatherapp/pages/cyprus_map_page.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/cyprus_regions.dart';
import 'package:farmweatherapp/services/farm_advice.dart';
import 'package:farmweatherapp/theme.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
