import 'package:shared_preferences/shared_preferences.dart';

// Remembers the last e-mail used to log in, with Shared Preferences
class LastEmailService {
  static const _key = 'last_email';

  Future<String> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) ?? '';
  }

  Future<void> save(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, email);
  }
}
