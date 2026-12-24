import 'package:material_ui/material_ui.dart';

import '../app_config.dart';
import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/gardens.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import '../widgets/advice_card.dart';
import '../widgets/app_header.dart';
import '../widgets/current_weather.dart';

/// Dropdown value that asks for the device location instead of a city.
const _locate = '__locate__';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static final _places = Listenable.merge([selectedCity, AppStorage.changed]);

  Future<void> _select(BuildContext context, String place) async {
    await AppStorage.perform(context, () async {
      await selectPlace(place);
    });
  }

  Future<void> _useLocation(BuildContext context) async {
    try {
      final place = await deviceLocator();
      if (context.mounted) await _select(context, place);
    } on LocationFailure catch (failure) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr(failure.message))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        AppHeader(),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              ListenableBuilder(
                // Garden names and places come from the saved crops.
                listenable: _places,
                builder: (context, _) => Container(
                  margin: EdgeInsets.only(bottom: 6),
                  padding: EdgeInsets.only(left: 14, right: 8),
                  decoration: BoxDecoration(
                    color: context.farm.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.farm.line),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCity.value,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(16),
                      dropdownColor: context.farm.surface,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: context.farm.accent,
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.farm.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      items: [
                        // The current position and every garden's position.
                        for (final geo in {
                          selectedCity.value,
                          for (final crop in AppStorage.farmCrops)
                            '${crop['place']}',
                        }.where((p) => parseGeoPlace(p) != null))
                          DropdownMenuItem(
                            value: geo,
                            child: Text('📍 ${context.placeName(geo)}'),
                          ),
                        DropdownMenuItem(
                          value: _locate,
                          child: Text(
                            '📍 ${context.tr('Use my location')}',
                            style: TextStyle(color: context.farm.leaf),
                          ),
                        ),
                        for (final name in supportedCities)
                          DropdownMenuItem(
                            value: name,
                            child: Text(context.placeName(name)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        value == _locate
                            ? _useLocation(context)
                            : _select(context, value);
                      },
                    ),
                  ),
                ),
              ),
              CurrentWeather(),
              SizedBox(height: 8),
              AdviceCard(),
            ],
          ),
        ),
      ],
    ),
  );
}
