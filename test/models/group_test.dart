import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/group.dart';

void main() {
  group('Group.fromMap', () {
    test('reads every field of a groups document', () {
      // Arrange
      final data = {
        'title': 'CS310 app team',
        'category': 'Course Groups',
        'categoryDetail': 'CS310',
        'description': 'We meet on Tuesdays.',
        'lookingFor': ['Flutter', 'Firebase'],
        'capacity': 5,
        'ownerId': 'uid-azra',
        'memberIds': ['uid-azra', 'uid-mert'],
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 14)),
      };

      // Act
      final group = Group.fromMap('cs310-team', data);

      // Assert
      expect(group.id, 'cs310-team');
      expect(group.title, 'CS310 app team');
      expect(group.categoryLine, 'Course Groups · CS310');
      expect(group.description, 'We meet on Tuesdays.');
      expect(group.lookingFor, ['Flutter', 'Firebase']);
      expect(group.capacity, 5);
      expect(group.ownerId, 'uid-azra');
      expect(group.memberIds, ['uid-azra', 'uid-mert']);
      expect(group.createdAt, DateTime(2026, 12, 14));
    });

    test('an empty document gets safe defaults instead of crashing', () {
      final group = Group.fromMap('empty', {});

      expect(group.title, '');
      expect(group.lookingFor, isEmpty);
      expect(group.capacity, 0);
      expect(group.memberIds, isEmpty);
      expect(group.createdAt, isNull);
    });

    test('fields of the wrong type get safe defaults', () {
      final group = Group.fromMap('wrong-types', {
        'title': 42,
        'capacity': 'five',
        'memberIds': 'uid-azra',
        'lookingFor': ['Flutter', 7, null],
      });

      expect(group.title, '');
      expect(group.capacity, 0);
      expect(group.memberIds, isEmpty);
      expect(group.lookingFor, ['Flutter']);
    });
  });

  group('Group.toMap', () {
    test('saves capacity and member IDs, but not the ID', () {
      const group = Group(
        id: 'cs310-team',
        title: 'CS310 app team',
        category: 'Course Groups',
        capacity: 5,
        ownerId: 'uid-azra',
        memberIds: ['uid-azra'],
      );

      final data = group.toMap();

      expect(data['capacity'], 5);
      expect(data['memberIds'], ['uid-azra']);
      expect(data.containsKey('id'), isFalse);
    });

    test('fromMap(toMap()) gives back the same group', () {
      final original = Group(
        id: 'food-waste-app',
        title: 'Campus food-waste app',
        category: 'Startups & Projects',
        description: 'Leftover food at a discount.',
        lookingFor: const ['Backend'],
        capacity: 3,
        ownerId: 'uid-azra',
        memberIds: const ['uid-azra', 'uid-can'],
        createdAt: DateTime(2026, 12, 1),
      );

      final copy = Group.fromMap(original.id, original.toMap());

      expect(copy.title, original.title);
      expect(copy.categoryLine, original.categoryLine);
      expect(copy.description, original.description);
      expect(copy.lookingFor, original.lookingFor);
      expect(copy.capacity, original.capacity);
      expect(copy.ownerId, original.ownerId);
      expect(copy.memberIds, original.memberIds);
      expect(copy.createdAt, original.createdAt);
    });
  });

  group('Group helpers', () {
    const group = Group(
      id: 'g',
      title: 'Bologna flatmates',
      category: 'Erasmus',
      capacity: 2,
      ownerId: 'uid-elif',
      memberIds: ['uid-elif', 'uid-ece'],
    );

    test('compare users by ID', () {
      expect(group.isOwnedBy('uid-elif'), isTrue);
      expect(group.isOwnedBy('uid-ece'), isFalse);
      expect(group.hasMember('uid-ece'), isTrue);
      expect(group.hasMember('uid-azra'), isFalse);
    });

    test('a group with as many members as its capacity is full', () {
      expect(group.memberCount, 2);
      expect(group.isFull, isTrue);
    });
  });
}
