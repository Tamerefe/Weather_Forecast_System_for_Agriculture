import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../i18n.dart';
import 'app_storage.dart';

/// Calendar reminders: a phone notification [reminderLead] before each
/// upcoming farm event. Android keeps them across reboots.

const reminderLead = Duration(hours: 1);
const _channelId = 'calendar_reminders';
const _firstId = 1000;

/// Android allows a limited number of alarms per app; the nearest ones win.
const maxReminders = 50;

/// Scheduled reminders are available on Android only.
bool get eventRemindersSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class EventReminder {
  const EventReminder(this.at, this.title, this.body);

  /// Local time the notification should appear.
  final DateTime at;
  final String title;
  final String body;

  @override
  String toString() => '$at|$title|$body';
}

/// The next reminders for [events] after [now], nearest first, in [lang].
List<EventReminder> upcomingReminders(
  Map<DateTime, List<Map<String, dynamic>>> events,
  DateTime now,
  String lang,
) {
  final result = <EventReminder>[];
  for (final MapEntry(key: day, value: rows) in events.entries) {
    for (final event in rows) {
      final minutes = AppStorage.eventMinutes(event);
      if (minutes == null) continue;
      final start = DateTime(
        day.year,
        day.month,
        day.day,
        minutes ~/ 60,
        minutes % 60,
      );
      final at = start.subtract(reminderLead);
      if (!at.isAfter(now)) continue;
      final time =
          '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
      result.add(
        EventReminder(
          at,
          AppStorage.eventTitle(lang, event),
          fill(translate(lang, 'Starts at {time} · {category}'), {
            'time': time,
            'category': translate(lang, '${event['category']}'),
          }),
        ),
      );
    }
  }
  result.sort((a, b) => a.at.compareTo(b.at));
  return result.take(maxReminders).toList();
}

final _notifications = FlutterLocalNotificationsPlugin();
String? _lastScheduled;
Future<void> _queue = Future.value();

/// Keeps the scheduled reminders in step with the saved calendar.
void startEventReminders() {
  if (!eventRemindersSupported) return;
  AppStorage.changed.addListener(_scheduleSync);
  _scheduleSync();
}

void _scheduleSync() {
  // One sync at a time; a burst of changes ends with the latest state.
  _queue = _queue.then((_) => syncEventReminders()).catchError((Object e) {
    debugPrint('Reminder sync failed (${e.runtimeType})');
  });
}

/// Replaces the scheduled reminders with the current upcoming events.
Future<void> syncEventReminders() async {
  final enabled = AppStorage.loadNotificationsEnabled();
  final reminders = enabled
      ? upcomingReminders(
          AppStorage.loadEvents(),
          DateTime.now(),
          AppStorage.language,
        )
      : <EventReminder>[];
  final signature = reminders.join('\n');
  if (signature == _lastScheduled) return;

  await _notifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_farm'),
    ),
  );
  final pending = await _notifications.pendingNotificationRequests();
  for (final request in pending) {
    if (request.id >= _firstId && request.id < _firstId + maxReminders) {
      await _notifications.cancel(id: request.id);
    }
  }
  _lastScheduled = signature;
  if (reminders.isEmpty) return;

  final android = _notifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  if (await android?.areNotificationsEnabled() == false &&
      await android?.requestNotificationsPermission() != true) {
    _lastScheduled = null; // Try again after the next change.
    return;
  }
  final lang = AppStorage.language;
  for (final (i, reminder) in reminders.indexed) {
    await _notifications.zonedSchedule(
      id: _firstId + i,
      title: reminder.title,
      body: reminder.body,
      // An absolute instant; UTC needs no time zone database.
      scheduledDate: tz.TZDateTime.from(reminder.at.toUtc(), tz.UTC),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          translate(lang, 'Calendar reminders'),
          channelDescription: translate(
            lang,
            'A notification one hour before each farm event',
          ),
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
