import '../i18n.dart';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../services/weather_service.dart';
import '../theme.dart';

/// Owns the active request for both weather tabs during one app session.
class WeatherController extends ChangeNotifier {
  WeatherController({WeatherService? service})
    : _service = service ?? WeatherService() {
    _loadCity();
    selectedCity.addListener(_loadCity);
    AppStorage.changed.addListener(_languageChanged);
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

  /// Forecasts of gardens in other places, kept until the next refresh.
  final _others = <String, Future<ForecastResult>>{};

  Future<ForecastResult> forecastFor(String place) => place == city
      ? forecast
      : _others[place] ??= (_service.loadForecast(place)..ignore());

  String _language = AppStorage.language;

  /// Reloads so weather descriptions follow the app language.
  void _languageChanged() {
    if (_language == AppStorage.language) return;
    _language = AppStorage.language;
    _loadCity();
  }

  void _loadCity() {
    observation = _service.getWeather(city);
    _forecast = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    observation = _service.getWeather(city, forceRefresh: true);
    _forecast = null;
    _others.clear();
    notifyListeners();
    await observation;
  }

  @override
  void dispose() {
    selectedCity.removeListener(_loadCity);
    AppStorage.changed.removeListener(_languageChanged);
    super.dispose();
  }
}

class WeatherScope extends InheritedNotifier<WeatherController> {
  const WeatherScope({
    super.key,
    required WeatherController controller,
    required super.child,
  }) : super(notifier: controller);
  static WeatherController of(BuildContext context) => maybeOf(context)!;
  static WeatherController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WeatherScope>()?.notifier;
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
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.symmetric(vertical: 6),
    padding: EdgeInsets.fromLTRB(20, 18, 12, 8),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [FarmColors.forestLight, FarmColors.forest],
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: FarmColors.forest.withValues(alpha: 0.25),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: Colors.white),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 18, color: Colors.white70),
              SizedBox(width: 4),
              Expanded(
                // A garden is named after its crop.
                child: ValueListenableBuilder<int>(
                  valueListenable: AppStorage.changed,
                  builder: (context, _, child) => Text(
                    '${context.tr('Current weather')} (${context.placeName(city)})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          FutureBuilder<WeatherData>(
            future: observation,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: LinearProgressIndicator(
                    color: FarmColors.sun,
                    backgroundColor: Colors.white24,
                  ),
                );
              }
              if (!data.success) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(context.tr(data.error!)),
                );
              }
              final (icon, iconColor) = weatherIcon(data.condition);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data.offlineSince != null)
                    OfflineNote(savedAt: data.offlineSince!, onDark: true),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.temperatureText,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 56,
                                height: 1.15,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            if (data.condition != null)
                              Text(
                                _capitalized(data.condition!),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(icon, size: 76, color: iconColor),
                      SizedBox(width: 8),
                    ],
                  ),
                  SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Pill(
                        Icons.water_drop_outlined,
                        '${context.tr('Humidity')} ${data.humidityText}',
                      ),
                      _Pill(
                        Icons.air,
                        '${context.tr('Wind')} ${data.windText}',
                      ),
                    ],
                  ),
                  if (data.observedAt != null)
                    Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        '${context.tr('Observed')} ${DateFormat.yMd(Localizations.localeOf(context).languageCode).add_jm().format(data.observedAt!.toLocal())}',
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ),
                ],
              );
            },
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: WeatherScope.of(context).refresh,
              icon: Icon(Icons.refresh, size: 18),
              label: Text(context.tr('Refresh Weather')),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.white),
        SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ],
    ),
  );
}

String _capitalized(String text) {
  if (text.isEmpty) return text;
  final first = text.characters.first;
  // Turkish dotted i: "ılık" -> "Ilık", "ince" -> "İnce".
  final upper = first == 'i' && AppStorage.language == 'tr'
      ? 'İ'
      : first.toUpperCase();
  return upper + text.characters.skip(1).string;
}

/// Icon and colour for an OpenWeatherMap description (English or Turkish).
(IconData, Color) weatherIcon(String? condition) {
  final c = (condition ?? '').toLowerCase();
  bool has(List<String> words) => words.any(c.contains);
  if (has(['thunder', 'gök gürültü', 'fırtına'])) {
    return (Icons.thunderstorm, Colors.white);
  }
  if (has(['snow', 'sleet', 'kar'])) return (Icons.ac_unit, Colors.white);
  if (has(['rain', 'drizzle', 'shower', 'yağmur', 'çisenti', 'sağanak'])) {
    return (Icons.umbrella, Colors.white);
  }
  if (has(['mist', 'fog', 'haze', 'smoke', 'dust', 'sis', 'pus', 'duman'])) {
    return (Icons.foggy, Colors.white);
  }
  if (has(['few clouds', 'scattered', 'az bulut', 'parçalı'])) {
    return (Icons.wb_cloudy, FarmColors.sun);
  }
  if (has(['cloud', 'bulut', 'kapalı'])) return (Icons.cloud, Colors.white);
  return (Icons.wb_sunny_rounded, FarmColors.sun);
}

/// Shown when the data on screen is the last copy saved on the device.
class OfflineNote extends StatelessWidget {
  const OfflineNote({super.key, required this.savedAt, this.onDark = false});
  final DateTime savedAt;
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final time = DateFormat.yMd(Localizations.localeOf(context).languageCode)
        .add_jm()
        .format(savedAt.toLocal());
    final color = onDark ? FarmColors.sun : context.farm.caution;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: color),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              context.trFill('Offline · last updated {time}', {'time': time}),
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
