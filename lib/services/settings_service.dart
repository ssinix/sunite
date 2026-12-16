import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Saves app settings on the phone with Shared Preferences, so they are
// still there after the app is closed and opened again.
class SettingsService {
  static const _themeModeKey = 'themeMode';

  // The saved theme; light if nothing was saved yet
  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeModeKey);
    return saved == ThemeMode.dark.name ? ThemeMode.dark : ThemeMode.light;
  }

  // Saves the theme as 'light' or 'dark'
  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }
}
