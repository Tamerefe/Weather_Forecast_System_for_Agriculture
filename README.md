<div align="center">

<img src="app/assets/logo.png" alt="FarmWeatherApp logo" width="120">

# FarmWeatherApp

**Weather Forecast System for Agriculture**

It does not only show the weather. It tells growers what to do in the field:
whether today suits spraying, irrigation or field work, and whether tonight is
a frost risk for *their* crop.

[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Web-3E9B4F)](#getting-started)
[![License: MIT](https://img.shields.io/badge/license-MIT-F2B53A)](LICENSE.md)

[Project website](https://tamerefe.github.io/Weather_Forecast_System_for_Agriculture/) ·
[Software Requirements Specification](docs/SRS.pdf) ·
[Intermediate Report](docs/IntermediateReport.pdf)

</div>

---

## Contents

- [Overview](#overview)
- [Why FarmWeatherApp?](#why-farmweatherapp)
- [Screenshots](#screenshots)
- [Features](#features)
- [Architecture](#architecture)
- [Getting started](#getting-started)
- [Configuration](#configuration)
- [Testing](#testing)
- [Project structure](#project-structure)
- [Privacy](#privacy)
- [Limitations](#limitations)
- [Contributing](#contributing)
- [License](#license)

## Overview

Field work depends on the weather. Spraying in wind wastes product, irrigating
before rain wastes water, and a single frost night can damage a season's crop.
FarmWeatherApp turns the [OpenWeather](https://openweather.co.uk) forecast into
direct answers for the farmer's selected place and crop. It also keeps a farm
calendar that reminds the farmer of planned work.

The application is built with Flutter and runs on Android and in the browser.
In release builds a small Python proxy keeps the weather provider's API key on
the server.

## Why FarmWeatherApp?

**A weather app shows the data. FarmWeatherApp tells the farmer what to do.**

Take one night and one forecast: wind 22 km/h, a 45% chance of rain and a low
of −0.5 °C.

| A general weather app | FarmWeatherApp |
| --- | --- |
| Wind: 22 km/h | ✕ **Spraying:** too windy (22 km/h), spray drift |
| Chance of rain: 45% | ⚠ **Field work:** some rain possible (45%) |
| Low: −0.5 °C | ⚠ **Frost, olive** (threshold −3 °C): close to the frost threshold |
| | ✕ **Frost, lemon** (threshold 0 °C): frost risk. With frost alerts on, the phone is notified even if the app is closed. |

- **Decisions, not data:** spraying, irrigation, field work and frost are
  each rated *suitable*, *caution* or *not suitable*, and the reason is given.
- **Specific to the crop:** each crop has its own frost threshold. The same
  night can be safe for olives and dangerous for lemons.
- **It tells you first:** frost risk and planned farm work reach the phone as
  notifications, without opening the app.

## Screenshots

| Dashboard | Daily guidance | Forecast chart |
| :---: | :---: | :---: |
| <img src="docs/screenshots/dashboard-light.png" width="240" alt="Dashboard with current weather"> | <img src="docs/screenshots/advice-light.png" width="240" alt="Is today suitable? guidance card"> | <img src="docs/screenshots/forecast-light.png" width="240" alt="Five-day temperature and precipitation chart"> |
| **Farm calendar** | **Crops** | **Profile and settings** |
| <img src="docs/screenshots/calendar-light.png" width="240" alt="Harvest and farm calendar"> | <img src="docs/screenshots/crop-light.png" width="240" alt="Crop page with garden location and water budget"> | <img src="docs/screenshots/profile-light.png" width="240" alt="Profile with language, theme and alert settings"> |
| **Cyprus crop map** | **Region crops and frost risk** | **Planting and harvest months** |
| <img src="docs/screenshots/map-light.png" width="240" alt="Cyprus crop map with farming regions"> | <img src="docs/screenshots/region-light.png" width="240" alt="Crops of a region with water need, harvest months and frost risk"> | <img src="docs/screenshots/season-light.png" width="240" alt="Crops planted and harvested in December"> |

<details>
<summary><b>Dark theme</b></summary>

| Dashboard | Forecast chart | Profile and settings |
| :---: | :---: | :---: |
| <img src="docs/screenshots/dashboard-dark.png" width="240" alt="Dashboard in the dark theme"> | <img src="docs/screenshots/forecast-dark.png" width="240" alt="Forecast chart in the dark theme"> | <img src="docs/screenshots/profile-dark.png" width="240" alt="Profile in the dark theme"> |

</details>

## Features

### Weather

- **Current conditions:** temperature, humidity, wind and a description in the
  app language, for 13 cities in Türkiye, 9 in Cyprus or the device location.
- **Cyprus crop map:** seven farming regions with commonly grown crops, their
  water need, the region's current weather and a 48-hour frost check per crop.
- **Planting and harvest months:** approximate months per crop, and a view of
  what is planted and harvested in Cyprus in any month.
- **Five-day forecast:** three-hour periods in city time, a scrollable
  temperature and precipitation chart, and a below-freezing warning.
- **Device location:** coordinates are rounded to about 1 km before they leave
  the phone.
- **Offline mode:** the last good observation and forecast, up to seven days
  old, are shown with the time they were saved.

### Farm guidance

- **"Is today suitable?":** rule-based guidance for spraying, irrigation, field
  work and frost. It uses the forecast, the current wind and the active crop.
- **Crop catalogue:** 91 crops grown in Cyprus in 10 categories, with search in
  Turkish and English. Any other crop can be typed by name.
- **Crop frost thresholds:** an approximate threshold for every crop in the
  catalogue, with a general default for others.
- **Frost alerts (Android):** an optional background check every three hours
  sends one notification per garden and day when frost is forecast for its
  crop.
- **Garden locations:** each crop can be given its own place. Choosing the crop
  moves the forecast there, and alerts use the garden, not the phone.
- **Weekly water budget:** approximate irrigation in m³ from the crop, the area
  and the forecast, and how much of it the expected rain saves.
- **Irrigation rain alerts (Android):** a notification suggests postponing
  irrigation planned in the next 24 hours when rain is likely (60% or more)
  before it or within 12 hours after it starts.

### Planning

- **Farm calendar:** plan pruning, irrigation, frost checks and harvests per
  crop. Add, review and delete events by day, week or month, and link an event
  to a crop so rain alerts use its garden.
- **Calendar reminders (Android):** a phone notification one hour before each
  event. Reminders survive a device restart.
- **Farm notes:** private notes stored on the device.

### Personalisation

- English and Turkish interface.
- Light and dark themes, either chosen in the profile or following the phone
  setting.
- Areas in hectares, Cyprus donums (1,338 m²) or metric donums (1,000 m²).
- Crops, planted area, profile name and all settings persist on the device.

## Architecture

```mermaid
flowchart LR
    subgraph Device["Android / Web client (Flutter)"]
        UI["Pages and widgets"] --> WS["WeatherService"]
        UI --> ST["AppStorage<br/>(shared_preferences)"]
        WS --> ST
        BG["Frost check<br/>(WorkManager)"] --> WS
        RM["Calendar reminders"] --> ST
    end
    WS -- "debug: API key from .env" --> OW[("OpenWeather API")]
    WS -- "release: HTTPS" --> PX["weather_proxy.py<br/>(WSGI)"]
    PX -- "server-side key" --> OW
```

- **Client:** Flutter (Material 3), `http`, `shared_preferences`,
  `table_calendar`, `geolocator`, `flutter_local_notifications`, `workmanager`.
- **Proxy:** Python standard library only. It validates places and languages,
  caches responses for ten minutes and limits upstream requests per minute.
- **Guidance rules:** pure Dart functions in `services/farm_advice.dart`, with
  unit tests.

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.47 or newer
  with Dart 3.13 or newer. The app is tested with Flutter 3.50.1.
- Android Studio with the Android SDK, for Android builds.
- An [OpenWeather API key](https://openweathermap.org/api). The free plan
  covers the Current Weather and 5 Day / 3 Hour Forecast endpoints used here.
- Python 3, only to run the proxy. It uses the standard library only.

### Installation

```sh
git clone https://github.com/Tamerefe/Weather_Forecast_System_for_Agriculture.git
cd Weather_Forecast_System_for_Agriculture/app
flutter pub get
cp .env.example .env      # then put your API key in .env
flutter run --dart-define-from-file=.env
```

`.env` is ignored by Git. The key it contains is accepted only in debug builds.
Without a key or a proxy, the weather screens show an "unavailable" state.

To run in a browser instead, use `flutter run -d chrome --dart-define-from-file=.env`.

## Configuration

### Weather proxy for release builds

Release builds never contain the API key. Instead, they call
`server/weather_proxy.py`, which serves `GET /weather` and `GET /forecast`.

| Environment variable | Purpose | Default |
| --- | --- | --- |
| `OPENWEATHER_API_KEY` | Provider key, kept on the server | required |
| `OPENWEATHER_REQUESTS_PER_MINUTE` | Upstream request budget per worker | `60` |
| `HOST` | Listening address of the built-in server | `127.0.0.1` |
| `PORT` | Listening port of the built-in server | `8080` |

For a local test, run `python server/weather_proxy.py` from the repository root.
It listens on `127.0.0.1:8080`. For a demo on a host that provides HTTPS and
runs a start command, use the same command with `HOST=0.0.0.0`; such hosts
usually set `PORT` themselves. The built-in server handles one request at a
time, so it is not meant for many users. In production, serve the WSGI application over
HTTPS. For web clients, serve it on the same origin as the app. Then pass its
URL when you build the client:

```sh
flutter build web --release --dart-define=WEATHER_PROXY_URL=https://your-host.example/api
flutter build appbundle --release --dart-define=WEATHER_PROXY_URL=https://your-host.example/api
```

The proxy accepts:
- a supported city (`?q=Izmir`);
- or coordinates with at most two decimals (`?lat=38.42&lon=27.13`);
- and optionally `lang=tr` or `lang=en`.

It rejects every other request. When you run several workers or replicas,
divide the provider quota among them. To rotate the key, update the
environment and restart the workers.

### Android signing

Create an upload key once. The command asks for the passwords; keep the file
and the passwords safe, because updates must be signed with the same key:

```sh
cd app/android
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

Create `app/android/key.properties` (ignored by Git) on the build machine with
`storeFile`, `storePassword`, `keyAlias` and `keyPassword`. A relative
`storeFile` path is resolved from `app/android`. Without this file, release
builds are left unsigned.

### Application metadata

The application ID and signing configuration are in
`app/android/app/build.gradle.kts`. The version name and code come from the
`version` field in `app/pubspec.yaml`.

## Testing

```sh
cd app
flutter analyze --fatal-infos
flutter test
```

```sh
python -m unittest discover -s server -v
```

The Flutter tests cover:
- the weather client and offline copies;
- the guidance rules, frost alerts and irrigation rain alerts;
- garden locations and the water budget;
- reminder scheduling;
- storage;
- the main user flows, as widget tests.

The proxy tests cover input validation, caching and error handling.

## Project structure

```
.
├── app/                         Flutter application
│   ├── lib/
│   │   ├── main.dart            Entry point, themes and navigation
│   │   ├── theme.dart           Light and dark palettes
│   │   ├── i18n.dart            English and Turkish strings
│   │   ├── pages/               Dashboard, Crop, Weather, Profile, Farm notes
│   │   ├── services/            Weather client, storage, guidance rules,
│   │   │                        frost alerts, calendar reminders, location
│   │   └── widgets/             Weather card, forecast card and chart, header
│   ├── test/                    Unit and widget tests
│   ├── assets/                  Logo and images
│   ├── android/  web/           Platform projects
│   └── pubspec.yaml
├── server/                      Weather proxy (WSGI) and its tests
├── docs/                        Project website, screenshots, SRS and report
├── LICENSE.md
└── README.md
```

## Privacy

- The profile, crops, calendar, notes and settings are stored only on the
  device. There is no account and no analytics.
- With "My location", only coordinates rounded to two decimals (about 1 km) are
  sent to the weather service.
- In release builds, requests go through the proxy. The proxy keeps responses
  only in a ten-minute memory cache and writes nothing to disk. Access logs
  depend on the web server that hosts it.

## Limitations

- Guidance and frost thresholds are general, approximate rules. They do not
  replace local observation or professional agronomic advice.
- The water budget is an upper estimate after
  [FAO Irrigation and Drainage Paper 56](https://www.fao.org/4/x0490e/x0490e00.htm):
  Hargreaves evapotranspiration, mid-season crop coefficients, 80% useful rain
  and 90% drip efficiency (the last two are assumptions). The five-day forecast
  is extended to seven days, but only rain in the forecast is counted. Soil
  moisture and past rain are not included. Crops missing from the FAO table,
  such as carob, get no figure.
- Background frost and rain alerts and calendar reminders are available on
  Android only. Android may delay them a few minutes to save battery.
- The supported city list covers 13 cities in Türkiye and 9 in Cyprus. Any
  other place can be used through the device location.
- The Cyprus crop map is schematic, and its crop lists are general information
  that has not been reviewed by an agronomist.
- Planting and harvest months are approximate and compiled from published
  sources of varying quality. They are given only where a source for Cyprus was
  found; other crops in the catalogue show none:
  - wheat, barley and carob: W. Bevan,
    [*Notes on Agriculture in Cyprus*](https://www.gutenberg.org/ebooks/32392)
    (1919), and a dryland
    [sowing date study](https://www.sciencedirect.com/science/article/abs/pii/0378429084900212);
  - potato: [PotatoPro](https://www.potatopro.com/potato-markets/cyprus) and
    [Heartland of Legends](http://heartlandoflegends.com/crops/), which also
    covers tomato, apple and olive;
  - grape: [climate impact study](https://www.mdpi.com/2073-4433/11/6/608);
  - citrus, banana, avocado and cherry: consumer guides by
    [Cyprus FAQ](https://cyprus-faq.com/en/south/miscellaneous/frukty-na-kipre-chto-i-kogda-pokupat-1/),
    [Cyprus Inform](https://www.kiprinform.com/en/articles/seasonal-fruit-in-cyprus/)
    and [Objectif Chypre](https://objectifchypre.com/en/useful-seasonal-fruit-cyprus-month-by-month-calendar);
  - other fruit and vegetables: seasonal calendars by
    [Local Finds](https://localfinds.cy/in-season),
    [Cyprus Sunset](https://cyprussunset.com/blog/seasonal-fruits-and-vegetables-in-cyprus-what-to-buy-each-month/)
    and [Cyprus Sotheby's](https://www.cyprus-sothebysrealty.com/blog/Seasonal-fruits-and-vegetables-in-Cyprus--what-and-when-grows-on-the-sunny-island),
    and almond, hazelnut, fig and watermelon from Heartland of Legends;
  - autumn sowing of vegetables:
    [Green Planet](https://greenplanetgardening.eu/blog/how-to-plant-a-vegetable-garden-in-cyprus).
- The crop catalogue is broad but not complete. It draws on the
  [2003 agricultural census](https://openknowledge.fao.org/server/api/core/bitstreams/012ded65-0dfe-44fe-9f6d-106d14eb5ba0/content),
  the calendars above and general knowledge.
- Frost thresholds are rounded rules of thumb. For many crops they are guided by
  the critical temperatures in FAO's
  [*Frost Protection*](https://www.fao.org/4/y7223e/y7223e0a.htm); for others,
  such as herbs and tropical fruit, they are estimates.

## Contributing

Contributions are welcome. Please open an issue to discuss larger changes
first. Before you submit a pull request, make sure that
`flutter analyze --fatal-infos`, `flutter test` and the proxy tests pass.

## License

Released under the [MIT License](LICENSE.md). Copyright (c) 2024-2026
B. Tamer Akipek.

### Third-party notices

- Weather data is provided by [OpenWeather](https://openweather.co.uk). Use of
  the data is subject to OpenWeather's terms and attribution requirements.
- [Flutter](https://flutter.dev) and its packages are distributed under their
  own open-source licenses. Material icons are licensed under Apache 2.0.
