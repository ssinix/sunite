import 'package:sunite/models/group.dart';
import 'package:sunite/models/join_request.dart';
import 'package:sunite/models/user_profile.dart';

// Sample groups and join requests. Users are referred to by ID, the
// same way the groups and joinRequests documents do.

// The user the sample data is seen from
const currentUserId = 'uid-azra';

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
  photoUrl: 'https://api.dicebear.com/9.x/notionists/png?size=128&seed=sunite-2',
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
  photoUrl: 'https://api.dicebear.com/9.x/notionists/png?size=128&seed=sunite-4',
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

class SampleGroups {
  static const List<Group> groups = [
    // Owned by Azra
    Group(
      id: 'cs310-team',
      title: 'CS310 app team',
      category: 'Course Groups',
      categoryDetail: 'CS310',
      description: 'Building SUnite for the CS310 project. We meet on '
          'Tuesdays after class and need people who know Flutter.',
      lookingFor: ['Flutter'],
      capacity: 5,
      ownerId: 'uid-azra',
      memberIds: ['uid-azra', 'uid-mert', 'uid-elif'],
    ),
    Group(
      id: 'food-waste-app',
      title: 'Campus food-waste app',
      category: 'Startups & Projects',
      description: 'An app that lists leftover food from campus cafes '
          'at a discount. Looking for a backend developer and someone '
          'for marketing.',
      lookingFor: ['Backend', 'Marketing'],
      capacity: 3,
      ownerId: 'uid-azra',
      memberIds: ['uid-azra', 'uid-can'],
    ),
    Group(
      id: 'career-fair',
      title: 'Going to the SU Career Fair together',
      category: 'Events',
      categoryDetail: '14 Dec',
      description: 'Visiting the career fair as a group and preparing '
          'our CVs together the week before.',
      lookingFor: ['Any major'],
      capacity: 6,
      ownerId: 'uid-azra',
      memberIds: ['uid-azra', 'uid-mert', 'uid-ece', 'uid-elif'],
    ),

    // Azra is a member
    Group(
      id: 'ens491-team',
      title: 'ENS491 project team',
      category: 'Course Groups',
      categoryDetail: 'ENS491',
      description: 'Graduation project on recommending study groups '
          'with machine learning.',
      lookingFor: ['Backend', 'ML'],
      capacity: 4,
      ownerId: 'uid-mert',
      memberIds: ['uid-mert', 'uid-azra', 'uid-ece'],
    ),

    // Azra asked to join
    Group(
      id: 'cs412-study',
      title: 'CS412 study group',
      category: 'Course Groups',
      categoryDetail: 'CS412',
      description: 'Weekly study sessions in the library before '
          'the CS412 midterm and final.',
      lookingFor: ['Python', 'ML'],
      capacity: 4,
      ownerId: 'uid-can',
      memberIds: ['uid-can', 'uid-ece'],
    ),
    Group(
      id: 'bologna-erasmus',
      title: 'Going to Bologna in Fall 2027',
      category: 'Erasmus',
      categoryDetail: 'Bologna',
      description: 'Looking for a flatmate near the university for '
          'the Fall 2027 semester.',
      lookingFor: ['Flatmate'],
      capacity: 3,
      ownerId: 'uid-elif',
      memberIds: ['uid-elif', 'uid-ece', 'uid-mert'],
    ),
  ];

  // IDs follow JoinRequest.idFor: '<groupId>_<userId>'
  static const List<JoinRequest> requests = [
    // To Azra's groups
    JoinRequest(
      id: 'cs310-team_uid-ece',
      groupId: 'cs310-team',
      userId: 'uid-ece',
      ownerId: 'uid-azra',
      status: RequestStatus.pending,
    ),
    JoinRequest(
      id: 'cs310-team_uid-can',
      groupId: 'cs310-team',
      userId: 'uid-can',
      ownerId: 'uid-azra',
      status: RequestStatus.pending,
    ),
    // More requests than open spots: accepting one fills the group
    JoinRequest(
      id: 'food-waste-app_uid-mert',
      groupId: 'food-waste-app',
      userId: 'uid-mert',
      ownerId: 'uid-azra',
      status: RequestStatus.pending,
    ),
    JoinRequest(
      id: 'food-waste-app_uid-ece',
      groupId: 'food-waste-app',
      userId: 'uid-ece',
      ownerId: 'uid-azra',
      status: RequestStatus.pending,
    ),

    // Sent by Azra
    JoinRequest(
      id: 'cs412-study_uid-azra',
      groupId: 'cs412-study',
      userId: 'uid-azra',
      ownerId: 'uid-can',
      status: RequestStatus.pending,
    ),
    JoinRequest(
      id: 'bologna-erasmus_uid-azra',
      groupId: 'bologna-erasmus',
      userId: 'uid-azra',
      ownerId: 'uid-elif',
      status: RequestStatus.declined,
    ),
  ];
}
