import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/models/user_profile.dart';

void main() {
  group('UserProfile.fromMap', () {
    test('reads every field of a users/{uid} document', () {
      final created = DateTime(2026, 12, 11, 10, 30);
      final profile = UserProfile.fromMap('uid-1', {
        'name': 'Ece Ulutaş',
        'email': 'ece.ulutas@sabanciuniv.edu',
        'year': '3rd year',
        'majors': ['Computer Science & Eng.'],
        'minors': ['Mathematics'],
        'skills': ['Flutter', 'UI design'],
        'photoUrl': 'https://example.com/ece.png',
        'createdAt': Timestamp.fromDate(created),
      });

      expect(profile.uid, 'uid-1');
      expect(profile.fullName, 'Ece Ulutaş');
      expect(profile.email, 'ece.ulutas@sabanciuniv.edu');
      expect(profile.year, '3rd year');
      expect(profile.majors, ['Computer Science & Eng.']);
      expect(profile.minors, ['Mathematics']);
      expect(profile.skills, ['Flutter', 'UI design']);
      expect(profile.photoUrl, 'https://example.com/ece.png');
      expect(profile.createdAt, created);
      expect(profile.currentGroups, isEmpty);
    });

    test('uses safe defaults for a missing document', () {
      final profile = UserProfile.fromMap('uid-2', null);

      expect(profile.uid, 'uid-2');
      expect(profile.fullName, '');
      expect(profile.year, '');
      expect(profile.majors, isEmpty);
      expect(profile.photoUrl, isNull);
      expect(profile.createdAt, isNull);
    });

    test('ignores fields with the wrong type', () {
      final profile = UserProfile.fromMap('uid-3', {
        'name': 42,
        'majors': 'Computer Science',
        'skills': ['Flutter', 7, '', '  Dart  '],
        'photoUrl': '',
        'createdAt': 'yesterday',
      });

      expect(profile.fullName, '');
      expect(profile.majors, isEmpty);
      expect(profile.skills, ['Flutter', 'Dart']);
      expect(profile.photoUrl, isNull);
      expect(profile.createdAt, isNull);
    });
  });

  group('UserProfile.toMap', () {
    test('saves the Firestore fields and reads back the same profile', () {
      const profile = UserProfile(
        uid: 'uid-1',
        fullName: 'Ece Ulutaş',
        email: 'ece.ulutas@sabanciuniv.edu',
        year: '3rd year',
        majors: ['Computer Science & Eng.'],
        minors: [],
        skills: ['Flutter'],
        currentGroups: [
          GroupMembership(groupName: 'CS310 app team', isOwner: true),
        ],
      );

      final map = profile.toMap();
      expect(map.keys, containsAll(['name', 'email', 'year', 'majors']));
      expect(map.containsKey('uid'), isFalse);
      expect(map.containsKey('currentGroups'), isFalse);
      expect(map.containsKey('createdAt'), isFalse);

      final copy = UserProfile.fromMap('uid-1', map);
      expect(copy.fullName, profile.fullName);
      expect(copy.year, profile.year);
      expect(copy.skills, profile.skills);
    });
  });
}
