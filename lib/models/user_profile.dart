import 'package:cloud_firestore/cloud_firestore.dart';

// A student's profile, as shown on My Profile, Other User's Profile
// and edited on Edit Profile.
//
// Stored in Firestore as users/{uid}. fromMap and toMap convert between
// the document and this class; Firestore stores the full name as "name".
class UserProfile {
  // Firebase Auth user ID, also the document ID in users/{uid}.
  // Empty for profiles that don't come from Firestore (sample data).
  final String uid;
  final String fullName;
  final String email;
  final String year;
  final List<String> majors;
  final List<String> minors;
  final List<String> skills;

  // Groups shown under "Current groups". Not stored in users/{uid}: they
  // come from the groups collection.
  final List<GroupMembership> currentGroups;

  // Profile photo from the internet; null shows the initials instead
  final String? photoUrl;

  // When the profile was created; null until Firestore sets it
  final DateTime? createdAt;

  const UserProfile({
    this.uid = '',
    required this.fullName,
    required this.email,
    required this.year,
    required this.majors,
    required this.minors,
    required this.skills,
    this.currentGroups = const [],
    this.photoUrl,
    this.createdAt,
  });

  // Builds a profile from a users/{uid} document. Every field has a
  // default, so a missing or wrongly typed field never crashes the app.
  factory UserProfile.fromMap(String uid, Map<String, dynamic>? data) {
    final map = data ?? const <String, dynamic>{};
    final photoUrl = _readString(map['photoUrl']);
    final createdAt = map['createdAt'];

    return UserProfile(
      uid: uid,
      fullName: _readString(map['name']),
      email: _readString(map['email']),
      year: _readString(map['year']),
      majors: _readStringList(map['majors']),
      minors: _readStringList(map['minors']),
      skills: _readStringList(map['skills']),
      photoUrl: photoUrl.isEmpty ? null : photoUrl,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }

  // The fields saved in users/{uid}. uid is the document ID and
  // currentGroups come from the groups collection, so neither is saved.
  // createdAt is left out until it is known; UserService sets it with
  // the server time when the profile is created.
  Map<String, dynamic> toMap() {
    return {
      'name': fullName,
      'email': email,
      'year': year,
      'majors': majors,
      'minors': minors,
      'skills': skills,
      'photoUrl': photoUrl,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
  }

  // Returns a copy with only the given fields changed (used by Edit Profile)
  UserProfile copyWith({
    String? year,
    List<String>? majors,
    List<String>? minors,
    List<String>? skills,
    List<GroupMembership>? currentGroups,
  }) {
    return UserProfile(
      uid: uid,
      fullName: fullName,
      email: email,
      year: year ?? this.year,
      majors: majors ?? this.majors,
      minors: minors ?? this.minors,
      skills: skills ?? this.skills,
      currentGroups: currentGroups ?? this.currentGroups,
      photoUrl: photoUrl,
      createdAt: createdAt,
    );
  }

  static String _readString(Object? value) =>
      value is String ? value.trim() : '';

  // Keeps only the non-empty strings of a list; anything else gives []
  static List<String> _readStringList(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }
}

// A group the user is in, and whether they own it or are a member
class GroupMembership {
  final String groupName;
  final bool isOwner;

  const GroupMembership({required this.groupName, required this.isOwner});
}

// Options for the "Year of study" dropdown
const List<String> yearOptions = [
  'Prep',
  '1st year',
  '2nd year',
  '3rd year',
  '4th year',
  'Graduate',
];

// Sample data until profiles come from the backend
class SampleProfiles {
  static const UserProfile currentUser = UserProfile(
    fullName: 'Azra At',
    email: 'azra.at@sabanciuniv.edu',
    year: '4th year',
    majors: ['Computer Science & Eng.'],
    minors: ['Mathematics'],
    skills: ['Flutter', 'SQL', 'Python', 'NLP'],
    currentGroups: [
      GroupMembership(groupName: 'CS310 app team', isOwner: true),
      GroupMembership(groupName: 'ENS491 project team', isOwner: false),
    ],
    photoUrl:
        'https://api.dicebear.com/9.x/notionists/png?size=128&seed=sunite-1',
  );

  static const UserProfile otherUser = UserProfile(
    fullName: 'Elif Çamlıkaya',
    email: 'elif.c@sabanciuniv.edu',
    year: '3rd year',
    majors: ['Computer Science & Eng.'],
    minors: ['Business Analytics'],
    skills: ['UI design', 'Figma', 'Dart'],
    currentGroups: [
      GroupMembership(groupName: 'CS310 app team', isOwner: false),
      GroupMembership(groupName: 'SU Career Fair group', isOwner: true),
    ],
    photoUrl:
        'https://api.dicebear.com/9.x/notionists/png?size=128&seed=sunite-3',
  );
}
