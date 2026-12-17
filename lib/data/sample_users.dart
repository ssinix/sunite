import 'package:sunite/data/sample_profiles.dart';
import 'package:sunite/models/user_profile.dart';

// Sample profiles for the user IDs in groups and join requests, shown as
// member and requester names. An unknown ID gets a general profile.

const Map<String, UserProfile> _users = {
  'uid-azra': SampleProfiles.currentUser,
  'uid-elif': SampleProfiles.otherUser,
  'uid-mert': _mert,
  'uid-ece': _ece,
  'uid-can': _can,
};

const _unknownUser = UserProfile(
  fullName: 'SUnite student',
  email: '',
  year: '',
  majors: [],
  minors: [],
  skills: [],
  currentGroups: [],
);

// The profile of the user with this ID
UserProfile sampleUser(String id) => _users[id] ?? _unknownUser;

const _mert = UserProfile(
  fullName: 'Mert Ali İlter',
  email: 'mert.ilter@sabanciuniv.edu',
  year: '2nd year',
  majors: ['Computer Science & Eng.'],
  minors: [],
  skills: ['Backend', 'Firebase'],
  currentGroups: [
    GroupMembership(groupName: 'ENS491 project team', isOwner: true),
    GroupMembership(groupName: 'CS310 app team', isOwner: false),
  ],
  photoUrl:
      'https://api.dicebear.com/9.x/notionists/png?size=128&seed=sunite-2',
);

const _ece = UserProfile(
  fullName: 'Ece Ulutaş',
  email: 'ece.ulutas@sabanciuniv.edu',
  year: '3rd year',
  majors: ['Computer Science & Eng.'],
  minors: [],
  skills: ['Flutter', 'UI design'],
  currentGroups: [
    GroupMembership(groupName: 'ENS491 project team', isOwner: false),
    GroupMembership(groupName: 'CS412 study group', isOwner: false),
  ],
  photoUrl:
      'https://api.dicebear.com/9.x/notionists/png?size=128&seed=sunite-4',
);

// No photo: shows initials
const _can = UserProfile(
  fullName: 'Can Yılmaz',
  email: 'can.yilmaz@sabanciuniv.edu',
  year: '2nd year',
  majors: ['Electronics Eng.'],
  minors: [],
  skills: ['Firebase'],
  currentGroups: [
    GroupMembership(groupName: 'CS412 study group', isOwner: true),
    GroupMembership(groupName: 'Campus food-waste app', isOwner: false),
  ],
);
