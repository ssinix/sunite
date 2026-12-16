import 'package:flutter/material.dart';
import 'package:sunite/services/settings_service.dart';

// Holds the light/dark theme setting. MaterialApp listens to it, so
// changing it repaints the whole app; SettingsService saves it.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service);

  final SettingsService _service;
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  // Reads the saved theme; called once in main() before the app starts.
  // If it can't be read, the app simply starts in light mode.
  Future<void> load() async {
    try {
      _themeMode = await _service.loadThemeMode();
    } catch (_) {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  // Switches the theme right away, then saves it for the next start.
  // Throws if saving fails, so the screen can show a SnackBar.
  Future<void> setDarkMode(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    await _service.saveThemeMode(_themeMode);
  }
}
