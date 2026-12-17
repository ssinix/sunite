import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/screens/home/home_posts.dart';
import 'package:sunite/utils/app_theme.dart';

import 'helpers/fake_post_service.dart';
import 'helpers/fake_profile_service.dart';

void main() {
  testWidgets('post cards follow the light and dark theme', (tester) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: HomePostCard(post: testPost())),
        ),
      );
      await tester.pumpAndSettle();

      final card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(HomePostCard),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (card.decoration! as BoxDecoration).color,
        theme.colorScheme.surfaceContainerLow,
      );
    }
  });

  testWidgets('a long author name fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        // The card loads the author's photo through ProfileProvider
        create: (_) => ProfileProvider(FakeProfileService()),
        child: MaterialApp(
          home: Scaffold(
            body: HomePostCard(
              post: testPost(
                type: PostType.person,
                category: 'Erasmus',
                categoryField: 'TU Delft',
                title: 'Looking for flatmates',
                lookingFor: const ['Flatmate'],
                authorName: 'A Very Long Student Name That Goes On · 3rd year',
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
