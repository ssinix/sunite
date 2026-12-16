import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/widgets/user_avatar.dart';

UserProfile userWithPhoto(String? photoUrl) => UserProfile(
  fullName: 'Ece Ulutaş',
  email: 'ece@sabanciuniv.edu',
  year: '',
  majors: const [],
  minors: const [],
  skills: const [],
  photoUrl: photoUrl,
);

void main() {
  test('uses the right image for each kind of photoUrl', () {
    expect(UserAvatar.photoOf(userWithPhoto(null)), isNull);
    expect(
      UserAvatar.photoOf(userWithPhoto('https://example.com/a.png')),
      isA<NetworkImage>(),
    );
    expect(
      UserAvatar.photoOf(userWithPhoto('data:image/png;base64,AAAA')),
      isA<MemoryImage>(),
    );
  });

  testWidgets('shows the initials if the saved photo is broken', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: UserAvatar(user: userWithPhoto('data:broken!'))),
    );

    expect(find.text('EU'), findsOneWidget);
  });
}
