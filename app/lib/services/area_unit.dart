import 'package:intl/intl.dart';

import '../i18n.dart';
import 'app_storage.dart';

/// Unit in which areas are typed and shown. Areas are always stored in
/// hectares, so changing the unit never changes the farm.
enum AreaUnit {
  hectare(1, 'Hectares', 'hectares', 'Hectares'),

  /// 14,400 square feet, about 1,338 m².
  donumCyprus(0.1337803776, 'Donums', 'donums', 'Donum, Cyprus (1,338 m²)'),

  /// The metric dönüm used in Türkiye, 1,000 m².
  donumTurkiye(0.1, 'Donums', 'donums', 'Donum, Türkiye (1,000 m²)');

  const AreaUnit(this.inHectares, this.fieldName, this.shortName, this.label);
  final double inHectares;

  /// Translation keys: input hint, text after a number, and settings choice.
  final String fieldName, shortName, label;

  static AreaUnit get current =>
      AreaUnit.values.asNameMap()[AppStorage.areaUnit] ?? hectare;

  double toHectares(double value) => value * inHectares;

  /// For example "12 hectares" or "5 dönüm".
  String format(double hectares, String language) =>
      '${NumberFormat.decimalPattern(language).format(hectares / inHectares)} '
      '${translate(language, shortName)}';
}
