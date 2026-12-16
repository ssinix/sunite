import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/user_profile.dart';

void main() {
  test('a groups document becomes a membership for the user', () {
    final owned = GroupMembership.fromGroup('azra', 'g1', {
      'title': ' CS310 app team ',
      'ownerId': 'azra',
      'memberIds': ['azra', 'elif'],
    });
    expect(owned.groupId, 'g1');
    expect(owned.groupName, 'CS310 app team');
    expect(owned.isOwner, isTrue);

    final joined = GroupMembership.fromGroup('elif', 'g1', {
      'title': 'CS310 app team',
      'ownerId': 'azra',
    });
    expect(joined.isOwner, isFalse);
  });

  test('a group without a title still gets a name', () {
    final group = GroupMembership.fromGroup('azra', 'g2', {'title': 42});
    expect(group.groupName, 'Untitled group');
  });
}
