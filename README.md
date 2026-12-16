# FarmWeatherApp

FarmWeatherApp is a Flutter-based application designed to provide weather forecasts and agricultural recommendations to farmers. The app helps farmers make informed decisions about their crops by providing timely weather updates and actionable insights.

## Features

- Current weather and the provider's five-day forecast for the selected city.
  Expand the forecast in Weather to see dated three-hour periods in city time.
- Local farm planning for pruning, irrigation, harvest and frost checks. Plans
  appear in the farm calendar and the in-app reminder list. Equipment control,
  background alarms and SMS require separate services.
- Crop selection, editable area, private farm notes, a local profile and English
  or Turkish display preferences persist on the device.
- "My location": weather for the device position, rounded to about 1 km
  before it leaves the phone.
- "Is today suitable?": rule-based guidance for spraying, irrigation, field
  work and frost, using the forecast and the active crop's approximate frost
  threshold.
- Frost alerts (Android): an optional background check every few hours that
  sends a notification when frost is forecast for the selected place and crop.
- Offline: the last good observation and forecast (up to 7 days old) are shown
  with their save time when the weather service cannot be reached.

## Getting Started

### Prerequisites

- Flutter SDK 3.47 or newer, with Dart 3.13 or newer (tested with Flutter 3.50.1): [Install Flutter](https://flutter.dev/docs/get-started/install)
- Dart SDK: Included with Flutter
- Android Studio (Android SDK) for running on Android devices; the app also
  runs in a web browser (`flutter run -d chrome`)

### Installation

1. Clone the repository:
    ```sh
    git clone https://github.com/Tamerefe/Weather_Forecast_System_for_Agriculture.git
    cd Weather_Forecast_System_for_Agriculture
    ```

2. Install dependencies (the Flutter project lives in the `app/` folder):
    ```sh
    cd app
    flutter pub get
    ```

3. Create your API key file. Copy `.env.example` to `.env` and put your
   [OpenWeatherMap](https://openweathermap.org/api) key in it. `.env` is git-ignored.
    ```sh
    cp .env.example .env
    ```

4. Run the app, passing the key in at build time:
    ```sh
    flutter run --dart-define-from-file=.env
    ```
    Direct API keys are accepted only in debug mode. Without a configured
    provider the current-weather and forecast screens show their unavailable states.

### Weather service for release builds

The Python standard-library WSGI application in `server/weather_proxy.py`
serves GET requests at `/weather` and `/forecast`. Set `OPENWEATHER_API_KEY`
in the server environment. For local testing run `python server/weather_proxy.py`
from the repository root. It listens on loopback port 8080. For distribution,
mount the WSGI application behind HTTPS, under the same origin for web clients.
Set the public URL of that mount when building the Flutter client:

```sh
flutter build web --dart-define=WEATHER_PROXY_URL=https://your-host.example/api
```

The proxy accepts the supported cities (`?q=Izmir`) or coordinates with at
most two decimals (`?lat=38.42&lon=27.13`), caches successful provider responses for
ten minutes per city and endpoint, and keeps the provider credential on the server.
Set `OPENWEATHER_REQUESTS_PER_MINUTE` to the upstream budget for each WSGI
worker (default 60). Cached responses do not consume this budget. When running
multiple workers or replicas, divide the provider quota among them. To rotate
the key, update the server environment and restart the workers.

### Android signing

Create the ignored `app/android/key.properties` on the build machine with
`storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Resolve relative
keystore paths from `app/android`. Without this file the release variant is
unsigned. Supply the same HTTPS proxy URL to `flutter build appbundle`.

## Running the Tests

```sh
cd app
flutter test
```

Run the proxy checks from the repository root with `python -m unittest discover -s server -v`.

## Project Structure

All Flutter code lives in the `app/` folder:

- `lib/`: Dart source code.
  - `main.dart`: Entry point and bottom navigation.
  - `pages/`: Dashboard, Crop, Weather, Profile and private farm notes screens.
  - `services/`: Weather API client (`weather_service.dart`), on-device storage
    (`app_storage.dart`) and the notifications screen.
  - `widgets/`: Shared widgets such as the page header.
- `test/`: Unit and widget tests.
- `assets/`: Images used in the app.
- `android/`: Android-specific configuration.
- `web/`: Web-specific configuration.
- `pubspec.yaml`: Dependencies and metadata.

## Configuration

### Android

The Android configuration is managed in `app/android/app/build.gradle.kts`.
Key settings include:

- `applicationId`: Application ID for the app.
- `versionCode` and `versionName`: Taken from `version` in `pubspec.yaml`.

## Contributing

Contributions are welcome! Please fork the repository and submit a pull request for any improvements or bug fixes.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE.md) file for details.

## Acknowledgements

- [Flutter](https://flutter.dev/)
- [Dart](https://dart.dev/)

For more information, visit the [official documentation](https://docs.flutter.dev/).
