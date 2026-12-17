import 'package:sunite/models/user_profile.dart';

// Sample profiles used by the sample users (lib/data/sample_users.dart).
// The profile screens read users/{uid} from Firestore instead; delete
// this file together with the sample users once group members' names
// come from Firestore.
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
