import 'dart:math' as math;

import 'weather_service.dart';

/// Approximate weekly irrigation need after FAO Irrigation and Drainage
/// Paper 56: crop need = crop coefficient x reference evapotranspiration,
/// less forecast rain. It knows nothing about the soil or past rain.

/// Mid-season crop coefficients from FAO-56, Table 12 (no ground cover; 70%
/// canopy for citrus, wine grapes, established bananas). Crops that are not
/// in the table, such as carob, are left out on purpose.
const _coefficients = {
  'olive': 0.70,
  'orange': 0.65,
  'mandarin': 0.65,
  'lemon': 0.65,
  'grapefruit': 0.65,
  'barley': 1.15,
  'wheat': 1.15,
  'potato': 1.15,
  'tomato': 1.15,
  'cabbage': 1.05,
  'grape': 0.70,
  'apple': 0.95,
  'cherry': 0.95,
  'banana': 1.20,
  'avocado': 0.85,
};

/// Turkish names a grower may have typed for the same crops.
const _aliases = {
  'zeytin': 'olive',
  'portakal': 'orange',
  'mandalina': 'mandarin',
  'limon': 'lemon',
  'greyfurt': 'grapefruit',
  'arpa': 'barley',
  'buğday': 'wheat',
  'patates': 'potato',
  'domates': 'tomato',
  'lahana': 'cabbage',
  'üzüm': 'grape',
  'elma': 'apple',
  'kiraz': 'cherry',
  'muz': 'banana',
  'avokado': 'avocado',
};

/// Months (from, to) without leaves or without a crop in the field.
const _resting = {
  'grape': (11, 3),
  'apple': (11, 3),
  'cherry': (11, 3),
  'wheat': (7, 10),
  'barley': (6, 10),
};

/// Share of irrigation water that reaches the roots with drip irrigation.
const dripEfficiency = 0.9;

/// Share of rain assumed to be useful to the crop.
const usefulRain = 0.8;

String _key(String crop) {
  final name = crop.trim().toLowerCase();
  return _aliases[name] ?? name;
}

double? cropCoefficient(String crop) => _coefficients[_key(crop)];

bool isResting(String crop, int month) {
  final range = _resting[_key(crop)];
  if (range == null) return false;
  final (from, to) = range;
  return from <= to
      ? month >= from && month <= to
      : month >= from || month <= to;
}

/// Water equivalent of extraterrestrial radiation in mm/day (FAO-56 eq. 21).
double extraterrestrialRadiation(double latitude, int dayOfYear) {
  final phi = latitude * math.pi / 180;
  final angle = 2 * math.pi * dayOfYear / 365;
  final distance = 1 + 0.033 * math.cos(angle);
  final declination = 0.409 * math.sin(angle - 1.39);
  final sunset = math.acos(
    (-math.tan(phi) * math.tan(declination)).clamp(-1.0, 1.0),
  );
  final megajoules =
      24 *
      60 /
      math.pi *
      0.0820 *
      distance *
      (sunset * math.sin(phi) * math.sin(declination) +
          math.cos(phi) * math.cos(declination) * math.sin(sunset));
  return 0.408 * megajoules;
}

/// Reference evapotranspiration in mm/day (Hargreaves, FAO-56 eq. 52).
double referenceEvapotranspiration({
  required double min,
  required double max,
  required double radiation,
}) => math.max(
  0,
  0.0023 * ((min + max) / 2 + 17.8) * math.sqrt(max - min) * radiation,
);

class WaterBudget {
  const WaterBudget({
    required this.cropMm,
    required this.rainMm,
    required this.hectares,
  });

  /// What the crop uses in a week, and the forecast rain, in mm.
  final double cropMm, rainMm;
  final double hectares;

  double get _coveredMm => math.min(cropMm, rainMm * usefulRain);

  /// 1 mm on 1 hectare is 10 m³.
  double _cubicMetres(double mm) => mm * 10 * hectares / dripEfficiency;

  /// Irrigation for the week in m³.
  double get irrigation => _cubicMetres(cropMm - _coveredMm);

  /// Irrigation the forecast rain makes unnecessary, in m³.
  double get savedByRain => _cubicMetres(_coveredMm);
}

/// Null when the crop is not in the FAO table or the forecast is too short.
WaterBudget? weeklyWaterBudget({
  required ForecastResult forecast,
  required DateTime now,
  required String crop,
  required double hectares,
}) {
  final coefficient = cropCoefficient(crop);
  final latitude = forecast.latitude;
  if (coefficient == null || latitude == null) return null;

  final from = now.toUtc().subtract(const Duration(hours: 3));
  final days = <DateTime, List<ForecastPeriod>>{};
  var rain = 0.0;
  for (final p in forecast.periods) {
    if (!p.utcTime.isAfter(from)) continue;
    rain += p.rainMm;
    final t = p.cityTime;
    (days[DateTime.utc(t.year, t.month, t.day)] ??= []).add(p);
  }
  // Only whole days have a real minimum and maximum.
  days.removeWhere((_, periods) => periods.length < 8);
  if (days.length < 3) return null;

  var total = 0.0;
  for (final MapEntry(key: day, value: periods) in days.entries) {
    final temperatures = periods.map((p) => p.temperature);
    total += referenceEvapotranspiration(
      min: temperatures.reduce(math.min),
      max: temperatures.reduce(math.max),
      radiation: extraterrestrialRadiation(
        latitude,
        day.difference(DateTime.utc(day.year)).inDays + 1,
      ),
    );
  }
  return WaterBudget(
    cropMm: isResting(crop, now.month)
        ? 0
        : total / days.length * 7 * coefficient,
    rainMm: rain,
    hectares: hectares,
  );
}
