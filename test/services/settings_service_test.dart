import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunite/services/settings_service.dart';

void main() {
  test('uses the light theme when nothing is saved', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await SettingsService().loadThemeMode(), ThemeMode.light);
  });

  test('saves the theme and loads it again', () async {
    SharedPreferences.setMockInitialValues({});
    final service = SettingsService();

    await service.saveThemeMode(ThemeMode.dark);
    expect(await service.loadThemeMode(), ThemeMode.dark);

    // A new service reads the same saved value, as after a restart
    expect(await SettingsService().loadThemeMode(), ThemeMode.dark);
  });
}
