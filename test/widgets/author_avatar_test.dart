import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/widgets/author_avatar.dart';
import 'package:sunite/widgets/user_avatar.dart';

import '../helpers/fake_profile_service.dart';

const _elif = UserProfile(
  uid: 'elif',
  fullName: 'Elif Çamlıkaya',
  email: 'elif.c@sabanciuniv.edu',
  year: '3rd year',
  majors: [],
  minors: [],
  skills: [],
  photoUrl: 'https://example.com/elif.jpg',
);

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) =>
          ProfileProvider(FakeProfileService(profiles: {'elif': _elif})),
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
}

void main() {
  testWidgets('uses the author\'s profile from users/{uid}', (tester) async {
    await _pump(tester, const AuthorAvatar(userId: 'elif', name: 'Elif'));
    await tester.pumpAndSettle();

    final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
    expect(avatar.user.photoUrl, _elif.photoUrl);
  });

  testWidgets('shows the initials of the post\'s name for an unknown user', (
    tester,
  ) async {
    await _pump(
      tester,
      const AuthorAvatar(userId: 'nobody', name: 'Mert Kaya'),
    );
    await tester.pumpAndSettle();

    expect(find.text('MK'), findsOneWidget);
  });
}
