import '../i18n.dart';
import 'app_storage.dart';
import 'farm_advice.dart';
import 'gardens.dart';
import 'weather_service.dart';

/// How far ahead planned irrigation is checked, and how long after its start
/// rain still makes it unnecessary.
const irrigationLookahead = Duration(hours: 24);
const rainAfterStart = Duration(hours: 12);

typedef IrrigationNotifier = Future<void> Function(
  int id,
  String title,
  String body,
);

/// The crop of a planned irrigation. Older entries only have it in the title.
String? irrigationCrop(Map<String, dynamic> event) {
  if (event['crop'] is String) return event['crop'] as String;
  final parts = '${event['title']}'.split(' • ');
  return parts.length == 2 ? parts[1] : null;
}

/// Suggests postponing planned irrigation when rain is likely before it or
/// soon after it starts. Each entry is announced once.
Future<void> runIrrigationCheck({
  required WeatherService service,
  required DateTime now,
  required IrrigationNotifier notify,
}) async {
  if (!AppStorage.rainAlertsEnabled) return;
  final lang = AppStorage.language;
  final forecasts = <String, Future<ForecastResult>>{};
  for (final MapEntry(key: day, value: rows)
      in AppStorage.loadEvents().entries) {
    for (final event in rows) {
      final minutes = AppStorage.eventMinutes(event);
      if (event['category'] != 'Irrigation' || minutes == null) continue;
      final start = DateTime(
        day.year,
        day.month,
        day.day,
        minutes ~/ 60,
        minutes % 60,
      );
      if (!start.isAfter(now) || start.isAfter(now.add(irrigationLookahead))) {
        continue;
      }
      final date = '${day.year}-${day.month}-${day.day}';
      final key = '$date|$minutes|${event['id'] ?? event['title']}';
      if (AppStorage.sentAlerts('rain').contains(key)) continue;

      final crop = irrigationCrop(event);
      final place = gardenPlace(crop) ?? savedPlace;
      try {
        final forecast = await (forecasts[place] ??= service.loadForecast(
          place,
        ));
        // Never advise from an old offline copy.
        if (forecast.offlineSince != null) continue;
        final periods = [
          for (final p in upcoming(forecast.periods, now, 48))
            if (!p.utcTime.isAfter(start.add(rainAfterStart).toUtc())) p,
        ];
        final chance = maxRainChance(periods);
        if (chance < postponeIrrigationRain) continue;
        final amount = periods.fold<double>(0, (sum, p) => sum + p.rainMm);
        await notify(
          200 + key.hashCode.abs() % 500,
          translate(lang, 'Rain expected: postpone irrigation'),
          fill(
            translate(
              lang,
              '{crop} · planned {time} · rain chance {p}%, about {mm} mm',
            ),
            {
              'crop': crop == null
                  ? '${event['title']}'
                  : translate(lang, crop),
              'time':
                  '${day.day.toString().padLeft(2, '0')}.${day.month.toString().padLeft(2, '0')} ${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}',
              'p': '$chance',
              'mm': amount.toStringAsFixed(0),
            },
          ),
        );
        await AppStorage.addSentAlert('rain', key);
      } catch (_) {
        // One unreachable place must not stop the other gardens; this entry
        // is checked again on the next run.
      }
    }
  }
}
