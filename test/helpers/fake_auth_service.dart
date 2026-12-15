import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sunite/main.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/screens/login/login_screen.dart';
import 'package:sunite/services/auth_service.dart';
import 'package:sunite/services/user_service.dart';

import 'fake_group_service.dart';

// Fake Firebase Auth for widget tests
class FakeAuthService implements AuthService {
  FakeAuthService({AppUser? signedInUser}) {
    _changes.add(signedInUser);
  }

  final _changes = StreamController<AppUser?>();

  // email -> password
  final Map<String, String> passwords = {};

  @override
  Stream<AppUser?> authStateChanges() => _changes.stream;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    if (passwords[email] != password) {
      throw _failure('invalid-credential');
    }
    return _signedIn(AppUser(uid: 'uid-$email', email: email));
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (passwords.containsKey(email)) throw _failure('email-already-in-use');
    if (password.length < 6) throw _failure('weak-password');

    passwords[email] = password;
    return _signedIn(AppUser(uid: 'uid-$email', email: email, name: name));
  }

  @override
  Future<void> signOut() async => _changes.add(null);

  AppUser _signedIn(AppUser user) {
    _changes.add(user);
    return user;
  }

  static Exception _failure(String code) {
    return AuthService.failureFor(FirebaseAuthException(code: code));
  }
}

const testUser = AppUser(
  uid: 'uid-mert',
  email: 'mert@sabanciuniv.edu',
  name: 'Mert',
);

// Fake users collection: uid -> profile
class FakeUserService implements UserService {
  final Map<String, AppUser> profiles = {};
  bool fail = false;

  @override
  Future<void> createProfileIfMissing(AppUser user) async {
    if (fail) throw Exception('offline');
    profiles.putIfAbsent(user.uid, () => user);
  }
}

// Starts the app with the fake services
Future<FakeAuthService> pumpApp(
  WidgetTester tester, {
  AppUser? signedInUser,
  FakeUserService? users,
  FakeGroupService? groups,
}) async {
  final service = FakeAuthService(signedInUser: signedInUser);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(service, users ?? FakeUserService()),
        ),
        // My Groups is built even when another tab is showing
        ChangeNotifierProxyProvider<AuthProvider, GroupProvider>(
          create: (_) => GroupProvider(groups ?? FakeGroupService()),
          update: (_, auth, provider) => provider!..setUser(auth.user),
        ),
      ],
      child: const SUniteApp(),
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

// Types into the InputBox with this title
Future<void> enterField(WidgetTester tester, String title, String text) async {
  final field = find.descendant(
    of: find.byWidgetPredicate((w) => w is InputBox && w.title == title),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(field, text);
}
