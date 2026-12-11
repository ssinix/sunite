import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth_service.dart';

void main() {
  testWidgets('A signed-in user starts on the bottom navigation bar',
      (tester) async {
    await pumpApp(tester, signedInUser: testUser);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('My Groups'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
  });
}
