import 'dart:async';

import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/group_exception.dart';
import 'package:sunite/models/join_request.dart';
import 'package:sunite/services/group_service.dart';

// Fake groups and joinRequests collections for tests, kept in memory.
// After every change the watch streams send the new lists, like
// Firestore snapshots.
class FakeGroupService implements GroupService {
  FakeGroupService({
    List<Group> groups = const [],
    List<JoinRequest> requests = const [],
  }) : groups = [...groups],
       requests = [...requests];

  // Starts with the sample groups below, seen by [azra]
  FakeGroupService.withSampleData()
    : this(groups: SampleGroups.groups, requests: SampleGroups.requests);

  final List<Group> groups;
  final List<JoinRequest> requests;

  // true: the watch streams fail, like Firestore without permission
  bool failReads = false;

  // true: every write fails, like Firestore without a connection
  bool failWrites = false;

  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Group>> watchMyGroups(String userId) {
    return _watch(
      () => [
        for (final group in groups)
          if (group.hasMember(userId)) group,
      ],
    );
  }

  @override
  Stream<Group?> watchGroup(String groupId) => _watch(() => _group(groupId));

  @override
  Future<Group?> getGroup(String groupId) async => _group(groupId);

  @override
  Future<void> createGroup(Group group) {
    return _write(() => groups.add(group.copyWith(memberIds: [group.ownerId])));
  }

  @override
  Future<void> removeMember(Group group, String userId) {
    return _write(() {
      final current = _group(group.id)!;
      _replaceGroup(
        current.copyWith(
          memberIds: [
            for (final id in current.memberIds)
              if (id != userId) id,
          ],
        ),
      );
      final requestId = JoinRequest.idFor(group.id, userId);
      requests.removeWhere((request) => request.id == requestId);
    });
  }

  @override
  Future<void> deleteGroup(Group group) {
    return _write(() {
      groups.removeWhere((g) => g.id == group.id);
      requests.removeWhere((request) => request.groupId == group.id);
    });
  }

  @override
  Stream<List<JoinRequest>> watchSentRequests(String userId) {
    return _watch(
      () => [
        for (final request in requests)
          if (request.userId == userId) request,
      ],
    );
  }

  @override
  Stream<List<JoinRequest>> watchIncomingRequests(String ownerId) {
    return _watch(
      () => [
        for (final request in requests)
          if (request.ownerId == ownerId &&
              request.status == RequestStatus.pending)
            request,
      ],
    );
  }

  @override
  Future<void> sendJoinRequest(Group group, String userId) {
    final request = JoinRequest(
      id: JoinRequest.idFor(group.id, userId),
      groupId: group.id,
      userId: userId,
      ownerId: group.ownerId,
      status: RequestStatus.pending,
    );
    return _write(() {
      requests.removeWhere((r) => r.id == request.id);
      requests.add(request);
    });
  }

  @override
  Future<void> deleteRequest(JoinRequest request) {
    return _write(() => requests.removeWhere((r) => r.id == request.id));
  }

  // Same checks as the transaction in GroupService
  @override
  Future<void> acceptRequest(JoinRequest request) async {
    final group = _group(request.groupId);
    if (group == null) {
      throw const GroupException('This group no longer exists.');
    }
    if (group.isFull) {
      throw const GroupException('This group is already full.');
    }
    await _write(() {
      _replaceGroup(
        group.copyWith(memberIds: [...group.memberIds, request.userId]),
      );
      _replaceRequest(request.copyWith(status: RequestStatus.accepted));
    });
  }

  @override
  Future<void> declineRequest(JoinRequest request) {
    return _write(
      () => _replaceRequest(request.copyWith(status: RequestStatus.declined)),
    );
  }

  // Sends the current value, then a new one after every change
  Stream<T> _watch<T>(T Function() read) async* {
    if (failReads) throw Exception('permission-denied');
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  Future<void> _write(void Function() change) async {
    if (failWrites) throw Exception('unavailable');
    change();
    _changes.add(null);
  }

  Group? _group(String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  void _replaceGroup(Group updated) {
    final index = groups.indexWhere((g) => g.id == updated.id);
    if (index != -1) groups[index] = updated;
  }

  void _replaceRequest(JoinRequest updated) {
    final index = requests.indexWhere((r) => r.id == updated.id);
    if (index != -1) requests[index] = updated;
  }
}

// The user the sample groups are seen from
const azra = AppUser(
  uid: 'uid-azra',
  email: 'azra@sabanciuniv.edu',
  name: 'Azra',
);

// The users/{uid} profiles of everyone in the sample groups, so Group
// Detail and Manage Group can show real names
const sampleMembers = [
  azra,
  AppUser(
    uid: 'uid-mert',
    email: 'mert@sabanciuniv.edu',
    name: 'Mert Ali İlter',
  ),
  AppUser(
    uid: 'uid-elif',
    email: 'elif@sabanciuniv.edu',
    name: 'Elif Çamlıkaya',
  ),
  AppUser(
    uid: 'uid-ece',
    email: 'ece@sabanciuniv.edu',
    name: 'Ece Ulutaş',
  ),
  AppUser(
    uid: 'uid-can',
    email: 'can@sabanciuniv.edu',
    name: 'Can Yılmaz',
  ),
];

// Sample groups and join requests. Users are referred to by ID, the
// same way the groups and joinRequests documents do.
class SampleGroups {
  static const List<Group> groups = [
    // Owned by Azra
    Group(
      id: 'cs310-team',
      title: 'CS310 app team',
      category: 'Course Groups',
      categoryDetail: 'CS310',
      description:
          'Building SUnite for the CS310 project. We meet on '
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
      description:
          'An app that lists leftover food from campus cafes '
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
      description:
          'Visiting the career fair as a group and preparing '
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
      description:
          'Graduation project on recommending study groups '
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
      description:
          'Weekly study sessions in the library before '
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
      description:
          'Looking for a flatmate near the university for '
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
