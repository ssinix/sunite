import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/post.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_post_service.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

// Signs in as testUser and opens Profile > My Posts
Future<void> openMyPosts(WidgetTester tester, FakePostService posts) async {
  tester.view.physicalSize = const Size(1800, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await pumpApp(tester, signedInUser: testUser, posts: posts);
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Profile'),
    ),
  );
  await tester.pumpAndSettle();
  await tapText(tester, 'My Posts');
}

Post myPost({
  String id = 'mine',
  String title = 'My study group',
  PostType type = PostType.group,
  int capacity = 5,
}) {
  return testPost(
    id: id,
    title: title,
    type: type,
    capacity: capacity,
    authorId: testUser.uid,
    authorName: testUser.name,
  );
}

void main() {
  testWidgets('shows only my own posts', (tester) async {
    await openMyPosts(
      tester,
      FakePostService(posts: [myPost(), testPost(title: 'Not mine')]),
    );

    expect(find.text('1 post'), findsOneWidget);
    expect(find.text('My study group'), findsOneWidget);
    expect(find.text('Not mine'), findsNothing);
  });

  testWidgets('shows an empty message without posts', (tester) async {
    await openMyPosts(tester, FakePostService());

    expect(find.text('You have not created any posts yet.'), findsOneWidget);
  });

  testWidgets('shows an error, and Try again loads the posts', (tester) async {
    final posts = FakePostService(posts: [myPost()])..failLoading = true;
    await openMyPosts(tester, posts);
    expect(find.text('Posts could not load'), findsOneWidget);

    posts.failLoading = false;
    await tapText(tester, 'Try again');
    expect(find.text('My study group'), findsOneWidget);
  });

  testWidgets('Edit opens the filled form and saves the changes',
      (tester) async {
    final original = myPost();
    final posts = FakePostService(posts: [original]);
    await openMyPosts(tester, posts);

    await tapText(tester, 'Edit');
    expect(find.text('Edit Post'), findsOneWidget);
    expect(find.text('Post type'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'CS310'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'My study group'),
      'Renamed group',
    );
    await tapText(tester, 'Save changes');

    expect(find.text('Post updated'), findsOneWidget);
    expect(find.text('Renamed group'), findsOneWidget);
    final saved = posts.posts.single;
    expect(saved.id, original.id);
    expect(saved.authorId, testUser.uid);
    expect(saved.createdAt, original.createdAt);
    expect(saved.lookingFor, original.lookingFor);
  });

  testWidgets('capacity cannot go below the members in the group',
      (tester) async {
    final posts = FakePostService(posts: [myPost()])..members = 4;
    await openMyPosts(tester, posts);
    await tapText(tester, 'Edit');

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pumpAndSettle();
    }
    await tapText(tester, 'Save changes');

    expect(posts.posts.single.capacity, 4);
  });

  testWidgets('Delete asks first, then removes the post', (tester) async {
    final posts = FakePostService(posts: [myPost()]);
    await openMyPosts(tester, posts);

    await tapText(tester, 'Delete');
    await tapText(tester, 'Cancel');
    expect(posts.posts, hasLength(1));

    await tapText(tester, 'Delete');
    await tapText(tester, 'Delete');
    expect(posts.posts, isEmpty);
    expect(find.text('Post deleted'), findsOneWidget);
    expect(find.text('You have not created any posts yet.'), findsOneWidget);
  });

  testWidgets('a failed delete keeps the post and says so', (tester) async {
    final posts = FakePostService(posts: [myPost()])..failSaving = true;
    await openMyPosts(tester, posts);

    await tapText(tester, 'Delete');
    await tapText(tester, 'Delete');

    expect(find.textContaining('Could not delete your post'), findsOneWidget);
    expect(find.text('My study group'), findsOneWidget);
  });
}
