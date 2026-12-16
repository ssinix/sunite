import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/services/photo_service.dart';
import 'package:sunite/services/user_service.dart';
import 'package:sunite/utils/error_messages.dart';

// Holds the signed-in user's profile for My Profile and Edit Profile,
// and loads other users' profiles for Other User's Profile and cards.
//
// Data flow: Firestore users/{uid} -> UserService -> UserProfile.fromMap
// -> ProfileProvider -> screens (rebuilt with notifyListeners).
// "Current groups" come from the groups collection (memberIds contains
// the user's ID) and are added to the profile here.
// main.dart tells it who is signed in, from AuthProvider.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._service, {PhotoService? photos})
    : _photos = photos ?? PhotoService();

  final UserService _service;
  final PhotoService _photos;
  StreamSubscription<UserProfile?>? _subscription;

  AppUser? _user;
  UserProfile? _profile;
  bool _isLoading = false;
  String? _error;

  // Other users' profiles, loaded once and reused (author names on cards)
  final Map<String, Future<UserProfile?>> _otherUsers = {};

  // The signed-in user's profile; null while loading, when signed out or
  // if users/{uid} doesn't exist
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isSignedIn => _user != null;

  // Signed up, but year and majors haven't been filled in yet
  bool get needsSetup =>
      _profile != null && (_profile!.year.isEmpty || _profile!.majors.isEmpty);

  // Called by main.dart whenever AuthProvider's user changes. It runs
  // while widgets are being built, so it doesn't notify listeners; the
  // Firestore stream does that when the profile arrives.
  void setUser(AppUser? user) {
    if (user?.uid == _user?.uid) return;
    _user = user;
    _listen();
  }

  void _listen() {
    _subscription?.cancel();
    _subscription = null;
    _profile = null;
    _error = null;
    final uid = _user?.uid;
    _isLoading = uid != null;
    if (uid == null) return;

    _subscription = watchUser(uid).listen(
      (profile) {
        _profile = profile;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _error = friendlyErrorMessage(error);
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  // "Try again" on the error state
  void retry() {
    _listen();
    notifyListeners();
  }

  // Creates users/{uid} if creating it at sign up failed. Throws a
  // ProfileException with a readable message if it fails again.
  Future<void> createMissingProfile() async {
    final user = _user;
    if (user == null) return;
    try {
      await _service.createProfileIfMissing(user);
    } catch (error) {
      throw ProfileException(friendlyErrorMessage(error));
    }
  }

  // Opens the gallery for Edit Profile. Returns null if nothing was
  // chosen; the photo is only saved with the rest of the form.
  Future<String?> pickPhoto() async {
    try {
      return await _photos.pickPhoto();
    } on PhotoTooLargeException {
      throw const ProfileException('This photo is too large.');
    } catch (error) {
      debugPrint('Could not open the photo: $error');
      throw const ProfileException('Couldn\'t open this photo.');
    }
  }

  // Saves Edit Profile. My Profile updates on its own, because the
  // Firestore stream sends the new document.
  Future<void> save(UserProfile profile) async {
    try {
      await _service.updateProfile(profile);
      _otherUsers.remove(profile.uid);
    } catch (error) {
      throw ProfileException(friendlyErrorMessage(error));
    }
  }

  // Live updates of a profile together with the groups the user is in,
  // for My Profile and Other User's Profile. Emits null if users/{uid}
  // doesn't exist. If the groups can't be loaded, the profile is still
  // shown, with no groups.
  Stream<UserProfile?> watchUser(String uid) {
    late final StreamController<UserProfile?> controller;
    StreamSubscription<UserProfile?>? profileSubscription;
    StreamSubscription<List<GroupMembership>>? groupsSubscription;
    UserProfile? profile;
    var groups = const <GroupMembership>[];
    var profileLoaded = false;

    void emit() {
      if (!profileLoaded) return;
      controller.add(profile?.copyWith(currentGroups: groups));
    }

    controller = StreamController<UserProfile?>(
      onListen: () {
        profileSubscription = _service.watchUser(uid).listen((value) {
          profile = value;
          profileLoaded = true;
          emit();
        }, onError: controller.addError);
        groupsSubscription = _service
            .watchGroupsOf(uid)
            .listen(
              (value) {
                groups = value;
                emit();
              },
              onError: (Object error) {
                debugPrint('Could not load the groups of $uid: $error');
              },
            );
      },
      onCancel: () async {
        await profileSubscription?.cancel();
        await groupsSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  // Another user's profile, read once and cached (names on cards)
  Future<UserProfile?> fetchUser(String uid) {
    return _otherUsers.putIfAbsent(uid, () async {
      try {
        return await _service.getUser(uid);
      } catch (error) {
        // Don't keep a failed lookup, so the next call tries again
        _otherUsers.remove(uid);
        rethrow;
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

// A failed save, with a message that can be shown in a SnackBar
class ProfileException implements Exception {
  final String message;

  const ProfileException(this.message);

  @override
  String toString() => message;
}
