import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/screens/profile/edit_profile_screen.dart';
import 'package:sunite/screens/profile/other_profile_screen.dart';
import 'package:sunite/screens/profile/profile_screen.dart';

import 'helpers/fake_profile_service.dart';

// Use a tall phone-sized screen so the whole profile is built
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// The signed-in test user, as stored in users/{uid}
const azra = UserProfile(
  uid: 'azra',
  fullName: 'Azra At',
  email: 'azra.at@sabanciuniv.edu',
  year: '4th year',
  majors: ['Computer Science & Eng.'],
  minors: ['Mathematics'],
  skills: ['Flutter', 'SQL', 'Python', 'NLP'],
);

// Shows [screen] with a ProfileProvider backed by [service], signed in
// as Azra
Future<void> pumpWithProfiles(
  WidgetTester tester,
  Widget screen,
  FakeProfileService service, {
  AppUser user = const AppUser(uid: 'azra', email: 'azra.at@sabanciuniv.edu'),
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => ProfileProvider(service)..setUser(user),
      child: MaterialApp(home: screen),
    ),
  );
}

FakeProfileService signedInAsAzra() =>
    FakeProfileService(profiles: {'azra': azra});

void main() {
  testWidgets(
    'My Profile shows the profile from Firestore and owner controls',
    (tester) async {
      useTallScreen(tester);
      await pumpWithProfiles(tester, const ProfileScreen(), signedInAsAzra());
      await tester.pumpAndSettle();

      expect(find.text('Azra At'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text('My Posts'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
    },
  );

  testWidgets('My Profile shows a spinner while the profile loads', (
    tester,
  ) async {
    await pumpWithProfiles(tester, const ProfileScreen(), signedInAsAzra());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('My Profile shows an error state with Try again', (tester) async {
    final service = signedInAsAzra()
      ..errorToThrow = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
    await pumpWithProfiles(tester, const ProfileScreen(), service);
    await tester.pumpAndSettle();

    expect(find.text('Couldn\'t load your profile'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    // Loading works again after the error is gone
    service.errorToThrow = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Azra At'), findsOneWidget);
  });

  testWidgets('Edit Profile saves a new skill and My Profile updates', (
    tester,
  ) async {
    useTallScreen(tester);
    final service = signedInAsAzra();
    await pumpWithProfiles(tester, const ProfileScreen(), service);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Edit Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Figma');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Saved to users/{uid}, then the confirmation dialog
    expect(service.updateCount, 1);
    expect(service.profileOf('azra')?.skills, contains('Figma'));
    expect(find.text('Profile saved'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Back on My Profile, updated from the Firestore stream, with a SnackBar
    expect(find.text('Log Out'), findsOneWidget);
    expect(find.text('Figma'), findsOneWidget);
    expect(find.widgetWithText(SnackBar, 'Profile saved'), findsOneWidget);
  });

  testWidgets('Edit Profile stays open and shows a SnackBar if saving fails', (
    tester,
  ) async {
    useTallScreen(tester);
    final service = signedInAsAzra();
    await pumpWithProfiles(tester, const ProfileScreen(), service);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Edit Profile'));
    await tester.pumpAndSettle();

    service.errorToThrow = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Profile saved'), findsNothing);
    expect(find.textContaining('Couldn\'t save your profile'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
  });

  testWidgets('Edit Profile shows inline errors and no dialog when invalid', (
    tester,
  ) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      const MaterialApp(home: EditProfileScreen(profile: azra)),
    );

    // Remove the only major, then try to save
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(InputChip, 'Computer Science & Eng.'),
        matching: find.byIcon(Icons.clear),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Add at least one major'), findsOneWidget);
    expect(find.text('Profile saved'), findsNothing);
  });

  testWidgets('Other User\'s Profile loads by ID and has no owner controls', (
    tester,
  ) async {
    const elif = UserProfile(
      uid: 'elif',
      fullName: 'Elif Çamlıkaya',
      email: 'elif.c@sabanciuniv.edu',
      year: '3rd year',
      majors: ['Computer Science & Eng.'],
      minors: ['Business Analytics'],
      skills: ['UI design', 'Figma', 'Dart'],
    );
    await pumpWithProfiles(
      tester,
      const OtherProfileScreen(userId: 'elif'),
      FakeProfileService(profiles: {'azra': azra, 'elif': elif}),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Elif Çamlıkaya'), findsOneWidget);
    expect(find.text('Contact by e-mail'), findsOneWidget);
    expect(find.text('Log Out'), findsNothing);
    expect(find.text('My Posts'), findsNothing);
  });

  testWidgets('Other User\'s Profile shows Profile not found', (tester) async {
    await pumpWithProfiles(
      tester,
      const OtherProfileScreen(userId: 'nobody'),
      signedInAsAzra(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profile not found'), findsOneWidget);
  });

  // Issue #3: closing the "Add major" dialog used to crash Edit Profile
  testWidgets('Add major dialog can be cancelled and used again', (
    tester,
  ) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      const MaterialApp(home: EditProfileScreen(profile: azra)),
    );

    // Open the dialog and cancel it
    await tester.tap(find.text('Add major'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);

    // Open it again and add a major
    await tester.tap(find.text('Add major'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Economics',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Economics'), findsOneWidget);
  });
}
