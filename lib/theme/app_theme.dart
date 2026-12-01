import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  static const Color _fallbackSeed = Color(0xFF6750A4);

  static ColorScheme fallback(Brightness brightness) {
    return ColorScheme.fromSeed(
      seedColor: _fallbackSeed,
      brightness: brightness,
    );
  }

  static ThemeData create(ColorScheme colorScheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      visualDensity: VisualDensity.standard,
      elevatedButtonTheme: const ElevatedButtonThemeData(
        variant: StyleVariant.material3Expressive,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(color: colorScheme.onInverseSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
