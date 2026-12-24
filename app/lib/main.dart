import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'services/app_storage.dart';
import 'i18n.dart';
import 'theme.dart';

import 'services/event_reminders.dart';
import 'services/frost_alerts.dart';
import 'services/gardens.dart';
import 'services/weather_service.dart';
// Import the page files
import 'pages/dashboard_page.dart';
import 'pages/crop_page.dart';
import 'pages/weather_page.dart';
import 'pages/profile_page.dart';
import 'widgets/current_weather.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await restoreFarmSession();
  try {
    await initFrostAlerts();
  } catch (error) {
    debugPrint('Frost alerts unavailable (${error.runtimeType})');
  }
  startEventReminders();
  runApp(FarmWeatherApp());
}

Future<void> restoreFarmSession() async {
  await AppStorage.init();

  // Restore the last selected city.
  selectedCity.value = savedPlace;
}

class FarmWeatherApp extends StatelessWidget {
  const FarmWeatherApp({super.key});

  // Built once: a new ThemeData is never equal to the old one, so building
  // them again after every save restyled the whole app frame by frame.
  static final _light = farmTheme(Brightness.light);
  static final _dark = farmTheme(Brightness.dark);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppStorage.changed,
      builder: (context, _, child) => MaterialApp(
        locale: Locale(AppStorage.language),
        supportedLocales: [Locale("en"), Locale("tr")],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        title: 'Farm Weather App',
        debugShowCheckedModeBanner: false,
        theme: _light,
        darkTheme: _dark,
        themeMode: switch (AppStorage.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final weather = WeatherController();
  @override
  void dispose() {
    weather.dispose();
    super.dispose();
  }

  int _currentIndex = 0;

  final _visited = <int>{0};
  final List<Widget> _pages = [
    DashboardPage(),
    CropPage(),
    WeatherPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar icons follow the theme: light icons on brown, dark on white.
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        // IndexedStack keeps every tab's State alive, so data such as calendar
        // events is not lost when the user switches tabs.
        body: WeatherScope(
          controller: weather,
          child: IndexedStack(
            index: _currentIndex,
            children: [
              for (var i = 0; i < _pages.length; i++)
                _visited.contains(i) ? _pages[i] : SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.farm.line)),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() {
                _visited.add(index);
                _currentIndex = index;
              });
            },
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.space_dashboard_outlined),
                selectedIcon: Icon(Icons.space_dashboard),
                label: context.tr('Dashboard'),
              ),
              NavigationDestination(
                icon: Icon(Icons.eco_outlined),
                selectedIcon: Icon(Icons.eco),
                label: context.tr('Crop'),
              ),
              NavigationDestination(
                icon: Icon(Icons.wb_cloudy_outlined),
                selectedIcon: Icon(Icons.wb_cloudy),
                label: context.tr('Weather'),
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: context.tr('Profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
