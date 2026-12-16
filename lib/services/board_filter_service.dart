import 'package:shared_preferences/shared_preferences.dart';

// Which posts a Board shows: all of them, only groups, or only people
enum BoardFilter { all, groups, people }

// Remembers the last Board filter on the device with Shared Preferences,
// so the Board opens with the same filter after a restart.
class BoardFilterService {
  static const _key = 'board_filter';

  Future<BoardFilter> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    return BoardFilter.values.firstWhere(
      (filter) => filter.name == saved,
      orElse: () => BoardFilter.all,
    );
  }

  Future<void> save(BoardFilter filter) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, filter.name);
  }
}
