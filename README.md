# FarmWeatherApp

FarmWeatherApp is a Flutter-based application designed to provide weather forecasts and agricultural recommendations to farmers. The app helps farmers make informed decisions about their crops by providing timely weather updates and actionable insights.

## Features

- **Current Weather**: Live temperature, humidity and wind speed from
  [OpenWeatherMap](https://openweathermap.org/) for the selected city; the
  Dashboard and Weather pages share the same location.
- **Farm Calendar**: Plan harvest, pruning, irrigation and other activities;
  events are saved on the device.
- **Crop Management**: Track your crops and their area, switch between them and
  browse crop tools and alternative crops.
- **Farmer Community**: A simple chat screen for sharing tips with other farmers.

> **Note:** The weekly forecast, weather alerts, crop recommendations and
> statistics are currently demo data and are not yet connected to the weather
> API.

## Getting Started

### Prerequisites

- Flutter SDK: [Install Flutter](https://flutter.dev/docs/get-started/install)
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
    Without the key the app still starts, but live weather values show `--`
    together with an "API key is not configured" message.
    Note: any key shipped inside a client app can be extracted from the binary;
    for production, call the weather API through your own backend instead.

## Running the Tests

```sh
cd app
flutter test
```

## Project Structure

All Flutter code lives in the `app/` folder:

- `lib/`: Dart source code.
  - `main.dart`: Entry point and bottom navigation.
  - `pages/`: Dashboard, Crop, Weather, Profile and Farmer Community screens.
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