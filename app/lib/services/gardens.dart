import '../app_config.dart';
import 'app_storage.dart';
import 'weather_service.dart';

/// Each crop on the farm is one garden and can have its own place, so its
/// forecast and alerts do not depend on where the phone is.

bool isValidPlace(String? place) =>
    place != null &&
    (supportedCities.contains(place) || parseGeoPlace(place) != null);

/// The place chosen on the Dashboard, or the first city.
String get savedPlace {
  final saved = AppStorage.loadSelectedCity();
  return isValidPlace(saved) ? saved! : supportedCities.first;
}

/// The garden's own place, or null when it follows the Dashboard.
String? gardenPlace(String? crop) {
  for (final row in AppStorage.farmCrops) {
    if (row['name'] == crop) {
      final place = row['place'] as String?;
      return isValidPlace(place) ? place : null;
    }
  }
  return null;
}

/// Shows [place] on the Dashboard and the Weather page.
Future<void> selectPlace(String place) async {
  await AppStorage.saveSelectedCity(place);
  selectedCity.value = place;
}

/// Makes [crop] active and moves the forecast to its garden, if it has one.
Future<void> selectCrop(String crop) async {
  await AppStorage.saveSelectedCrop(crop);
  final place = gardenPlace(crop);
  if (place != null) await selectPlace(place);
}

/// Deletes [crop] and moves the forecast to the garden that is active next.
Future<void> deleteCrop(String crop) async {
  final wasActive = AppStorage.activeCropName == crop;
  await AppStorage.deleteCrop(crop);
  final place = gardenPlace(AppStorage.activeCropName);
  if (wasActive && place != null) await selectPlace(place);
}

/// Saves the garden's place; null makes it follow the Dashboard again.
Future<void> setGardenPlace(String crop, String? place) async {
  await AppStorage.saveGardenPlace(crop, place);
  if (place != null && crop == AppStorage.activeCropName) {
    await selectPlace(place);
  }
}
