import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';

final _logger = Logger();

/// Small wrapper around SharedPreferences that persists the user's data
/// (calendar events, crops, settings, selected city) between app launches.
///
/// [init] must be awaited once before the app starts (see main.dart).
class AppStorage {
  AppStorage._();

  static SharedPreferences? _prefs;

  static const _kSelectedCity = 'selected_city';
  static const _kEvents = 'calendar_events';
  static const _kCrops = 'my_crops';
  static const _kSelectedCrop = 'selected_crop';
  static const _kNotifications = 'notifications_enabled';

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ---- Selected city ----

  static String? loadSelectedCity() => _prefs?.getString(_kSelectedCity);

  static Future<void> saveSelectedCity(String city) async =>
      _prefs?.setString(_kSelectedCity, city);

  // ---- Calendar events ----

  /// Events keyed by UTC date (year, month, day).
  static Map<DateTime, List<Map<String, dynamic>>> loadEvents() {
    final raw = _prefs?.getString(_kEvents);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((date, events) => MapEntry(
            DateTime.parse('${date}T00:00:00Z'),
            (events as List)
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList(),
          ));
    } catch (e) {
      _logger.e('Could not read saved events: $e');
      return {};
    }
  }

  static Future<void> saveEvents(
      Map<DateTime, List<Map<String, dynamic>>> events) async {
    final encoded = events.map((date, list) => MapEntry(_dateKey(date), list));
    await _prefs?.setString(_kEvents, jsonEncode(encoded));
  }

  static String _dateKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // ---- Crops ----

  static List<Map<String, dynamic>>? loadCrops() {
    final raw = _prefs?.getString(_kCrops);
    if (raw == null) return null;
    try {
      return (jsonDecode(raw) as List)
          .map((e) => <String, dynamic>{
                'name': e['name'] as String,
                'hectares': (e['hectares'] as num).toDouble(),
              })
          .toList();
    } catch (e) {
      _logger.e('Could not read saved crops: $e');
      return null;
    }
  }

  static Future<void> saveCrops(List<Map<String, dynamic>> crops) async =>
      _prefs?.setString(_kCrops, jsonEncode(crops));

  static String? loadSelectedCrop() => _prefs?.getString(_kSelectedCrop);

  static Future<void> saveSelectedCrop(String crop) async =>
      _prefs?.setString(_kSelectedCrop, crop);

  // ---- Settings ----

  static bool loadNotificationsEnabled() =>
      _prefs?.getBool(_kNotifications) ?? true;

  static Future<void> saveNotificationsEnabled(bool value) async =>
      _prefs?.setBool(_kNotifications, value);
}
