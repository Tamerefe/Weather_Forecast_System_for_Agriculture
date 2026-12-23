import 'weather_service.dart';

/// Rule-based farm advice from the forecast. The thresholds are simple,
/// conservative rules of thumb, not agronomic guarantees.

enum AdviceLevel { good, caution, bad }

class Advice {
  const Advice(
    this.activity,
    this.level,
    this.reason, [
    this.values = const {},
  ]);

  /// Translation key of the activity, e.g. 'Spraying'.
  final String activity;
  final AdviceLevel level;

  /// Translation key with `{name}` placeholders filled from [values].
  final String reason;
  final Map<String, String> values;
}

/// Approximate temperature (°C) below which frost damage becomes likely.
const Map<String, double> frostThresholds = {
  'olive': -3,
  'zeytin': -3,
  'lemon': 0,
  'limon': 0,
  'mandarin': -1,
  'mandalina': -1,
  'tomato': 2,
  'domates': 2,
  'cabbage': -4,
  'lahana': -4,
  // Crops suggested by the Cyprus crop map.
  'orange': -2,
  'portakal': -2,
  'grapefruit': -2,
  'greyfurt': -2,
  'barley': -8,
  'arpa': -8,
  'wheat': -8,
  'buğday': -8,
  'carob': -4,
  'keçiboynuzu': -4,
  'potato': -1,
  'patates': -1,
  'grape': -2,
  'üzüm': -2,
  'apple': -2,
  'elma': -2,
  'cherry': -2,
  'kiraz': -2,
  'banana': 2,
  'muz': 2,
  'avocado': -1,
  'avokado': -1,
};

const double defaultFrostThreshold = 0;

double frostThresholdFor(String? crop) =>
    frostThresholds[crop?.trim().toLowerCase()] ?? defaultFrostThreshold;

/// Forecast periods from the current 3-hour slot up to [hours] ahead.
List<ForecastPeriod> upcoming(
  List<ForecastPeriod> periods,
  DateTime now,
  int hours,
) {
  final from = now.toUtc().subtract(const Duration(hours: 3));
  final to = now.toUtc().add(Duration(hours: hours));
  return [
    for (final p in periods)
      if (p.utcTime.isAfter(from) && !p.utcTime.isAfter(to)) p,
  ];
}

/// Rain chance (%) from which irrigation should be postponed.
const postponeIrrigationRain = 60;

/// The highest rain chance (%) in [periods].
int maxRainChance(List<ForecastPeriod> periods) => periods.fold(
  0,
  (max, p) => (p.rainChance ?? 0) > max ? p.rainChance! : max,
);

String _num(double value) => value.toStringAsFixed(0);

/// The coldest upcoming period at or below [threshold], if any.
ForecastPeriod? findFrost(
  List<ForecastPeriod> periods,
  double threshold,
  DateTime now, {
  int hours = 36,
}) {
  ForecastPeriod? coldest;
  for (final p in upcoming(periods, now, hours)) {
    if (p.temperature <= threshold &&
        (coldest == null || p.temperature < coldest.temperature)) {
      coldest = p;
    }
  }
  return coldest;
}

List<Advice> farmAdvice({
  required List<ForecastPeriod> periods,
  required DateTime now,
  String? crop,
  double? currentWindKmh,
}) {
  final next6 = upcoming(periods, now, 6);
  final next12 = upcoming(periods, now, 12);
  final next24 = upcoming(periods, now, 24);
  final next48 = upcoming(periods, now, 48);
  if (next24.isEmpty) return const [];

  final advice = <Advice>[];

  // Spraying: drift with wind, wash-off with rain, evaporation with heat.
  final wind = currentWindKmh ?? next6.firstOrNull?.windKmh;
  final rain6 = maxRainChance(next6);
  final hot6 = next6.any((p) => p.temperature >= 30);
  if (rain6 >= 50) {
    advice.add(
      Advice('Spraying', AdviceLevel.bad, 'Rain likely within 6 hours ({p}%)', {
        'p': '$rain6',
      }),
    );
  } else if (wind != null && wind > 20) {
    advice.add(
      Advice('Spraying', AdviceLevel.bad, 'Too windy ({w} km/h): spray drift', {
        'w': _num(wind),
      }),
    );
  } else if ((wind != null && wind > 10) || rain6 >= 30 || hot6) {
    advice.add(
      const Advice(
        'Spraying',
        AdviceLevel.caution,
        'Possible, but prefer calm early morning or evening hours',
      ),
    );
  } else {
    advice.add(
      const Advice('Spraying', AdviceLevel.good, 'Low wind, no rain expected'),
    );
  }

  // Irrigation.
  final rain24 = maxRainChance(next24);
  final maxTemp24 = next24
      .map((p) => p.temperature)
      .reduce((a, b) => a > b ? a : b);
  if (rain24 >= postponeIrrigationRain) {
    advice.add(
      Advice('Irrigation', AdviceLevel.bad, 'Rain expected ({p}%): postpone', {
        'p': '$rain24',
      }),
    );
  } else if (maxTemp24 >= 30) {
    advice.add(
      Advice(
        'Irrigation',
        AdviceLevel.caution,
        'Hot day ({t} °C): irrigate early morning or evening',
        {'t': _num(maxTemp24)},
      ),
    );
  } else {
    advice.add(
      const Advice(
        'Irrigation',
        AdviceLevel.good,
        'No significant rain expected',
      ),
    );
  }

  // Harvest and other field work.
  final rain12 = maxRainChance(next12);
  advice.add(
    rain12 >= 50
        ? Advice(
            'Field work',
            AdviceLevel.bad,
            'Rain likely in 12 hours ({p}%)',
            {'p': '$rain12'},
          )
        : rain12 >= 30
        ? Advice(
            'Field work',
            AdviceLevel.caution,
            'Some rain possible ({p}%)',
            {'p': '$rain12'},
          )
        : const Advice(
            'Field work',
            AdviceLevel.good,
            'Dry conditions expected',
          ),
  );

  advice.add(frostAdvice(next48, crop));
  return advice;
}

/// Frost advice for [crop] over [periods], which must not be empty.
Advice frostAdvice(List<ForecastPeriod> periods, String? crop) {
  final threshold = frostThresholdFor(crop);
  final lowest = periods.reduce(
    (a, b) => a.temperature <= b.temperature ? a : b,
  );
  final when =
      '${lowest.cityTime.day.toString().padLeft(2, '0')}.${lowest.cityTime.month.toString().padLeft(2, '0')} ${lowest.cityTime.hour.toString().padLeft(2, '0')}:00';
  final values = {
    't': lowest.temperature.toStringAsFixed(1),
    'th': _num(threshold),
    'when': when,
  };
  return lowest.temperature <= threshold
      ? Advice(
          'Frost',
          AdviceLevel.bad,
          'Frost risk: {t} °C at {when} (threshold {th} °C)',
          values,
        )
      : lowest.temperature <= threshold + 3
      ? Advice(
          'Frost',
          AdviceLevel.caution,
          'Close to the frost threshold: lowest {t} °C at {when}',
          values,
        )
      : Advice(
          'Frost',
          AdviceLevel.good,
          'No frost expected (lowest {t} °C)',
          values,
        );
}
