import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/services/board_filter_service.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_group_service.dart';
import 'helpers/fake_post_service.dart';

// The groups/{postId} document Create Post makes for a group post
Group groupFor(Post post) => Group(
      id: post.id,
      title: post.title,
      category: post.category,
      categoryDetail: post.categoryField,
      description: '',
      lookingFor: post.lookingFor,
      capacity: post.capacity,
      ownerId: post.authorId,
      memberIds: [post.authorId],
    );

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

// The TextFormField right under a form label like 'Title'
Finder fieldUnder(String label) => find.byWidgetPredicate(
      (w) => w is TextFormField,
      description: 'field under $label',
    );

void main() {
  group('Post model', () {
    test('fromMap fills defaults for missing and wrong fields', () {
      final post = Post.fromMap('x', {'capacity': 'five', 'tags': 'Flutter'});

      expect(post.id, 'x');
      expect(post.type, PostType.group);
      expect(post.category, 'Course Groups');
      expect(post.title, 'Untitled post');
      expect(post.capacity, 0);
      expect(post.tags, isEmpty);
      expect(post.lookingFor, isEmpty);
    });

    test('fromMap reads a whole Firestore document', () {
      final post = Post.fromMap('p9', {
        'type': 'person',
        'category': 'Erasmus',
        'categoryField': 'TU Delft',
        'categoryExtra': 'Spring 2027',
        'title': 'Looking for flatmates',
        'lookingFor': ['Flatmate', 3, ''],
        'authorId': 'uid-elif',
        'authorName': 'Elif Çamlıkaya',
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 11)),
      });

      expect(post.isGroup, isFalse);
      expect(post.categoryLine, 'Erasmus · TU Delft');
      expect(post.categoryExtraLabel, 'Term');
      expect(post.lookingFor, ['Flatmate']);
      expect(post.createdAt, DateTime(2026, 12, 11));
    });

    test('toMap and fromMap round-trip; person posts store no capacity', () {
      final post = testPost(type: PostType.person, capacity: 4);
      final copy = Post.fromMap('p1', post.toMap());

      expect(post.toMap()['capacity'], 0);
      expect(copy.title, post.title);
      expect(copy.type, PostType.person);
      expect(copy.authorId, post.authorId);
      expect(post.toMap().containsKey('createdAt'), isFalse);
    });
  });

  group('Home', () {
    testWidgets('shows the newest posts from the data source first',
        (tester) async {
      useTallScreen(tester);
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: FakePostService(posts: [
          testPost(id: 'old', title: 'Older post', createdAt: DateTime(2026, 12, 1)),
          testPost(id: 'new', title: 'Newer post', createdAt: DateTime(2026, 12, 9)),
        ]),
      );

      expect(find.text('Hi Mert, what are you looking for?'), findsOneWidget);
      final newer = tester.getTopLeft(find.text('Newer post'));
      final older = tester.getTopLeft(find.text('Older post'));
      expect(newer.dy, lessThan(older.dy));
    });

    testWidgets('shows an empty state with no posts', (tester) async {
      useTallScreen(tester);
      await pumpApp(tester, signedInUser: testUser);

      expect(find.text('No posts yet'), findsOneWidget);
    });

    testWidgets('shows an error state when posts cannot load', (tester) async {
      useTallScreen(tester);
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: FakePostService()..failLoading = true,
      );

      expect(find.text('Posts could not load'), findsOneWidget);
    });
  });

  group('Create Post', () {
    testWidgets('an empty title is caught before saving', (tester) async {
      useTallScreen(tester);
      final posts = FakePostService();
      await pumpApp(tester, signedInUser: testUser, posts: posts);

      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();
      await tapText(tester, 'Publish');

      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Course code is required'), findsOneWidget);
      expect(posts.posts, isEmpty);
    });

    testWidgets('a valid post is saved with the author and appears on Home',
        (tester) async {
      useTallScreen(tester);
      final posts = FakePostService();
      await pumpApp(tester, signedInUser: testUser, posts: posts);

      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'CS310');
      await tester.enterText(fields.at(1), 'Flutter team for CS310');
      await tapText(tester, 'Publish');

      expect(find.text('Post published'), findsOneWidget);
      expect(posts.posts.single.authorId, testUser.uid);
      expect(posts.posts.single.categoryField, 'CS310');
      expect(posts.posts.single.capacity, 5);

      await tapText(tester, 'Done');
      expect(find.text('Flutter team for CS310'), findsOneWidget);
    });

    testWidgets('a save error shows a SnackBar and keeps the form',
        (tester) async {
      useTallScreen(tester);
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: FakePostService()..failSaving = true,
      );

      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'CS310');
      await tester.enterText(fields.at(1), 'Flutter team for CS310');
      await tapText(tester, 'Publish');

      expect(find.textContaining('Could not publish'), findsOneWidget);
      expect(find.text('New Post'), findsOneWidget);
    });
  });

  group('Board', () {
    final boardPosts = [
      testPost(id: 'g', title: 'CS310 team', categoryField: 'CS310'),
      testPost(
        id: 'p',
        type: PostType.person,
        title: 'Need a PROJ201 group',
        categoryField: 'PROJ201',
      ),
      testPost(id: 'e', category: 'Erasmus', title: 'Erasmus post'),
    ];

    testWidgets('shows only its category, and search matches the course code',
        (tester) async {
      useTallScreen(tester);
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: FakePostService(posts: boardPosts),
      );

      await tapText(tester, 'Course Groups');
      expect(find.text('CS310 team'), findsOneWidget);
      expect(find.text('Need a PROJ201 group'), findsOneWidget);
      expect(find.text('Erasmus post'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'proj');
      await tester.pumpAndSettle();
      expect(find.text('CS310 team'), findsNothing);
      expect(find.text('Need a PROJ201 group'), findsOneWidget);
    });

    testWidgets('the People filter is saved and used next time',
        (tester) async {
      useTallScreen(tester);
      final filter = FakeBoardFilterService();
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: FakePostService(posts: boardPosts),
        boardFilter: filter,
      );

      await tapText(tester, 'Course Groups');
      await tapText(tester, 'People');
      expect(filter.saved, BoardFilter.people);
      expect(find.text('CS310 team'), findsNothing);
      expect(find.text('Need a PROJ201 group'), findsOneWidget);
    });

    test('BoardFilterService keeps the filter in Shared Preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final service = BoardFilterService();

      expect(await service.load(), BoardFilter.all);
      await service.save(BoardFilter.groups);
      expect(await BoardFilterService().load(), BoardFilter.groups);
    });
  });

  group('Post Detail', () {
    testWidgets('loads the post and its author', (tester) async {
      useTallScreen(tester);
      final posts = FakePostService(posts: [
        testPost(
          id: 'p',
          type: PostType.person,
          category: 'Erasmus',
          categoryField: 'TU Delft',
          title: 'Going to TU Delft',
          authorId: 'uid-elif',
          authorName: 'Elif Çamlıkaya',
        ),
      ]);
      posts.authors['uid-elif'] = const PostAuthor(
        name: 'Elif Çamlıkaya',
        year: '3rd year',
        major: 'Computer Science',
      );
      await pumpApp(tester, signedInUser: testUser, posts: posts);

      await tapText(tester, 'Going to TU Delft');
      expect(find.text('3rd year · Computer Science'), findsOneWidget);
      expect(find.text('TU Delft'), findsOneWidget);
      expect(find.text('View Profile'), findsOneWidget);
    });
    testWidgets('View Profile opens the author\'s profile', (tester) async {
      useTallScreen(tester);
      final users = FakeUserService();
      users.profiles['uid-elif'] = const AppUser(
        uid: 'uid-elif',
        email: 'elif@sabanciuniv.edu',
        name: 'Elif Çamlıkaya',
      );
      final posts = FakePostService(posts: [
        testPost(
          id: 'p',
          type: PostType.person,
          title: 'Going to TU Delft',
          authorId: 'uid-elif',
          authorName: 'Elif Çamlıkaya',
        ),
      ]);
      await pumpApp(tester, signedInUser: testUser, users: users, posts: posts);

      await tapText(tester, 'Going to TU Delft');
      await tapText(tester, 'View Profile');
      expect(find.text('Contact by e-mail'), findsOneWidget);
      expect(find.text('elif@sabanciuniv.edu'), findsOneWidget);
    });

    testWidgets('Request to Join saves a request that shows up in '
        'My Requests', (tester) async {
      useTallScreen(tester);
      final post = testPost(id: 'g1', title: 'CS310 app team needs 2 more');
      final posts = FakePostService(posts: [post]);
      final groups = FakeGroupService(groups: [groupFor(post)]);
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: posts,
        groups: groups,
      );

      await tapText(tester, 'CS310 app team needs 2 more');
      await tapText(tester, 'Request to Join');
      expect(find.text('Request to join?'), findsOneWidget);
      await tapText(tester, 'Send Request');

      // Saved as a joinRequests document, and the button shows it
      expect(groups.requests.single.groupId, 'g1');
      expect(groups.requests.single.userId, testUser.uid);
      expect(find.text('Join request sent'), findsOneWidget);
      expect(find.text('Request pending'), findsOneWidget);

      // My Groups > My Requests lists it
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapText(tester, 'My Groups');
      await tester.tap(find.widgetWithText(ElevatedButton, 'My Requests'));
      await tester.pumpAndSettle();
      expect(find.text('CS310 app team needs 2 more'), findsWidgets);
      expect(find.text('Pending'), findsOneWidget);
    });

    testWidgets('the owner of a group post gets Manage Group instead',
        (tester) async {
      useTallScreen(tester);
      final post = testPost(
        id: 'g1',
        title: 'CS310 app team needs 2 more',
        authorId: testUser.uid,
      );
      await pumpApp(
        tester,
        signedInUser: testUser,
        posts: FakePostService(posts: [post]),
        groups: FakeGroupService(groups: [groupFor(post)]),
      );

      await tapText(tester, 'CS310 app team needs 2 more');
      expect(find.text('Request to Join'), findsNothing);
      await tapText(tester, 'Manage Group');
      expect(find.text('PENDING REQUESTS (0)'), findsOneWidget);
    });
  });
}
