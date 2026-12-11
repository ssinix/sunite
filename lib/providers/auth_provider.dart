import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/auth_failure.dart';
import 'package:sunite/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _subscription = _service.authStateChanges().listen((user) {
      _user = user;
      _isReady = true;
      notifyListeners();
    });
  }

  final AuthService _service;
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

  Future<bool> _run(Future<AppUser> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await action();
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

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
