import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Cambiar el nombre del enum para evitar conflicto
enum AppThemeMode { light, dark, system }

class ThemeProvider with ChangeNotifier {
  AppThemeMode _themeMode = AppThemeMode.system;
  bool _isLoading = true;

  AppThemeMode get themeMode => _themeMode;
  bool get isLoading => _isLoading;

  // Determinar el brightness actual
  Brightness getCurrentBrightness(BuildContext context) {
    switch (_themeMode) {
      case AppThemeMode.light:
        return Brightness.light;
      case AppThemeMode.dark:
        return Brightness.dark;
      case AppThemeMode.system:
        return MediaQuery.of(context).platformBrightness;
    }
  }

  // Inicializar el tema desde SharedPreferences
  Future<void> initializeTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString('theme_mode') ?? 'system';

      switch (savedTheme) {
        case 'light':
          _themeMode = AppThemeMode.light;
          break;
        case 'dark':
          _themeMode = AppThemeMode.dark;
          break;
        default:
          _themeMode = AppThemeMode.system;
      }
    } catch (e) {
      _themeMode = AppThemeMode.system;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Cambiar tema
  Future<void> setThemeMode(AppThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      String modeString;
      switch (mode) {
        case AppThemeMode.light:
          modeString = 'light';
          break;
        case AppThemeMode.dark:
          modeString = 'dark';
          break;
        case AppThemeMode.system:
          modeString = 'system';
          break;
      }
      await prefs.setString('theme_mode', modeString);
    } catch (e) {
      print('Error al guardar tema: $e');
    }
  }

  // Métodos de conveniencia
  bool get isLightMode => _themeMode == AppThemeMode.light;
  bool get isDarkMode => _themeMode == AppThemeMode.dark;
  bool get isSystemMode => _themeMode == AppThemeMode.system;

  String get themeModeString {
    switch (_themeMode) {
      case AppThemeMode.light:
        return 'Claro';
      case AppThemeMode.dark:
        return 'Oscuro';
      case AppThemeMode.system:
        return 'Sistema';
    }
  }

  // Método para convertir a ThemeMode de Flutter
  ThemeMode get flutterThemeMode {
    switch (_themeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }
}