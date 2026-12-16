import 'package:material_ui/material_ui.dart';

import '../app_config.dart';
import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../widgets/advice_card.dart';
import '../widgets/app_header.dart';
import '../widgets/current_weather.dart';

/// Dropdown value that asks for the device location instead of a city.
const _locate = '__locate__';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Future<void> _select(BuildContext context, String place) async {
    await AppStorage.perform(context, () async {
      await AppStorage.saveSelectedCity(place);
      selectedCity.value = place;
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
        const AppHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ValueListenableBuilder<String>(
                valueListenable: selectedCity,
                builder: (context, place, _) => DropdownButton<String>(
                  value: place,
                  isExpanded: true,
                  items: [
                    if (parseGeoPlace(place) != null)
                      DropdownMenuItem(
                        value: place,
                        child: Text('📍 ${context.tr('My location')}'),
                      ),
                    DropdownMenuItem(
                      value: _locate,
                      child: Text(
                        '📍 ${context.tr('Use my location')}',
                        style: const TextStyle(color: Colors.lightGreen),
                      ),
                    ),
                    for (final name in supportedCities)
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    value == _locate
                        ? _useLocation(context)
                        : _select(context, value);
                  },
                ),
              ),
              const CurrentWeather(),
              const SizedBox(height: 8),
              const AdviceCard(),
            ],
          ),
        ),
      ],
    ),
  );
}
