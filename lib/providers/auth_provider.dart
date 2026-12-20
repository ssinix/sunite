import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/auth_failure.dart';
import 'package:sunite/services/auth_service.dart';
import 'package:sunite/services/last_email_service.dart';
import 'package:sunite/services/user_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service, this._users, this._lastEmail) {
    _subscription = _service.authStateChanges().listen((user) {
      _user = user;
      _isReady = true;
      notifyListeners();
    });
  }

  final AuthService _service;
  final UserService _users;
  final LastEmailService _lastEmail;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _isReady = false;
  bool _isLoading = false;
  AuthFailure? _error;

  AppUser? get user => _user;
  bool get isSignedIn => _user != null;

  // false until the first auth state arrives
  bool get isReady => _isReady;
  bool get isLoading => _isLoading;
  AuthFailure? get error => _error;

  Future<bool> signIn({required String email, required String password}) {
    return _run(() => _service.signIn(email: email, password: password));
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(
      () => _service.signUp(name: name, email: email, password: password),
    );
  }

  Future<void> signOut() => _service.signOut();

  // Returns an error message, or null when the link was sent
  Future<String?> sendVerificationEmail() async {
    try {
      await _service.sendVerificationEmail();
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  // Returns null when the e-mail is verified, otherwise what to tell the user
  Future<String?> checkEmailVerified() async {
    try {
      if (await _service.isEmailVerified()) return null;
      return 'Not verified yet. Open the link in your inbox first.';
    } on AuthFailure catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<bool> _run(Future<AppUser> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await action();
      _user = user;
      await _createProfile(user);
      await _saveLastEmail(user.email);
      return true;
    } on AuthFailure catch (e) {
      _error = e;
      return false;
    } catch (_) {
      _error = const AuthFailure('Something went wrong. Please try again.');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // if this fails the user is still signed in, and it is tried again on the next log in
  Future<void> _createProfile(AppUser user) async {
    try {
      await _users.createProfileIfMissing(user);
    } catch (e) {
      debugPrint('Could not create users/${user.uid}: $e');
    }
  }

  // The last e-mail used on this device, or empty
  Future<String> loadLastEmail() async {
    try {
      return await _lastEmail.load();
    } catch (e) {
      debugPrint('Could not load the last e-mail: $e');
      return '';
    }
  }

  Future<void> _saveLastEmail(String email) async {
    try {
      await _lastEmail.save(email);
    } catch (e) {
      debugPrint('Could not save the last e-mail: $e');
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
