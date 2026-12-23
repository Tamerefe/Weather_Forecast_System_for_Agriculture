import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_config.dart';
import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/gardens.dart';
import '../services/location_service.dart';
import '../services/water_budget.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import 'current_weather.dart';

/// Place of one garden, with the choice to change it.
class GardenPlaceCard extends StatelessWidget {
  const GardenPlaceCard({super.key, required this.crop});
  final String crop;

  Future<void> _choose(BuildContext context) async {
    const locate = '__locate__', follow = '__follow__';
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('Garden location')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, locate),
            child: Text(
              '📍 ${ctx.tr('Use my current location (stand in the garden)')}',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, follow),
            child: Text(ctx.tr('Follow the place on the Dashboard')),
          ),
          Divider(),
          for (final city in [
            ...cyprusCities,
            ...supportedCities.where((c) => !cyprusCities.contains(c)),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, city),
              child: Text(ctx.placeName(city)),
            ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    String? place = choice == follow ? null : choice;
    if (choice == locate) {
      try {
        place = await deviceLocator();
      } on LocationFailure catch (failure) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.tr(failure.message))));
        }
        return;
      }
    }
    if (!context.mounted) return;
    await AppStorage.perform(context, () => setGardenPlace(crop, place));
  }

  @override
  Widget build(BuildContext context) {
    final place = gardenPlace(crop);
    final geo = place == null ? null : parseGeoPlace(place);
    return Card(
      child: ListTile(
        leading: IconBadge(Icons.place_outlined),
        title: Text(
          context.tr('Garden location'),
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          place == null
              ? context.tr('Not set · uses the place on the Dashboard')
              : geo == null
              ? context.placeName(place)
              : '${geo.$1.toStringAsFixed(2)}, ${geo.$2.toStringAsFixed(2)}',
        ),
        trailing: Icon(Icons.edit_outlined, color: context.farm.muted),
        onTap: () => _choose(context),
      ),
    );
  }
}

/// Approximate irrigation for the coming week in one garden.
class WaterBudgetCard extends StatelessWidget {
  const WaterBudgetCard({
    super.key,
    required this.crop,
    required this.hectares,
    required this.weather,
  });
  final String crop;
  final double hectares;
  final WeatherController weather;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: selectedCity,
    builder: (context, city, _) {
      final place = gardenPlace(crop) ?? city;
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(Icons.water_drop, color: context.farm.water),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr('Weekly water budget'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              if (cropCoefficient(crop) == null)
                Text(context.tr('No published water data for this crop.'))
              else
                FutureBuilder<ForecastResult>(
                  key: ValueKey(place),
                  future: weather.forecastFor(place),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return LinearProgressIndicator();
                    }
                    final forecast = snapshot.data;
                    final budget = forecast == null
                        ? null
                        : weeklyWaterBudget(
                            forecast: forecast,
                            now: DateTime.now(),
                            crop: crop,
                            hectares: hectares,
                          );
                    if (budget == null) {
                      return TextButton(
                        onPressed: weather.refresh,
                        child: Text(
                          context.tr('Water budget needs the forecast · Retry'),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (forecast!.offlineSince != null)
                          OfflineNote(savedAt: forecast.offlineSince!),
                        _Budget(budget),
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

class _Budget extends StatelessWidget {
  const _Budget(this.budget);
  final WaterBudget budget;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    String cubic(double v) =>
        '${NumberFormat.decimalPattern(language).format(v.round())} m³';
    String mm(double v) => '${v.toStringAsFixed(0)} mm';
    final muted = TextStyle(color: context.farm.muted, fontSize: 12);
    if (budget.cropMm == 0) {
      return Text(
        context.tr(
          'Resting season: this crop normally needs no irrigation now.',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '≈ ${cubic(budget.irrigation)}',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
        ),
        Text(
          context.tr('irrigation for 7 days with drip'),
          style: TextStyle(color: context.farm.muted),
        ),
        SizedBox(height: 10),
        Text(
          context.trFill('Crop use {c} · forecast rain {r}', {
            'c': mm(budget.cropMm),
            'r': mm(budget.rainMm),
          }),
        ),
        if (budget.savedByRain.round() > 0)
          Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              context.trFill('Rain saves about {v} of irrigation', {
                'v': cubic(budget.savedByRain),
              }),
              style: TextStyle(
                color: context.farm.good,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        SizedBox(height: 10),
        Text(
          context.tr(
            'Upper estimate for a full-grown crop (FAO-56). Soil moisture and past rain are not included; check the soil before irrigating.',
          ),
          style: muted,
        ),
      ],
    );
  }
}
