import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import '../app_config.dart';
import '../i18n.dart';
import 'app_storage.dart';
import 'farm_advice.dart';
import 'weather_service.dart';

/// Background frost alerts: every few hours Android wakes the app, which
/// checks the forecast for the selected place and active crop and shows a
/// notification when frost is expected within the next 36 hours.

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
      await runFrostCheck();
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

/// Turns alerts on (asking for notification permission) or off.
/// Returns false if the user refused the notification permission.
Future<bool> setFrostAlerts(bool enabled) async {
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
    await AppStorage.saveFrostAlertsEnabled(true);
    // Check right away so a frost already in the forecast is not missed.
    await runFrostCheck();
  } else {
    await Workmanager().cancelByUniqueName(_taskName);
    await AppStorage.saveFrostAlertsEnabled(false);
  }
  return true;
}

typedef FrostNotifier = Future<void> Function(String title, String body);

/// Checks the forecast and notifies once per place and day of frost.
/// Returns the notified period, or null when nothing was sent.
Future<ForecastPeriod?> runFrostCheck({
  WeatherService? service,
  DateTime? now,
  FrostNotifier? notify,
}) async {
  if (!AppStorage.frostAlertsEnabled) return null;
  final saved = AppStorage.loadSelectedCity();
  final place =
      saved != null &&
          (supportedCities.contains(saved) || parseGeoPlace(saved) != null)
      ? saved
      : supportedCities.first;
  final crop = AppStorage.activeCropName;
  final result = await (service ?? WeatherService()).loadForecast(place);
  // Never alert from an old offline copy.
  if (result.offlineSince != null) return null;
  final threshold = frostThresholdFor(crop);
  final frost = findFrost(result.periods, threshold, now ?? DateTime.now());
  if (frost == null) return null;

  final t = frost.cityTime;
  final key = '$place|${t.year}-${t.month}-${t.day}';
  if (AppStorage.lastFrostAlert == key) return null;

  final lang = AppStorage.language;
  final placeName = parseGeoPlace(place) == null
      ? translate(lang, place)
      : translate(lang, 'My location');
  final title = '${translate(lang, 'Frost risk')} · $placeName';
  final body = fill(
    translate(lang, '{t} °C expected at {when} for {crop} (threshold {th} °C)'),
    {
      't': frost.temperature.toStringAsFixed(1),
      'when':
          '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:00',
      'crop': crop == null ? '-' : translate(lang, crop),
      'th': threshold.toStringAsFixed(0),
    },
  );
  await (notify ?? _show)(title, body);
  await AppStorage.saveLastFrostAlert(key);
  return frost;
}

Future<void> _show(String title, String body) => _notifications.show(
  id: 1,
  title: title,
  body: body,
  notificationDetails: const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Frost alerts',
      channelDescription: 'Warnings when frost is forecast for your crop',
      importance: Importance.high,
      priority: Priority.high,
    ),
  ),
);
