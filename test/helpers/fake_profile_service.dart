import 'dart:async';

import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/services/user_service.dart';

// In-memory users collection for the profile tests, so they don't need
// Firebase. watchUser streams update whenever a profile changes.
class FakeProfileService implements UserService {
  FakeProfileService({Map<String, UserProfile>? profiles})
    : _profiles = {...?profiles};

  final Map<String, UserProfile> _profiles;
  final _changes = StreamController<void>.broadcast();

  // Set to make the next calls fail, e.g. to test error states
  Object? errorToThrow;

  int updateCount = 0;
  int createCount = 0;

  UserProfile? profileOf(String uid) => _profiles[uid];

  @override
  Future<void> createProfileIfMissing(AppUser user) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (_profiles.containsKey(user.uid)) return;
    createCount++;
    _profiles[user.uid] = UserProfile(
      uid: user.uid,
      fullName: user.name,
      email: user.email,
      year: '',
      majors: const [],
      minors: const [],
      skills: const [],
    );
    _changes.add(null);
  }

  @override
  Stream<UserProfile?> watchUser(String uid) async* {
    if (errorToThrow != null) throw errorToThrow!;
    yield _profiles[uid];
    await for (final _ in _changes.stream) {
      yield _profiles[uid];
    }
  }

  @override
  Future<UserProfile?> getUser(String uid) async {
    if (errorToThrow != null) throw errorToThrow!;
    return _profiles[uid];
  }

  @override
  Future<void> updateProfile(UserProfile profile) async {
    if (errorToThrow != null) throw errorToThrow!;
    updateCount++;
    _profiles[profile.uid] = profile;
    _changes.add(null);
  }
}
