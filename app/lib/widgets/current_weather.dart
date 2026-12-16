import '../i18n.dart';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/weather_service.dart';

/// Owns the active request for both weather tabs during one app session.
class WeatherController extends ChangeNotifier {
  WeatherController({WeatherService? service})
    : _service = service ?? WeatherService() {
    _loadCity();
    selectedCity.addListener(_loadCity);
  }
  final WeatherService _service;
  late Future<WeatherData> observation;
  Future<ForecastResult>? _forecast;

  /// Loaded on first use, so screens without advice make no forecast request.
  Future<ForecastResult> get forecast =>
      _forecast ??= _service.loadForecast(city)
        // Errors are shown by the widgets that await this future.
        ..ignore();
  String get city => selectedCity.value;

  void _loadCity() {
    observation = _service.getWeather(city);
    _forecast = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    observation = _service.getWeather(city, forceRefresh: true);
    _forecast = null;
    notifyListeners();
    await observation;
  }

  @override
  void dispose() {
    selectedCity.removeListener(_loadCity);
    super.dispose();
  }
}

class WeatherScope extends InheritedNotifier<WeatherController> {
  const WeatherScope({
    super.key,
    required WeatherController controller,
    required super.child,
  }) : super(notifier: controller);
  static WeatherController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WeatherScope>()!.notifier!;
}

class CurrentWeather extends StatelessWidget {
  const CurrentWeather({super.key});
  @override
  Widget build(BuildContext context) {
    final state = WeatherScope.of(context);
    return _Observation(
      key: ValueKey(state.city),
      city: state.city,
      observation: state.observation,
    );
  }
}

class _Observation extends StatelessWidget {
  const _Observation({
    required super.key,
    required this.city,
    required this.observation,
  });
  final String city;
  final Future<WeatherData> observation;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${context.tr('Current weather')} (${context.placeName(city)})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          FutureBuilder<WeatherData>(
            future: observation,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) return const LinearProgressIndicator();
              if (!data.success) return Text(context.tr(data.error!));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data.offlineSince != null)
                    OfflineNote(savedAt: data.offlineSince!),
                  Text(
                    data.temperatureText,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (data.condition != null) Text(data.condition!),
                  Text('${context.tr('Humidity')} ${data.humidityText}'),
                  Text('${context.tr('Wind')} ${data.windText}'),
                  if (data.observedAt != null)
                    Text(
                      '${context.tr('Observed')} ${DateFormat.yMd(Localizations.localeOf(context).languageCode).add_jm().format(data.observedAt!.toLocal())}',
                    ),
                ],
              );
            },
          ),
          TextButton.icon(
            onPressed: WeatherScope.of(context).refresh,
            icon: const Icon(Icons.refresh),
            label: Text(context.tr('Refresh Weather')),
          ),
        ],
      ),
    ),
  );
}

/// Shown when the data on screen is the last copy saved on the device.
class OfflineNote extends StatelessWidget {
  const OfflineNote({super.key, required this.savedAt});
  final DateTime savedAt;
  @override
  Widget build(BuildContext context) {
    final time = DateFormat.yMd(Localizations.localeOf(context).languageCode)
        .add_jm()
        .format(savedAt.toLocal());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 18, color: Colors.amber),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              context.trFill('Offline · last updated {time}', {'time': time}),
              style: const TextStyle(color: Colors.amber),
            ),
          ),
        ],
      ),
    );
  }
}
