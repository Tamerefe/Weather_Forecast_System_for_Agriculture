import 'package:material_ui/material_ui.dart';

import 'services/app_storage.dart';
import 'app_config.dart';
import 'i18n.dart';

import 'services/frost_alerts.dart';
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
  runApp(const FarmWeatherApp());
}

Future<void> restoreFarmSession() async {
  await AppStorage.init();

  // Restore the last selected city.
  final savedCity = AppStorage.loadSelectedCity();
  selectedCity.value =
      savedCity != null &&
          (supportedCities.contains(savedCity) ||
              parseGeoPlace(savedCity) != null)
      ? savedCity
      : supportedCities.first;
}

class FarmWeatherApp extends StatelessWidget {
  const FarmWeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppStorage.changed,
      builder: (context, _, child) => MaterialApp(
        locale: Locale(AppStorage.language),
        supportedLocales: const [Locale("en"), Locale("tr")],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        title: 'Farm Weather App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          // primarySwatch is ignored with Material 3; seed the color scheme
          // instead so buttons, switches, etc. actually use the app's green.
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.green,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF3C2A21),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF3C2A21),
            elevation: 0,
          ),
        ),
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
    const DashboardPage(),
    const CropPage(),
    const WeatherPage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps every tab's State alive, so data such as calendar
      // events is not lost when the user switches tabs.
      body: WeatherScope(
        controller: weather,
        child: IndexedStack(
          index: _currentIndex,
          children: [
            for (var i = 0; i < _pages.length; i++)
              _visited.contains(i) ? _pages[i] : const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _visited.add(index);
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF3C2A21),
        selectedItemColor: Colors.green,
        unselectedItemColor: Color.fromRGBO(255, 149, 0, 0.6),
        elevation: 0,
        selectedFontSize: 12,
        unselectedFontSize: 10,
        iconSize: 24,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: context.tr('Dashboard'),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grass),
            label: context.tr('Crop'),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.cloud),
            label: context.tr('Weather'),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: context.tr('Profile'),
          ),
        ],
      ),
    );
  }
}
