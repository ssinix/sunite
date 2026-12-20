import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/auth_failure.dart';

// Firebase Authentication calls
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth;

  final FirebaseAuth? _auth;

  FirebaseAuth get _firebase => _auth ?? FirebaseAuth.instance;

  // 10.0.2.2 = this computer from the Android emulator
  static Future<void> useEmulator({int port = 9099}) {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return FirebaseAuth.instance.useAuthEmulator(
      isAndroid ? '10.0.2.2' : 'localhost',
      port,
    );
  }

  // Signed-in user or null, also fires on start with the saved session
  Stream<AppUser?> authStateChanges() {
    return _firebase.authStateChanges().map(_toAppUser);
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _firebase.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toAppUser(result.user)!;
    } on FirebaseAuthException catch (e) {
      throw failureFor(e);
    }
  }

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final result = await _firebase.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = result.user!;
      await user.updateDisplayName(name);
      return AppUser(uid: user.uid, email: user.email ?? email, name: name);
    } on FirebaseAuthException catch (e) {
      throw failureFor(e);
    }
  }

  Future<void> signOut() => _firebase.signOut();

  // Sends the verification link to the signed-in user
  Future<void> sendVerificationEmail() async {
    try {
      await _currentUser.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw failureFor(e);
    }
  }

  // The link is opened outside the app, so ask Firebase again
  Future<bool> isEmailVerified() async {
    try {
      await _currentUser.reload();
      return _currentUser.emailVerified;
    } on FirebaseAuthException catch (e) {
      throw failureFor(e);
    }
  }

  User get _currentUser {
    final user = _firebase.currentUser;
    if (user == null) {
      throw const AuthFailure('Log in again to verify your e-mail.');
    }
    return user;
  }

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? '',
    );
  }

  static AuthFailure failureFor(FirebaseAuthException e) {
    switch (e.code) {
      // same message for wrong password and unknown e-mail
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'INVALID_LOGIN_CREDENTIALS':
        return const AuthFailure(
          'Wrong e-mail or password.',
          field: AuthField.password,
        );
      case 'email-already-in-use':
        return const AuthFailure(
          'An account with this e-mail already exists. Log in instead.',
          field: AuthField.email,
        );
      case 'weak-password':
        return const AuthFailure(
          'Password is too weak. Use at least 6 characters.',
          field: AuthField.password,
        );
      case 'invalid-email':
        return const AuthFailure(
          'This e-mail address is not valid.',
          field: AuthField.email,
        );
      case 'user-disabled':
        return const AuthFailure('This account has been disabled.');
      case 'too-many-requests':
        return const AuthFailure(
          'Too many attempts. Wait a minute and try again.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          'No connection. Check your internet and try again.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          'E-mail sign-in is not turned on for SUnite yet.',
        );
      default:
        return const AuthFailure('Something went wrong. Please try again.');
    }
  }
}
