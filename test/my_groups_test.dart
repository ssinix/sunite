import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/screens/home/create_post.dart';
import 'package:sunite/screens/my_groups/my_groups_screen.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_group_service.dart';
import 'helpers/fake_post_service.dart';

// Use a tall phone-sized screen so whole screens are built
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// Opens My Groups on its own, signed in as azra. Uses the sample groups
// unless a service is given. Members' names come from their users/{uid}
// profiles, through ProfileProvider.
Future<void> pumpMyGroups(
  WidgetTester tester, {
  VoidCallback? onBrowseBoards,
  FakeGroupService? service,
  FakePostService? posts,
}) async {
  useTallScreen(tester);
  final users = FakeUserService();
  for (final user in sampleMembers) {
    users.profiles[user.uid] = user;
  }
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              GroupProvider(service ?? FakeGroupService.withSampleData())
                ..setUser(azra),
        ),
        ChangeNotifierProvider(create: (_) => ProfileProvider(users)),
        // Profiles opened from a group show the person's post count
        ChangeNotifierProvider(
          create: (_) => PostProvider(
            posts ?? FakePostService(),
            FakeBoardFilterService(),
          ),
        ),
      ],
      child: MaterialApp(
        home: MyGroupsScreen(onBrowseBoards: onBrowseBoards ?? () {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

// Switches the Owned / Joined / My Requests toggle
Future<void> selectTab(WidgetTester tester, String tab) async {
  await tester.tap(find.widgetWithText(ElevatedButton, tab));
  await tester.pumpAndSettle();
}

// Waits until the SnackBar is gone, so it doesn't cover bottom buttons
Future<void> waitForSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  group('My Groups', () {
    testWidgets('toggle switches between the three lists', (tester) async {
      await pumpMyGroups(tester);

      expect(find.text('CS310 app team'), findsOneWidget);
      expect(find.text('2 pending'), findsNWidgets(2));

      await selectTab(tester, 'Joined');
      expect(find.text('ENS491 project team'), findsOneWidget);
      expect(find.text('CS310 app team'), findsNothing);

      await selectTab(tester, 'My Requests');
      expect(find.text('CS412 study group'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
    });

    testWidgets('removing every request shows the empty state, '
        'and Browse boards asks to open Home', (tester) async {
      var browsed = false;
      await pumpMyGroups(tester, onBrowseBoards: () => browsed = true);
      await selectTab(tester, 'My Requests');

      await tapText(tester, 'Cancel request');
      expect(find.text('CS412 study group'), findsNothing);
      expect(find.text('Request cancelled'), findsOneWidget);

      await tapText(tester, 'Remove');
      expect(find.text('No requests yet'), findsOneWidget);

      await tapText(tester, 'Browse boards');
      expect(browsed, isTrue);
    });

    testWidgets('a new account sees the empty states', (tester) async {
      await pumpMyGroups(tester, service: FakeGroupService());

      expect(find.text('No groups yet'), findsOneWidget);
      await selectTab(tester, 'Joined');
      expect(find.text('No joined groups yet'), findsOneWidget);
    });

    testWidgets('a failed load shows an error, and Try again reloads',
        (tester) async {
      final service = FakeGroupService.withSampleData()..failReads = true;
      await pumpMyGroups(tester, service: service);
      expect(find.text('Could not load your groups'), findsOneWidget);

      service.failReads = false;
      await tapText(tester, 'Try again');

      expect(find.text('CS310 app team'), findsOneWidget);
    });

    testWidgets('a failed action keeps the card and explains why',
        (tester) async {
      final service = FakeGroupService.withSampleData();
      await pumpMyGroups(tester, service: service);
      await selectTab(tester, 'My Requests');

      service.failWrites = true;
      await tapText(tester, 'Cancel request');

      expect(
        find.text('Could not remove the request. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('CS412 study group'), findsOneWidget);
    });
  });

  group('Manage Group', () {
    testWidgets('accepting a request updates Manage Group and My Groups',
        (tester) async {
      await pumpMyGroups(tester);
      await tapText(tester, 'CS310 app team');
      expect(find.text('3/5'), findsOneWidget);
      expect(find.text('PENDING REQUESTS (2)'), findsOneWidget);

      await tapText(tester, 'Accept');
      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('PENDING REQUESTS (1)'), findsOneWidget);
      expect(find.text('MEMBERS (4)'), findsOneWidget);

      // Back on My Groups, the card shows the new numbers
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('1 pending'), findsOneWidget);
    });

    testWidgets('Accept is disabled once the group is full', (tester) async {
      await pumpMyGroups(tester);
      await tapText(tester, 'Campus food-waste app');

      await tapText(tester, 'Accept');
      expect(find.text('3/3'), findsOneWidget);
      expect(find.textContaining('The group is full'), findsOneWidget);

      final accept = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Accept'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(accept.onPressed, isNull);
    });

    testWidgets('Delete Group asks first, then removes the group',
        (tester) async {
      await pumpMyGroups(tester);
      await tapText(tester, 'CS310 app team');

      // Cancel keeps the group
      await tapText(tester, 'Delete Group');
      expect(find.text('Delete this group?'), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.text('Manage Group'), findsOneWidget);

      // Delete goes back to My Groups without the group
      await tapText(tester, 'Delete Group');
      await tapText(tester, 'Delete');
      expect(find.text('Manage Group'), findsNothing);
      expect(find.text('CS310 app team'), findsNothing);
      expect(find.text('"CS310 app team" was deleted'), findsOneWidget);
    });

    testWidgets('Edit Post opens the group\'s post in the form',
        (tester) async {
      // The post has the same ID as its group
      final posts = FakePostService(
        posts: [
          testPost(id: 'another-post', title: 'Another post'),
          testPost(id: 'cs310-team', title: 'CS310 app team'),
        ],
      );
      await pumpMyGroups(tester, posts: posts);
      await tapText(tester, 'CS310 app team');
      await tapText(tester, 'Edit Post');

      expect(find.byType(CreatePostScreen), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'CS310 app team'),
        findsOneWidget,
      );
    });

    testWidgets('Edit Post explains why the post can\'t be opened',
        (tester) async {
      final posts = FakePostService();
      await pumpMyGroups(tester, posts: posts);
      await tapText(tester, 'CS310 app team');

      await tapText(tester, 'Edit Post');
      expect(
        find.text('This group\'s post no longer exists'),
        findsOneWidget,
      );
      expect(find.byType(CreatePostScreen), findsNothing);

      // A load error; tapping again also shows that it can be retried
      posts.failLoading = true;
      await tapText(tester, 'Edit Post');
      expect(find.textContaining('Could not load the post'), findsOneWidget);
      expect(find.text('Manage Group'), findsOneWidget);
    });

    testWidgets('requesters and members are shown with their real names',
        (tester) async {
      await pumpMyGroups(tester);
      await tapText(tester, 'CS310 app team');

      // Pending requests and members, from users/{uid}
      expect(find.text('Ece Ulutaş'), findsOneWidget);
      expect(find.text('Can Yılmaz'), findsOneWidget);
      expect(find.text('Mert Ali İlter'), findsOneWidget);
      expect(find.text('Elif Çamlıkaya'), findsOneWidget);
      expect(find.text('SUnite student'), findsNothing);

      // The SnackBar names the person who was accepted
      final canCard = find.ancestor(
        of: find.text('Can Yılmaz'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(of: canCard, matching: find.text('Accept')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Can Yılmaz joined the group'), findsOneWidget);
    });
  });

  group('Group Detail', () {
    testWidgets('shows the owner\'s real name and opens their profile',
        (tester) async {
      await pumpMyGroups(tester);
      await selectTab(tester, 'Joined');
      await tapText(tester, 'ENS491 project team');
      expect(find.text('Mert Ali İlter'), findsOneWidget);

      await tapText(tester, 'Mert Ali İlter');
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('mert@sabanciuniv.edu'), findsOneWidget);
    });

    testWidgets('leaving a group and asking to join again moves it to '
        'My Requests', (tester) async {
      await pumpMyGroups(tester);
      await selectTab(tester, 'Joined');
      await tapText(tester, 'ENS491 project team');
      expect(find.text('3/4 members'), findsOneWidget);

      await tapText(tester, 'Leave Group');
      expect(find.text('Leave this group?'), findsOneWidget);
      await tapText(tester, 'Leave');
      expect(find.text('2/4 members'), findsOneWidget);
      await waitForSnackBar(tester);

      await tapText(tester, 'Request to Join');
      expect(find.text('Request to join?'), findsOneWidget);
      await tapText(tester, 'Send Request');
      expect(find.text('Request pending'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('No joined groups yet'), findsOneWidget);

      await selectTab(tester, 'My Requests');
      expect(find.text('ENS491 project team'), findsOneWidget);
      expect(find.text('Pending'), findsNWidgets(2));
    });

    testWidgets('shows the pending and full states', (tester) async {
      await pumpMyGroups(tester);
      await selectTab(tester, 'My Requests');

      await tapText(tester, 'CS412 study group');
      expect(find.text('Request pending'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapText(tester, 'Going to Bologna in Fall 2027');
      expect(find.text('Group full'), findsOneWidget);
    });
  });
}
