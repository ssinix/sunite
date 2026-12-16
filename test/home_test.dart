import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/app_user.dart';

import 'helpers/fake_auth_service.dart';

void main() {
  testWidgets('Home greets the signed-in user by first name', (tester) async {
    await pumpApp(
      tester,
      signedInUser: const AppUser(
        uid: 'uid-ece',
        email: 'ece@sabanciuniv.edu',
        name: 'Ece Ulutaş',
      ),
    );

    expect(find.text('Hi Ece, what are you looking for?'), findsOneWidget);
  });

  testWidgets('Home greets without a name if the profile has none',
      (tester) async {
    await pumpApp(
      tester,
      signedInUser: const AppUser(uid: 'uid-x', email: 'x@sabanciuniv.edu'),
    );

    expect(find.text('Hi, what are you looking for?'), findsOneWidget);
  });
}
