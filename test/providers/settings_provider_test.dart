import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunite/providers/settings_provider.dart';
import 'package:sunite/services/settings_service.dart';

void main() {
  test('dark mode is saved and restored after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsProvider(SettingsService());
    await settings.load();
    expect(settings.isDarkMode, isFalse);

    var notified = 0;
    settings.addListener(() => notified++);
    await settings.setDarkMode(true);
    expect(settings.themeMode, ThemeMode.dark);
    expect(notified, 1);

    // A new provider, as when the app starts again
    final afterRestart = SettingsProvider(SettingsService());
    await afterRestart.load();
    expect(afterRestart.isDarkMode, isTrue);
  });
}
