import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/group_exception.dart';
import 'package:sunite/providers/group_provider.dart';

import '../helpers/fake_group_service.dart';

// Lets the fake streams deliver their lists
Future<void> waitForStreams() => Future<void>.delayed(Duration.zero);

void main() {
  group('GroupProvider', () {
    late FakeGroupService service;
    late GroupProvider provider;

    setUp(() {
      service = FakeGroupService.withSampleData();
      provider = GroupProvider(service);
    });

    tearDown(() => provider.dispose());

    test('loads the signed-in user\'s groups and splits them', () async {
      // Act
      provider.setUser(azra);

      // Assert: loading until the streams send their first lists
      expect(provider.isLoading, isTrue);
      await waitForStreams();
      expect(provider.isLoading, isFalse);
      expect(provider.ownedGroups.map((group) => group.id), [
        'cs310-team',
        'food-waste-app',
        'career-fair',
      ]);
      expect(provider.joinedGroups.map((group) => group.id), ['ens491-team']);
    });

    test('counts pending requests and finds the user\'s own', () async {
      provider.setUser(azra);
      await waitForStreams();

      expect(provider.pendingCountFor('cs310-team'), 2);
      expect(provider.myRequests, hasLength(2));
      expect(provider.hasPendingRequest('cs412-study'), isTrue);
      // Declined, so not pending
      expect(provider.hasPendingRequest('bologna-erasmus'), isFalse);
    });

    test('an accepted request leaves My Requests', () async {
      // Arrange: Can accepts Azra's request to the CS412 group
      provider.setUser(azra);
      await waitForStreams();
      final request = provider.myRequests.first;

      // Act
      await service.acceptRequest(request);
      await waitForStreams();

      // Assert
      expect(provider.myRequests, hasLength(1));
      expect(
        provider.joinedGroups.map((group) => group.id),
        contains('cs412-study'),
      );
    });

    test('a failed load shows an error, and retry loads again', () async {
      service.failReads = true;
      provider.setUser(azra);
      await waitForStreams();
      expect(provider.error, isNotNull);

      service.failReads = false;
      provider.retry();
      await waitForStreams();

      expect(provider.error, isNull);
      expect(provider.ownedGroups, hasLength(3));
    });

    test('a failed action throws a GroupException with a message', () async {
      provider.setUser(azra);
      await waitForStreams();
      service.failWrites = true;

      expect(
        () => provider.removeRequest(provider.myRequests.first),
        throwsA(
          isA<GroupException>().having(
            (error) => error.message,
            'message',
            'Could not remove the request. Please try again.',
          ),
        ),
      );
    });

    test('signing out clears the lists', () async {
      provider.setUser(azra);
      await waitForStreams();

      provider.setUser(null);

      expect(provider.ownedGroups, isEmpty);
      expect(provider.myRequests, isEmpty);
    });
  });
}
