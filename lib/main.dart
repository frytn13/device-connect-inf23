import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(const DeviceConnectApp());
}

class DeviceConnectApp extends StatefulWidget {
  const DeviceConnectApp({super.key});

  @override
  State<DeviceConnectApp> createState() => _DeviceConnectAppState();
}

class _DeviceConnectAppState extends State<DeviceConnectApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _changeThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;

    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightScheme = lightDynamic ?? AppTheme.fallback(Brightness.light);

        final darkScheme = darkDynamic ?? AppTheme.fallback(Brightness.dark);

        return MaterialApp(
          title: 'Device Connect',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.create(lightScheme),
          darkTheme: AppTheme.create(darkScheme),
          themeMode: _themeMode,
          themeAnimationDuration: const Duration(milliseconds: 300),
          themeAnimationCurve: Curves.easeInOut,
          home: HomeScreen(
            themeMode: _themeMode,
            onThemeChanged: _changeThemeMode,
          ),
        );
      },
    );
  }
}
