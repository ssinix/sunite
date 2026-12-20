import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/providers/settings_provider.dart';
import 'package:sunite/screens/group_detail/group_detail_screen.dart';
import 'package:sunite/screens/profile/edit_profile_screen.dart';
import 'package:sunite/screens/profile/other_profile_screen.dart';
import 'package:sunite/screens/profile/profile_screen.dart';
import 'package:sunite/services/photo_service.dart';
import 'package:sunite/services/settings_service.dart';
import 'package:sunite/widgets/user_avatar.dart';
import 'package:url_launcher/url_launcher.dart';

import 'helpers/fake_group_service.dart';
import 'helpers/fake_post_service.dart';
import 'helpers/fake_profile_service.dart';

// Use a tall phone-sized screen so the whole profile is built
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// A 1x1 PNG, as PhotoService returns it
const testPhoto =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJ'
    'AAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

// Gallery that always gives [photo], or fails
class FakePhotoService implements PhotoService {
  FakePhotoService({this.photo, this.error});

  final String? photo;
  final Object? error;

  @override
  Future<String?> pickPhoto() async {
    if (error != null) throw error!;
    return photo;
  }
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
  PhotoService? photos,
  FakePostService? posts,
  FakeGroupService? groups,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              ProfileProvider(service, photos: photos)..setUser(user),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(SettingsService()),
        ),
        // The profile counts the user's posts
        ChangeNotifierProvider(
          create: (_) => PostProvider(
            posts ?? FakePostService(),
            FakeBoardFilterService(),
          )..setUser(user.uid),
        ),
        // Group Detail, opened from a group card
        ChangeNotifierProvider(
          create: (_) =>
              GroupProvider(groups ?? FakeGroupService())..setUser(user),
        ),
      ],
      child: MaterialApp(home: screen),
    ),
  );
}

// The gear on My Profile: Edit Profile, photo and Dark mode
Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
}

Future<void> openEditProfile(WidgetTester tester) async {
  await openSettings(tester);
  await tester.tap(find.text('Edit Profile'));
  await tester.pumpAndSettle();
}

FakeProfileService signedInAsAzra() =>
    FakeProfileService(profiles: {'azra': azra});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'My Profile shows the profile from Firestore and owner controls',
    (tester) async {
      useTallScreen(tester);
      await pumpWithProfiles(tester, const ProfileScreen(), signedInAsAzra());
      await tester.pumpAndSettle();

      expect(find.text('Azra At'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('4th year · Computer Science & Eng.'), findsOneWidget);
      expect(find.text('Minor: Mathematics'), findsOneWidget);
      expect(find.text('My Posts'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
    },
  );

  testWidgets('My Profile lists the groups the user is in', (tester) async {
    useTallScreen(tester);
    final service = signedInAsAzra()
      ..setGroups('azra', const [
        GroupMembership(
          groupId: 'g1',
          groupName: 'CS310 app team',
          isOwner: true,
        ),
        GroupMembership(
          groupId: 'g2',
          groupName: 'CS412 study group',
          isOwner: false,
        ),
      ]);
    await pumpWithProfiles(tester, const ProfileScreen(), service);
    await tester.pumpAndSettle();

    expect(find.text('Not in any groups yet'), findsNothing);
    expect(find.text('CS310 app team'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('CS412 study group'), findsOneWidget);
    expect(find.text('Member'), findsOneWidget);
  });

  testWidgets('tapping a group on My Profile opens its Group Detail', (
    tester,
  ) async {
    useTallScreen(tester);
    final service = signedInAsAzra()
      ..setGroups('azra', const [
        GroupMembership(
          groupId: 'cs310-team',
          groupName: 'CS310 app team',
          isOwner: true,
        ),
      ]);
    await pumpWithProfiles(
      tester,
      const ProfileScreen(),
      service,
      groups: FakeGroupService.withSampleData(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('CS310 app team'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupDetailScreen), findsOneWidget);
    expect(find.text('Group Detail coming soon'), findsNothing);
  });

  testWidgets('My Profile counts skills, groups and posts', (tester) async {
    useTallScreen(tester);
    final service = signedInAsAzra()
      ..setGroups('azra', const [
        GroupMembership(
          groupId: 'g1',
          groupName: 'CS310 app team',
          isOwner: true,
        ),
      ]);
    final posts = FakePostService(
      posts: [
        testPost(id: 'a', authorId: 'azra'),
        testPost(id: 'b', authorId: 'azra'),
        testPost(id: 'c', authorId: 'someone-else'),
      ],
    );
    await pumpWithProfiles(
      tester,
      const ProfileScreen(),
      service,
      posts: posts,
    );
    await tester.pumpAndSettle();

    String countAbove(String label) {
      final tile = find
          .ancestor(of: find.text(label), matching: find.byType(Column))
          .first;
      final number = find.descendant(of: tile, matching: find.byType(Text));
      return tester.widget<Text>(number.first).data!;
    }

    expect(countAbove('Skills'), '4');
    expect(countAbove('Groups'), '1');
    expect(countAbove('Posts'), '2');

    // Tapping Posts opens My Posts
    await tester.tap(find.text('Posts'));
    await tester.pumpAndSettle();
    expect(find.text('My Posts'), findsWidgets);
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('the gear has Edit Profile, photo and Dark mode', (tester) async {
    useTallScreen(tester);
    await pumpWithProfiles(tester, const ProfileScreen(), signedInAsAzra());
    await tester.pumpAndSettle();

    // These moved off the page into the gear
    expect(find.text('Edit Profile'), findsNothing);
    expect(find.text('Dark mode'), findsNothing);

    await openSettings(tester);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.text('Dark mode'), findsOneWidget);
  });

  testWidgets('Dark mode switch changes and saves the theme', (tester) async {
    useTallScreen(tester);
    await pumpWithProfiles(tester, const ProfileScreen(), signedInAsAzra());
    await tester.pumpAndSettle();

    await openSettings(tester);
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(ProfileScreen));
    expect(context.read<SettingsProvider>().isDarkMode, isTrue);
    expect(find.text('Dark mode turned on'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('themeMode'), 'dark');
  });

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

  testWidgets('a new account completes first-time setup from My Profile', (
    tester,
  ) async {
    useTallScreen(tester);
    final service = FakeProfileService();
    await pumpWithProfiles(
      tester,
      const ProfileScreen(),
      service,
      user: const AppUser(
        uid: 'new',
        email: 'deniz.kaya@sabanciuniv.edu',
        name: 'Deniz Kaya',
      ),
    );
    await tester.pumpAndSettle();

    // No users/{uid} yet (it failed at sign up): create it
    expect(find.text('Set up your profile'), findsOneWidget);
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();
    expect(service.createCount, 1);
    expect(find.text('Deniz Kaya'), findsOneWidget);

    // Year and majors are still empty
    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2nd year').last);
    await tester.pumpAndSettle();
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

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(service.profileOf('new')?.majors, ['Economics']);
    expect(find.text('Profile set up'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Back on My Profile, and the setup card is gone
    expect(find.text('2nd year · Economics'), findsOneWidget);
    expect(find.text('Complete your profile'), findsNothing);
  });

  testWidgets('Edit Profile saves a new skill and My Profile updates', (
    tester,
  ) async {
    useTallScreen(tester);
    final service = signedInAsAzra();
    await pumpWithProfiles(tester, const ProfileScreen(), service);
    await tester.pumpAndSettle();

    await openEditProfile(tester);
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

    await openEditProfile(tester);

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

  testWidgets('Edit Profile adds a photo and can remove it', (tester) async {
    useTallScreen(tester);
    final service = signedInAsAzra();
    await pumpWithProfiles(
      tester,
      const ProfileScreen(),
      service,
      photos: FakePhotoService(photo: testPhoto),
    );
    await tester.pumpAndSettle();

    Future<void> editAndSave(String button) async {
      await openEditProfile(tester);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }

    await editAndSave('Add photo');
    expect(service.profileOf('azra')?.photoUrl, testPhoto);
    final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
    expect(UserAvatar.photoOf(avatar.user), isA<MemoryImage>());

    await editAndSave('Remove photo');
    expect(service.profileOf('azra')?.photoUrl, isNull);
  });

  testWidgets('tapping the photo on My Profile adds one or shows it bigger', (
    tester,
  ) async {
    useTallScreen(tester);
    final service = signedInAsAzra();
    await pumpWithProfiles(
      tester,
      const ProfileScreen(),
      service,
      photos: FakePhotoService(photo: testPhoto),
    );
    await tester.pumpAndSettle();

    // No photo yet: offers to add one, and saves it right away
    await tester.tap(find.byType(UserAvatar));
    await tester.pumpAndSettle();
    expect(find.text('You don\'t have a profile photo yet'), findsOneWidget);
    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    expect(service.profileOf('azra')?.photoUrl, testPhoto);
    expect(service.profileOf('azra')?.skills, azra.skills);
    expect(find.text('Profile photo saved'), findsOneWidget);

    // With a photo: shows it bigger
    await tester.tap(find.byType(UserAvatar));
    await tester.pumpAndSettle();
    final big = tester.widget<UserAvatar>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(UserAvatar),
      ),
    );
    expect(big.radius, greaterThan(44));
    expect(find.text('Change photo'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('another user\'s photo opens bigger without a change button', (
    tester,
  ) async {
    useTallScreen(tester);
    await pumpWithProfiles(
      tester,
      const OtherProfileScreen(userId: 'elif'),
      FakeProfileService(
        profiles: {'elif': azra.copyWith(photoUrl: testPhoto)},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(UserAvatar));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Change photo'), findsNothing);
  });

  testWidgets('Edit Profile shows a SnackBar if the photo is too large', (
    tester,
  ) async {
    useTallScreen(tester);
    await pumpWithProfiles(
      tester,
      const EditProfileScreen(profile: azra),
      signedInAsAzra(),
      photos: FakePhotoService(error: const PhotoTooLargeException()),
    );
    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();

    expect(find.text('This photo is too large.'), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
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

  group('Contact by e-mail', () {
    const elif = UserProfile(
      uid: 'elif',
      fullName: 'Elif Çamlıkaya',
      email: 'elif.c@sabanciuniv.edu',
      year: '3rd year',
      majors: [],
      minors: [],
      skills: [],
    );
    final opened = <Uri>[];
    var hasMailApp = true;

    setUp(() {
      opened.clear();
      hasMailApp = true;
      OtherProfileScreen.openUrl = (url) async {
        opened.add(url);
        return hasMailApp;
      };
    });
    tearDown(() => OtherProfileScreen.openUrl = launchUrl);

    Future<void> tapContact(WidgetTester tester) async {
      await pumpWithProfiles(
        tester,
        const OtherProfileScreen(userId: 'elif'),
        FakeProfileService(profiles: {'elif': elif}),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contact by e-mail'));
      await tester.pumpAndSettle();
    }

    testWidgets('opens the mail app with the address', (tester) async {
      await tapContact(tester);

      expect(opened.single.scheme, 'mailto');
      expect(opened.single.path, 'elif.c@sabanciuniv.edu');
      expect(find.textContaining('was copied'), findsNothing);
    });

    testWidgets('copies the address when there is no mail app', (tester) async {
      hasMailApp = false;
      // Accept the copy, since tests have no real clipboard
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => null,
      );
      await tapContact(tester);

      expect(find.textContaining('was copied'), findsOneWidget);
    });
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
