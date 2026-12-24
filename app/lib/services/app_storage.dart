import '../i18n.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppStorage {
  AppStorage._();
  static late SharedPreferences _prefs;
  static bool _ready = false;

  /// False until [init] has run (e.g. in plain unit tests).
  static bool get ready => _ready;
  static final changed = ValueNotifier<int>(0);
  static Future<void>? _pending;
  static final Map<String, Object?> _values = {};

  static Future<void> init() async {
    final pending = _pending;
    if (pending != null) await pending;
    _prefs = await SharedPreferences.getInstance();
    await _prefs.reload();
    _ready = true;
    _values.clear();
    for (final key in _prefs.getKeys()) {
      _values[key] = _prefs.get(key);
    }
  }

  static Future<void> perform(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Local storage write failed (${error.runtimeType})');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'Could not save changes on this device. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  static Future<void> _edit(
    String key,
    Object Function() update, {
    bool notify = true,
  }) {
    Future<void> commit() async {
      final value = update();
      final saved = value is bool
          ? await _prefs.setBool(key, value)
          : await _prefs.setString(key, value as String);
      if (!saved) throw StateError('Storage rejected write');
      _values[key] = value;
      if (notify) changed.value++;
    }

    final previous = _pending;
    final next = previous == null ? commit() : previous.then((_) => commit());
    final tail = next.catchError((Object _) {});
    _pending = tail;
    tail.then((_) {
      if (identical(_pending, tail)) _pending = null;
    });
    return next;
  }

  static String? _string(String key) =>
      _values[key] is String ? _values[key] as String : null;
  static dynamic _json(String key) {
    final raw = _string(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  static String? loadSelectedCity() => _string('selected_city');

  /// Name of the crop shown on Crop and used for advice and frost alerts.
  static String? get activeCropName {
    final names = [for (final crop in farmCrops) crop['name'] as String];
    final saved = loadSelectedCrop();
    return saved != null && saved.isNotEmpty ? saved : names.firstOrNull;
  }

  static const _offlineKey = 'offline_weather';
  static const _offlineLimit = 12;

  /// Saves the last good weather response so it can be shown offline.
  /// Keeps the most recent [_offlineLimit] locations and endpoints.
  static Future<void> saveOfflineCopy(String key, String body) {
    if (!_ready) return Future.value();
    return _edit(_offlineKey, () {
      final data = _json(_offlineKey);
      final copies = <String, dynamic>{
        if (data is Map)
          for (final e in data.entries)
            if (e.key != key && e.value is Map) e.key as String: e.value,
      };
      copies[key] = {
        'at': DateTime.now().toUtc().toIso8601String(),
        'body': body,
      };
      final keys = copies.keys.toList()
        ..sort((a, b) => '${copies[a]['at']}'.compareTo('${copies[b]['at']}'));
      if (keys.length > _offlineLimit) {
        keys.take(keys.length - _offlineLimit).forEach(copies.remove);
      }
      return jsonEncode(copies);
    }, notify: false);
  }

  static ({String body, DateTime savedAt})? loadOfflineCopy(String key) {
    if (!_ready) return null;
    final data = _json(_offlineKey);
    final entry = data is Map ? data[key] : null;
    if (entry is! Map || entry['body'] is! String) return null;
    final at = DateTime.tryParse('${entry['at']}');
    if (at == null) return null;
    return (body: entry['body'] as String, savedAt: at.toUtc());
  }

  static bool get frostAlertsEnabled => _values['frost_alerts'] == true;
  static Future<void> saveFrostAlertsEnabled(bool value) =>
      _edit('frost_alerts', () => value);

  /// Warnings before planned irrigation when rain is expected.
  static bool get rainAlertsEnabled => _values['rain_alerts'] == true;
  static Future<void> saveRainAlertsEnabled(bool value) =>
      _edit('rain_alerts', () => value);

  static const _sentLimit = 100;

  /// Keys of the notifications already sent for [kind], to avoid repeats.
  static List<String> sentAlerts(String kind) {
    final keys = _json('sent_$kind');
    return keys is List ? keys.whereType<String>().toList() : [];
  }

  static Future<void> addSentAlert(String kind, String key) =>
      _edit('sent_$kind', () {
        final keys = [...sentAlerts(kind), key];
        return jsonEncode(
          keys
              .skip(keys.length > _sentLimit ? keys.length - _sentLimit : 0)
              .toList(),
        );
      }, notify: false);

  static Future<void> saveSelectedCity(String city) =>
      _edit('selected_city', () => city);
  static bool loadNotificationsEnabled() =>
      _values['notifications_enabled'] != false;
  static Future<void> saveNotificationsEnabled(bool value) =>
      _edit('notifications_enabled', () => value);
  static String get language => _string('language') == 'tr' ? 'tr' : 'en';
  static Future<void> saveLanguage(String value) =>
      _edit('language', () => value);

  /// 'system' (follow the phone), 'light' or 'dark'.
  static String get themeMode => switch (_string('theme_mode')) {
    'light' => 'light',
    'dark' => 'dark',
    _ => 'system',
  };
  static Future<void> saveThemeMode(String value) =>
      _edit('theme_mode', () => value);

  /// Name of the chosen `AreaUnit`; null means hectares.
  static String? get areaUnit => _string('area_unit');
  static Future<void> saveAreaUnit(String value) =>
      _edit('area_unit', () => value);
  static String get profileName =>
      _string('profile_name') ?? translate(language, 'Farmer');
  static Future<void> saveName(String value) =>
      _edit('profile_name', () => value.trim());

  static DateTime dayKey(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day);
  static bool _validMinutes(dynamic minutes) =>
      minutes is int && minutes >= 0 && minutes < 1440;

  /// Minutes after midnight of an event, also for legacy "HH:MM" rows;
  /// null when the time cannot be read.
  static int? eventMinutes(Map<String, dynamic> event) {
    final minutes = event['minutes'];
    if (_validMinutes(minutes)) return minutes as int;
    final match = RegExp(r'^(\d{1,2}):(\d{2})$')
        .firstMatch('${event['time'] ?? ''}'.trim());
    if (match == null) return null;
    final value = int.parse(match[1]!) * 60 + int.parse(match[2]!);
    return _validMinutes(value) && int.parse(match[2]!) < 60 ? value : null;
  }

  /// Title of an event in [language]. Work planned on the Crop page is stored
  /// as "category • crop" in English; other titles are shown as typed.
  static String eventTitle(String language, Map<String, dynamic> event) {
    final title = '${event['title']}';
    final prefix = '${event['category']} • ';
    if (!title.startsWith(prefix)) return title;
    final category = translate(language, '${event['category']}');
    return '$category • ${translate(language, title.substring(prefix.length))}';
  }

  static String eventTime(BuildContext context, Map<String, dynamic> event) {
    final minutes = event['minutes'];
    if (_validMinutes(minutes)) {
      return TimeOfDay(
        hour: minutes ~/ 60,
        minute: minutes % 60,
      ).format(context);
    }
    return event['time'] as String;
  }

  static Map<DateTime, List<Map<String, dynamic>>> loadEvents() {
    final result = <DateTime, List<Map<String, dynamic>>>{};
    final data = _json('calendar_events');
    if (data is! Map) return result;
    for (final entry in data.entries) {
      final date = DateTime.tryParse('${entry.key}T00:00:00Z');
      if (date == null ||
          date.toIso8601String().split('T').first != entry.key ||
          entry.value is! List) {
        continue;
      }
      final rows = <Map<String, dynamic>>[];
      for (final e in entry.value) {
        if (e is! Map ||
            e['title'] is! String ||
            e['category'] is! String ||
            (!_validMinutes(e['minutes']) && e['time'] is! String)) {
          continue;
        }
        rows.add({
          ...Map<String, dynamic>.from(e),
          'notes': e['notes'] is String ? e['notes'] : '',
        });
      }
      if (rows.isNotEmpty) result[date] = rows;
    }
    return result;
  }

  static String _encodeEvents(
    Map<DateTime, List<Map<String, dynamic>>> events,
  ) => jsonEncode(
    events.map(
      (date, rows) => MapEntry(date.toIso8601String().split('T').first, rows),
    ),
  );
  static Future<void> saveEvents(
    Map<DateTime, List<Map<String, dynamic>>> events,
  ) => _edit('calendar_events', () => _encodeEvents(events));
  static Future<void> addEvent(DateTime date, Map<String, dynamic> event) =>
      _edit('calendar_events', () {
        final events = loadEvents();
        (events[dayKey(date)] ??= []).add({
          ...event,
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
        });
        return _encodeEvents(events);
      });
  static Future<void> deleteEvent(DateTime date, Map<String, dynamic> event) =>
      _edit('calendar_events', () {
        final events = loadEvents();
        final rows = events[dayKey(date)];
        if (rows != null) {
          final index = rows.indexWhere(
            (row) => jsonEncode(row) == jsonEncode(event),
          );
          if (index >= 0) rows.removeAt(index);
          if (rows.isEmpty) events.remove(dayKey(date));
        }
        return _encodeEvents(events);
      });

  static List<Map<String, dynamic>>? loadCrops() {
    final state = _json('crop_state');
    final rows = state is Map ? state['crops'] : _json('my_crops');
    if (rows is! List) return null;
    return [
      for (final e in rows)
        if (e is Map &&
            e['name'] is String &&
            e['name'].trim().isNotEmpty &&
            e['hectares'] is num &&
            e['hectares'].isFinite &&
            e['hectares'] > 0)
          {
            'name': e['name'],
            'hectares': (e['hectares'] as num).toDouble(),
            // Where this garden is; without it the Dashboard's place is used.
            if (e['place'] is String) 'place': e['place'],
          },
    ];
  }

  static List<Map<String, dynamic>> get farmCrops =>
      loadCrops() ??
      [
        {'name': 'Olive', 'hectares': 12.0},
      ];
  static String? loadSelectedCrop() {
    final state = _json('crop_state');
    return state is Map && state['active'] is String
        ? state['active']
        : _string('selected_crop');
  }

  static Future<void> saveCrops(List<Map<String, dynamic>> rows) => _edit(
    'crop_state',
    () => jsonEncode({'crops': rows, 'active': loadSelectedCrop()}),
  );
  static Future<void> saveSelectedCrop(String name) => _edit(
    'crop_state',
    () => jsonEncode({'crops': farmCrops, 'active': name}),
  );
  static Future<void> saveGardenPlace(String crop, String? place) =>
      _edit('crop_state', () {
        final rows = farmCrops;
        for (final row in rows.where((r) => r['name'] == crop)) {
          place == null ? row.remove('place') : row['place'] = place;
        }
        return jsonEncode({'crops': rows, 'active': loadSelectedCrop()});
      });
  static Future<void> upsertCrop(String name, double area) =>
      _edit('crop_state', () {
        if (!area.isFinite || area <= 0 || name.trim().isEmpty) {
          throw ArgumentError('Invalid crop');
        }
        final rows = farmCrops;
        final idx = rows.indexWhere(
          (r) => (r['name'] as String).toLowerCase() == name.toLowerCase(),
        );
        if (idx < 0) {
          rows.add({'name': name, 'hectares': area});
        } else {
          rows[idx]['hectares'] = area;
        }
        return jsonEncode({
          'crops': rows,
          'active': idx < 0 ? name : rows[idx]['name'],
        });
      });

  /// Removes a crop with its area and place. If it was active, the first
  /// remaining crop takes over.
  static Future<void> deleteCrop(String name) => _edit('crop_state', () {
    final rows = farmCrops..removeWhere((r) => r['name'] == name);
    final active = loadSelectedCrop();
    final next = rows.isEmpty ? '' : rows.first['name'];
    return jsonEncode({
      'crops': rows,
      'active': active == name ? next : active,
    });
  });
  static List<Map<String, dynamic>> get notes {
    final items = _json('farm_notes');
    return items is List
        ? [
            for (final item in items)
              if (item is Map<String, dynamic> &&
                  item['message'] is String &&
                  item['time'] is String)
                item,
          ]
        : [];
  }

  /// [day] is missing on notes saved by older versions.
  static Future<void> addNote(String message, String time, {DateTime? day}) =>
      _edit(
        'farm_notes',
        () => jsonEncode([
          ...notes,
          {
            'message': message,
            'time': time,
            if (day != null)
              'date': dayKey(day).toIso8601String().split('T').first,
          },
        ]),
      );
  static Future<void> deleteNote(Map<String, dynamic> note) =>
      _edit('farm_notes', () {
        final items = notes;
        final index = items.indexWhere(
          (item) => jsonEncode(item) == jsonEncode(note),
        );
        if (index >= 0) items.removeAt(index);
        return jsonEncode(items);
      });
}
