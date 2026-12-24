import 'package:farmweatherapp/i18n.dart';
import 'package:farmweatherapp/pages/crop_page.dart';
import 'package:farmweatherapp/services/app_storage.dart';
import 'package:farmweatherapp/services/crop_catalogue.dart';
import 'package:farmweatherapp/services/farm_advice.dart';
import 'package:farmweatherapp/services/water_budget.dart';
import 'package:farmweatherapp/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppStorage.init();
  });

  test('names are unique, translated and lead to their own crop', () {
    final seen = <String, String>{};
    for (final crop in cropCatalogue) {
      for (final name in {
        for (final n in [crop.name, crop.turkish, ...crop.aliases]) foldName(n),
      }) {
        expect(
          seen[name],
          isNull,
          reason: '$name: ${seen[name]}, ${crop.name}',
        );
        seen[name] = crop.name;
      }
      expect(translate('tr', crop.name), crop.turkish);
      expect(translate('en', crop.name), crop.name);
      expect(crop.frost, inInclusiveRange(-10, 2), reason: crop.name);
      for (final (from, to) in [
        ...crop.planting,
        ...crop.harvest,
        ?crop.resting,
      ]) {
        expect(from, inInclusiveRange(1, 12), reason: crop.name);
        expect(to, inInclusiveRange(1, 12), reason: crop.name);
      }
    }
    for (final category in CropCategory.values) {
      expect(cropCatalogue.any((c) => c.category == category), isTrue);
      expect(translate('tr', category.label), isNot(category.label));
    }
  });

  test('either language finds the same data, with Turkish letters', () {
    expect(findCrop('İncir')?.name, 'Fig');
    expect(findCrop(' incir ')?.name, 'Fig');
    expect(findCrop('ISPANAK')?.name, 'Spinach');
    expect(findCrop('ıspanak')?.name, 'Spinach');
    expect(frostThresholdFor('Zeytin'), -3);
    expect(frostThresholdFor('Unknown'), defaultFrostThreshold);
    expect(cropCoefficient('karpuz'), 1.00);
    expect(cropCoefficient('Kolokas'), isNull);
    expect(isResting('Şeftali', 1), isTrue);
    expect(isResting('Şeftali', 6), isFalse);
  });

  testWidgets('a crop is found by search and added from its category', (
    t,
  ) async {
    t.view.physicalSize = const Size(393 * 3, 1400 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        supportedLocales: const [Locale('en'), Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: farmTheme(Brightness.light),
        home: const Scaffold(body: CropPage()),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Yeni ürün ekle'));
    await t.pumpAndSettle();
    await t.tap(find.text('Katalogdan seç'));
    await t.pumpAndSettle();
    expect(find.text('Baklagiller'), findsOneWidget);
    expect(find.text('Enginar'), findsNothing);

    await t.tap(find.text('Kışlık ve yapraklı sebzeler'));
    await t.pumpAndSettle();
    expect(find.text('Enginar'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'KOLOKAS');
    await t.pumpAndSettle();
    expect(find.text('Enginar'), findsNothing);
    expect(find.text('Hasat: Eyl–May'), findsOneWidget);
    await t.tap(find.text('Ekle'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '2');
    await t.tap(find.widgetWithText(ElevatedButton, 'Ekle'));
    await t.pumpAndSettle();
    expect(AppStorage.farmCrops.last['name'], 'Taro');
    expect(find.byTooltip('Çiftliğinizde'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'xyz');
    await t.pumpAndSettle();
    expect(find.textContaining('Ürün bulunamadı'), findsOneWidget);
  });

  testWidgets('a typed Turkish name updates the crop that is already there', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CropPage())));
    await t.tap(find.text('Add New Crop'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'zeytin');
    await t.enterText(find.byType(TextField).last, '4');
    await t.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await t.pumpAndSettle();
    expect(AppStorage.farmCrops, hasLength(1));
    expect(AppStorage.farmCrops.single['hectares'], 4);
  });
}
