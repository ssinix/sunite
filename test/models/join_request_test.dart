import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/join_request.dart';

void main() {
  group('JoinRequest', () {
    test('idFor gives one ID per user and group', () {
      expect(JoinRequest.idFor('cs310-team', 'uid-ece'), 'cs310-team_uid-ece');
    });

    test('fromMap reads every field', () {
      // Arrange
      final data = {
        'groupId': 'cs310-team',
        'userId': 'uid-ece',
        'ownerId': 'uid-azra',
        'status': 'declined',
      };

      // Act
      final request = JoinRequest.fromMap('cs310-team_uid-ece', data);

      // Assert
      expect(request.id, 'cs310-team_uid-ece');
      expect(request.groupId, 'cs310-team');
      expect(request.userId, 'uid-ece');
      expect(request.ownerId, 'uid-azra');
      expect(request.status, RequestStatus.declined);
      expect(request.group, isNull);
    });

    test('a missing or unknown status counts as pending', () {
      final missing = JoinRequest.fromMap('a', {});
      final unknown = JoinRequest.fromMap('b', {'status': 'maybe'});

      expect(missing.status, RequestStatus.pending);
      expect(unknown.status, RequestStatus.pending);
      expect(missing.groupId, '');
    });

    test('toMap saves the status by name, and fromMap reads it back', () {
      const request = JoinRequest(
        id: 'cs310-team_uid-can',
        groupId: 'cs310-team',
        userId: 'uid-can',
        ownerId: 'uid-azra',
        status: RequestStatus.accepted,
      );

      final data = request.toMap();
      final copy = JoinRequest.fromMap(request.id, data);

      expect(data['status'], 'accepted');
      expect(data.containsKey('id'), isFalse);
      expect(copy.status, RequestStatus.accepted);
      expect(copy.userId, 'uid-can');
    });
  });
}
