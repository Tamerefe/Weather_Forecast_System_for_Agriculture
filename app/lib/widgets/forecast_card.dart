import '../i18n.dart';

import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import 'current_weather.dart' show OfflineNote;
import 'forecast_chart.dart';

class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key, this.service});
  final WeatherService? service;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: selectedCity,
    builder: (context, city, _) =>
        _Forecast(city: city, service: service, key: ValueKey(city)),
  );
}

class _Forecast extends StatefulWidget {
  const _Forecast({
    required this.city,
    required this.service,
    required super.key,
  });
  final String city;
  final WeatherService? service;
  @override
  State<_Forecast> createState() => _ForecastState();
}

class _ForecastState extends State<_Forecast> {
  List<ForecastPeriod>? periods;
  DateTime? offlineSince;
  bool loading = false;
  bool failed = false;
  Future<void> load() async {
    if (loading) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final result = await (widget.service ?? WeatherService()).loadForecast(
        widget.city,
      );
      if (mounted) {
        setState(() {
          periods = result.periods;
          offlineSince = result.offlineSince;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      leading: IconBadge(Icons.date_range, color: FarmColors.forestLight),
      title: ValueListenableBuilder<int>(
        valueListenable: AppStorage.changed,
        builder: (context, _, child) => Text(
          '${context.tr('5-day forecast')} · ${context.placeName(widget.city)}',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      onExpansionChanged: (open) {
        if (open && periods == null) load();
      },
      children: [
        Builder(
          builder: (context) {
            if (failed) {
              return TextButton(
                onPressed: load,
                child: Text(context.tr('Forecast unavailable · Retry')),
              );
            }
            if (loading || periods == null) {
              return LinearProgressIndicator();
            }
            final days = <DateTime, List<ForecastPeriod>>{};
            for (final period in periods!) {
              final t = period.cityTime;
              (days[DateTime.utc(t.year, t.month, t.day)] ??= []).add(period);
            }
            return Column(
              children: [
                if (offlineSince != null)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: OfflineNote(savedAt: offlineSince!),
                  ),
                if (periods!.any((p) => p.temperature < 0))
                  ListTile(
                    leading: IconBadge(
                      Icons.ac_unit,
                      color: context.farm.water,
                    ),
                    title: Text(context.tr('Below-freezing forecast')),
                    subtitle: ValueListenableBuilder<int>(
                      valueListenable: AppStorage.changed,
                      builder: (context, _, child) =>
                          Text(context.placeName(widget.city)),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: ForecastChart(periods: periods!),
                ),
                for (final day in days.entries)
                  ExpansionTile(
                    title: Text(
                      MaterialLocalizations.of(context)
                          .formatMediumDate(day.key),
                    ),
                    children: [
                      for (final period in day.value)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            period.temperature < 0
                                ? Icons.ac_unit
                                : (period.rainChance ?? 0) >= 50
                                ? Icons.umbrella
                                : Icons.thermostat,
                            color: period.temperature < 0
                                ? context.farm.water
                                : context.farm.muted,
                          ),
                          title: Text(
                            '${period.cityTime.hour.toString().padLeft(2, "0")}:00 · ${period.temperature.toStringAsFixed(1)} °C',
                          ),
                          subtitle: period.rainChance == null
                              ? null
                              : Text(
                                  '${context.tr('Chance of precipitation')} ${period.rainChance}%',
                                ),
                        ),
                    ],
                  ),
                TextButton(
                  onPressed: load,
                  child: Text(context.tr('Refresh forecast')),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
