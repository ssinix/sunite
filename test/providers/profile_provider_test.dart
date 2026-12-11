import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';

import '../helpers/fake_profile_service.dart';

const _user = AppUser(uid: 'azra', email: 'azra.at@sabanciuniv.edu');

const _azra = UserProfile(
  uid: 'azra',
  fullName: 'Azra At',
  email: 'azra.at@sabanciuniv.edu',
  year: '4th year',
  majors: ['Computer Science & Eng.'],
  minors: [],
  skills: ['Flutter'],
);

void main() {
  test('loads the signed-in user\'s profile', () async {
    final provider = ProfileProvider(
      FakeProfileService(profiles: {'azra': _azra}),
    );
    expect(provider.isLoading, isFalse);

    provider.setUser(_user);
    expect(provider.isLoading, isTrue);
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.profile?.fullName, 'Azra At');
    expect(provider.needsSetup, isFalse);
  });

  test('a new account with no year or majors needs setup', () async {
    final service = FakeProfileService();
    final provider = ProfileProvider(service)..setUser(_user);
    await pumpEventQueue();
    expect(provider.profile, isNull);

    // Creating the missing document updates the profile through the stream
    await provider.createMissingProfile();
    await pumpEventQueue();
    expect(provider.profile?.email, 'azra.at@sabanciuniv.edu');
    expect(provider.needsSetup, isTrue);
  });

  test('shows a readable error when loading fails', () async {
    final service = FakeProfileService()
      ..errorToThrow = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    final provider = ProfileProvider(service)..setUser(_user);
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.error, contains('permission'));
  });

  test('save updates the profile through the Firestore stream', () async {
    final service = FakeProfileService(profiles: {'azra': _azra});
    final provider = ProfileProvider(service)..setUser(_user);
    await pumpEventQueue();

    await provider.save(_azra.copyWith(skills: ['Flutter', 'Figma']));
    await pumpEventQueue();

    expect(service.updateCount, 1);
    expect(provider.profile?.skills, ['Flutter', 'Figma']);
  });

  test('a failed save throws a ProfileException', () async {
    final service = FakeProfileService(profiles: {'azra': _azra});
    final provider = ProfileProvider(service)..setUser(_user);
    await pumpEventQueue();

    service.errorToThrow = Exception('offline');
    expect(provider.save(_azra), throwsA(isA<ProfileException>()));
  });

  test('adds the groups the user is in to the profile', () async {
    final service = FakeProfileService(profiles: {'azra': _azra});
    final provider = ProfileProvider(service)..setUser(_user);
    await pumpEventQueue();
    expect(provider.profile?.currentGroups, isEmpty);

    // Azra joins a group: the profile updates from the groups stream
    service.setGroups('azra', const [
      GroupMembership(
        groupId: 'g1',
        groupName: 'CS310 app team',
        isOwner: true,
      ),
    ]);
    await pumpEventQueue();

    expect(provider.profile?.currentGroups.single.groupName, 'CS310 app team');
    expect(provider.profile?.skills, ['Flutter']);
  });

  test('signing out clears the profile', () async {
    final provider = ProfileProvider(
      FakeProfileService(profiles: {'azra': _azra}),
    )..setUser(_user);
    await pumpEventQueue();

    provider.setUser(null);
    expect(provider.profile, isNull);
    expect(provider.isSignedIn, isFalse);
  });
}
