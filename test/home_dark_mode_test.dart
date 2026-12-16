import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/screens/home/home_posts.dart';
import 'package:sunite/utils/app_theme.dart';

void main() {
  testWidgets('post cards follow the light and dark theme', (tester) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: HomePostCard(post: sampleHomePosts.first)),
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
      const MaterialApp(
        home: Scaffold(
          body: HomePostCard(
            post: HomePost(
              type: HomePostType.person,
              category: 'Erasmus',
              code: 'TU Delft',
              title: 'Looking for flatmates',
              tags: ['Flatmate'],
              author: 'A Very Long Student Name That Goes On · 3rd year',
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
