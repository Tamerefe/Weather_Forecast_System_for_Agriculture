import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import '../i18n.dart';
import 'app_storage.dart';
import 'farm_advice.dart';
import 'gardens.dart';
import 'irrigation_alerts.dart';
import 'weather_service.dart';

/// Background alerts: every few hours Android wakes the app, which checks the
/// forecast of each garden and shows a notification when frost is expected
/// within the next 36 hours, or rain around planned irrigation.

const _taskName = 'frost-check';
const _channelId = 'frost_alerts';

/// Background alerts are available on Android only.
bool get frostAlertsSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

final _notifications = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void frostAlertDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    try {
      await AppStorage.init();
      await _initNotifications();
      await runAlertChecks();
    } catch (error) {
      debugPrint('Frost check failed (${error.runtimeType})');
    }
    // Returning true: a failed check simply waits for the next run.
    return true;
  });
}

/// Call once at startup so Android can run the background task.
Future<void> initFrostAlerts() async {
  if (!frostAlertsSupported) return;
  await Workmanager().initialize(frostAlertDispatcher);
  await _initNotifications();
}

Future<void> _initNotifications() => _notifications.initialize(
  settings: const InitializationSettings(
    android: AndroidInitializationSettings('ic_stat_farm'),
  ),
);

/// Turns frost alerts on (asking for notification permission) or off.
/// Returns false if the user refused the notification permission.
Future<bool> setFrostAlerts(bool enabled) =>
    _setAlerts(enabled, AppStorage.saveFrostAlertsEnabled);

/// The same for warnings before planned irrigation.
Future<bool> setRainAlerts(bool enabled) =>
    _setAlerts(enabled, AppStorage.saveRainAlertsEnabled);

Future<bool> _setAlerts(bool enabled, Future<void> Function(bool) save) async {
  if (!frostAlertsSupported) return false;
  if (enabled) {
    final granted = await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    if (granted == false) return false;
    await Workmanager().registerPeriodicTask(
      _taskName,
      _taskName,
      frequency: const Duration(hours: 3),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }
  await save(enabled);
  if (enabled) {
    // Check right away so nothing already in the forecast is missed.
    await runAlertChecks();
  } else if (!AppStorage.frostAlertsEnabled && !AppStorage.rainAlertsEnabled) {
    await Workmanager().cancelByUniqueName(_taskName);
  }
  return true;
}

/// Runs every enabled check; both use one background task.
Future<void> runAlertChecks() async {
  final service = WeatherService();
  await runFrostCheck(service: service);
  await runIrrigationCheck(
    service: service,
    now: DateTime.now(),
    notify: (id, title, body) => _show(
      id,
      title,
      body,
      const AndroidNotificationDetails(
        'irrigation_rain',
        'Irrigation rain alerts',
        channelDescription:
            'Warnings when rain is expected around planned irrigation',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  );
}

typedef FrostNotifier = Future<void> Function(String title, String body);

/// Checks every garden that has its own place, and the active crop at the
/// selected place otherwise. Notifies once per place, crop and day of frost.
Future<void> runFrostCheck({
  WeatherService? service,
  DateTime? now,
  FrostNotifier? notify,
}) async {
  if (!AppStorage.frostAlertsEnabled) return;
  final weather = service ?? WeatherService();
  final active = AppStorage.activeCropName;
  final gardens = <(String?, String)>{
    (active, gardenPlace(active) ?? savedPlace),
    for (final row in AppStorage.farmCrops)
      if (gardenPlace(row['name']) case final place?)
        (row['name'] as String, place),
  };
  final forecasts = <String, Future<ForecastResult>>{};
  for (final (i, (crop, place)) in gardens.indexed) {
    try {
      final result = await (forecasts[place] ??= weather.loadForecast(place));
      // Never alert from an old offline copy.
      if (result.offlineSince != null) continue;
      final threshold = frostThresholdFor(crop);
      final frost = findFrost(result.periods, threshold, now ?? DateTime.now());
      if (frost == null) continue;

      final t = frost.cityTime;
      final key = '$place|$crop|${t.year}-${t.month}-${t.day}';
      if (AppStorage.sentAlerts('frost').contains(key)) continue;

      final lang = AppStorage.language;
      final title =
          '${translate(lang, 'Frost risk')} · ${placeLabel(lang, place)}';
      final body = fill(
        translate(
          lang,
          '{t} °C expected at {when} for {crop} (threshold {th} °C)',
        ),
        {
          't': frost.temperature.toStringAsFixed(1),
          'when':
              '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:00',
          'crop': crop == null ? '-' : translate(lang, crop),
          'th': threshold.toStringAsFixed(0),
        },
      );
      // Ids 1-99 belong to frost alerts, one per garden.
      await (notify?.call(title, body) ??
          _show(1 + i % 99, title, body, _frostChannel));
      await AppStorage.addSentAlert('frost', key);
    } catch (error) {
      // One unreachable place must not stop the other gardens.
      debugPrint('Frost check failed (${error.runtimeType})');
    }
  }
}

const _frostChannel = AndroidNotificationDetails(
  _channelId,
  'Frost alerts',
  channelDescription: 'Warnings when frost is forecast for your crop',
  importance: Importance.high,
  priority: Priority.high,
);

Future<void> _show(
  int id,
  String title,
  String body,
  AndroidNotificationDetails channel,
) => _notifications.show(
  id: id,
  title: title,
  body: body,
  notificationDetails: NotificationDetails(android: channel),
);
