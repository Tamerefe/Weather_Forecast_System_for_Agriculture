import 'package:geolocator/geolocator.dart';

import 'weather_service.dart';

class LocationFailure implements Exception {
  const LocationFailure(this.message);

  /// Translation key describing the problem.
  final String message;
}

/// Replaceable in tests.
Future<String> Function() deviceLocator = locateDevice;

/// Asks for location permission and returns the device position as a
/// `geo:` place rounded to about 1 km. Throws [LocationFailure].
Future<String> locateDevice() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationFailure('Location services are turned off');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever ||
      permission == LocationPermission.unableToDetermine) {
    throw const LocationFailure('Location permission was denied');
  }
  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return geoPlace(position.latitude, position.longitude);
  } catch (_) {
    throw const LocationFailure('Could not get your location');
  }
}
