import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/farm_advice.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import 'current_weather.dart';

/// "Is today suitable?" card on the Dashboard.
class AdviceCard extends StatelessWidget {
  const AdviceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final weather = WeatherScope.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: AppStorage.changed,
      builder: (context, _, child) {
        final crop = AppStorage.activeCropName;
        return Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconBadge(Icons.agriculture, color: context.farm.leaf),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.tr('Is today suitable?'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                if (crop != null)
                  Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      style: TextStyle(color: context.farm.muted),
                      context.trFill(
                        'For {crop} · frost threshold {th} °C (approx.)',
                        {
                          'crop': context.tr(crop),
                          'th': frostThresholdFor(crop).toStringAsFixed(0),
                        },
                      ),
                    ),
                  ),
                SizedBox(height: 8),
                FutureBuilder<(ForecastResult, WeatherData)>(
                  future: _load(weather),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return TextButton(
                        onPressed: weather.refresh,
                        child: Text(
                          context.tr('Advice needs the forecast · Retry'),
                        ),
                      );
                    }
                    final data = snapshot.data;
                    if (data == null) return LinearProgressIndicator();
                    final (forecast, observation) = data;
                    final items = farmAdvice(
                      periods: forecast.periods,
                      now: DateTime.now(),
                      crop: crop,
                      currentWindKmh: observation.offlineSince == null
                          ? observation.windKmh
                          : null,
                    );
                    if (items.isEmpty) {
                      return TextButton(
                        onPressed: weather.refresh,
                        child: Text(
                          context.tr('Advice needs the forecast · Retry'),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (forecast.offlineSince != null)
                          OfflineNote(savedAt: forecast.offlineSince!),
                        for (final item in items) _AdviceTile(item),
                        SizedBox(height: 4),
                        Text(
                          context.tr(
                            'Rule-based guidance from the forecast. Check local conditions before acting.',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static final _cache = Expando<Future<(ForecastResult, WeatherData)>>();

  /// One combined future per loaded forecast, so rebuilds do not restart it.
  Future<(ForecastResult, WeatherData)> _load(WeatherController weather) =>
      _cache[weather.forecast] ??= Future.wait([
        weather.forecast,
        weather.observation,
      ]).then((r) => (r[0] as ForecastResult, r[1] as WeatherData));
}

class _AdviceTile extends StatelessWidget {
  const _AdviceTile(this.advice);
  final Advice advice;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (advice.level) {
      AdviceLevel.good => (Icons.check_circle, context.farm.good),
      AdviceLevel.caution => (
        Icons.warning_amber_rounded,
        context.farm.caution,
      ),
      AdviceLevel.bad => (Icons.cancel, context.farm.bad),
    };
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: Icon(icon, color: color, size: 28),
        title: Text(
          context.tr(advice.activity),
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(context.trFill(advice.reason, advice.values)),
      ),
    );
  }
}
