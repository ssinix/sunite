import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunite/models/auth_failure.dart';
import 'package:sunite/screens/login/login_screen.dart';
import 'package:sunite/services/auth_service.dart';
import 'package:sunite/services/last_email_service.dart';
import 'package:sunite/utils/validators.dart';

import 'helpers/fake_auth_service.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  group('Auth gate', () {
    testWidgets('shows Login when nobody is signed in', (tester) async {
      await pumpApp(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('skips Login when a session is restored', (tester) async {
      await pumpApp(tester, signedInUser: testUser);

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });

  group('Log In', () {
    testWidgets('a non-SU e-mail is rejected before calling Firebase',
        (tester) async {
      await pumpApp(tester);
      await enterField(tester, 'SU e-mail', 'mert@gmail.com');
      await enterField(tester, 'Password', 'secret123');
      await tapText(tester, 'Log In');

      expect(find.text('Must be @sabanciuniv.edu'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('a wrong password shows a message under Password',
        (tester) async {
      final auth = await pumpApp(tester);
      auth.passwords[testUser.email] = 'secret123';

      await enterField(tester, 'SU e-mail', testUser.email);
      await enterField(tester, 'Password', 'wrong-one');
      await tapText(tester, 'Log In');

      expect(find.text('Wrong e-mail or password.'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('the right password opens Home', (tester) async {
      final auth = await pumpApp(tester);
      auth.passwords[testUser.email] = 'secret123';

      await enterField(tester, 'SU e-mail', testUser.email);
      await enterField(tester, 'Password', 'secret123');
      await tapText(tester, 'Log In');

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Logged in as ${testUser.email}'), findsOneWidget);
    });
  });

  group('Sign Up', () {
    Future<void> fillSignUp(
      WidgetTester tester, {
      required String email,
      required String password,
    }) async {
      await tapText(tester, 'No account? Create account');
      await enterField(tester, 'Full name', 'Mert Ali');
      await enterField(tester, 'SU e-mail', email);
      await enterField(tester, 'Password', password);
      await enterField(tester, 'Confirm password', password);
      await tester.ensureVisible(find.text('Create Account'));
      await tapText(tester, 'Create Account');
    }

    testWidgets('an e-mail already in use shows a message under SU e-mail',
        (tester) async {
      final auth = await pumpApp(tester);
      auth.passwords[testUser.email] = 'secret123';

      await fillSignUp(tester, email: testUser.email, password: 'another123');

      expect(
        find.text('An account with this e-mail already exists. Log in instead.'),
        findsOneWidget,
      );
    });

    testWidgets('a weak password shows a message under Password',
        (tester) async {
      await pumpApp(tester);

      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: '123');

      expect(
        find.text('Password is too weak. Use at least 6 characters.'),
        findsOneWidget,
      );
    });

    testWidgets('a new account opens Home with nothing to go back to',
        (tester) async {
      await pumpApp(tester);

      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: 'secret123');
      expect(find.text('Account created. Welcome, Mert Ali!'), findsOneWidget);
      await tapText(tester, 'Do this later');

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('Verify Email sends the link, and Resend sends it again',
        (tester) async {
      final auth = await pumpApp(tester);

      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: 'secret123');
      expect(find.text('We sent a link to'), findsOneWidget);
      expect(find.text('new@sabanciuniv.edu'), findsOneWidget);
      expect(auth.linksSent, 1);

      await tapText(tester, "Didn't get it? Resend link");
      expect(auth.linksSent, 2);
      expect(find.text('Verification link sent'), findsOneWidget);
    });

    testWidgets('Verify Email only continues once the link was opened',
        (tester) async {
      final auth = await pumpApp(tester);
      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: 'secret123');

      await tapText(tester, "I've verified");
      expect(
        find.text('Not verified yet. Open the link in your inbox first.'),
        findsOneWidget,
      );
      expect(find.byType(NavigationBar), findsNothing);

      auth.linkOpened = true;
      await tapText(tester, "I've verified");
      expect(find.text('E-mail verified'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('Verify Email says when the link could not be sent',
        (tester) async {
      final auth = await pumpApp(tester);
      auth.failSending = true;

      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: 'secret123');

      expect(find.text('We could not send a link to'), findsOneWidget);
      expect(
        find.text('Too many attempts. Wait a minute and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('a new account gets a users/{uid} profile', (tester) async {
      final users = FakeUserService();
      await pumpApp(tester, users: users);

      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: 'secret123');

      final profile = users.profiles['uid-new@sabanciuniv.edu'];
      expect(profile?.name, 'Mert Ali');
      expect(profile?.email, 'new@sabanciuniv.edu');
    });

    testWidgets('a failed profile write still signs the user in',
        (tester) async {
      final users = FakeUserService()..fail = true;
      await pumpApp(tester, users: users);

      await fillSignUp(tester, email: 'new@sabanciuniv.edu', password: 'secret123');
      await tapText(tester, 'Do this later');

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(users.profiles, isEmpty);
    });
  });

  testWidgets('log in saves the e-mail, a wrong password does not',
      (tester) async {
    final lastEmail = FakeLastEmailService();
    final auth = await pumpApp(tester, lastEmail: lastEmail);
    auth.passwords[testUser.email] = 'secret123';

    await enterField(tester, 'SU e-mail', testUser.email);
    await enterField(tester, 'Password', 'wrong-one');
    await tapText(tester, 'Log In');
    expect(lastEmail.saved, isEmpty);

    await enterField(tester, 'Password', 'secret123');
    await tapText(tester, 'Log In');
    expect(lastEmail.saved, testUser.email);
  });

  testWidgets('Login starts with the last e-mail filled in', (tester) async {
    await pumpApp(tester, lastEmail: FakeLastEmailService(testUser.email));

    expect(find.text(testUser.email), findsOneWidget);
  });

  test('LastEmailService keeps the e-mail in Shared Preferences', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await LastEmailService().load(), isEmpty);

    await LastEmailService().save(testUser.email);
    expect(await LastEmailService().load(), testUser.email);
  });

  testWidgets('log in creates the profile if it is missing', (tester) async {
    final users = FakeUserService();
    final auth = await pumpApp(tester, users: users);
    auth.passwords[testUser.email] = 'secret123';

    await enterField(tester, 'SU e-mail', testUser.email);
    await enterField(tester, 'Password', 'secret123');
    await tapText(tester, 'Log In');

    expect(users.profiles.containsKey('uid-${testUser.email}'), isTrue);
  });

  testWidgets('Log Out returns to Login and clears the back stack',
      (tester) async {
    // tall screen so Log Out is built
    tester.view.physicalSize = const Size(1800, 4800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpApp(tester, signedInUser: testUser);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Log Out');
    // dialog button
    await tapText(tester, 'Log Out');

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('You have been logged out'), findsOneWidget);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    expect(navigator.canPop(), isFalse);
  });

  test('SU e-mail check', () {
    expect(validateSuEmail('mert@sabanciuniv.edu'), isNull);
    expect(validateSuEmail('mert@gmail.com'), 'Must be @sabanciuniv.edu');
    expect(validateSuEmail('mert ali@sabanciuniv.edu'), 'This e-mail address is not valid.');
    expect(validateSuEmail('@sabanciuniv.edu'), 'This e-mail address is not valid.');
  });

  group('Firebase error messages', () {
    AuthFailure failureFor(String code) =>
        AuthService.failureFor(FirebaseAuthException(code: code));

    test('wrong password and unknown e-mail give the same message', () {
      for (final code in ['wrong-password', 'invalid-credential', 'user-not-found']) {
        expect(failureFor(code).message, 'Wrong e-mail or password.');
        expect(failureFor(code).field, AuthField.password);
      }
    });

    test('each sign-up error belongs to the right field', () {
      expect(failureFor('email-already-in-use').field, AuthField.email);
      expect(failureFor('invalid-email').field, AuthField.email);
      expect(failureFor('weak-password').field, AuthField.password);
    });

    test('unknown codes get a general message', () {
      expect(
        failureFor('something-new').message,
        'Something went wrong. Please try again.',
      );
      expect(failureFor('something-new').field, AuthField.none);
    });
  });
}
