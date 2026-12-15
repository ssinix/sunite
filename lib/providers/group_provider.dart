import 'package:flutter/foundation.dart';
import 'package:sunite/data/sample_groups.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/join_request.dart';

// Shared state for the groups feature. My Groups, Group Detail and
// Manage Group read the groups from here and change them only through
// its methods, so a change on one screen shows up on the others.
//
// The groups and join requests are the sample data, kept in memory.
class GroupProvider extends ChangeNotifier {
  final List<Group> _groups = [...SampleGroups.groups];
  final List<JoinRequest> _requests = [...SampleGroups.requests];

  // My Groups > Owned
  List<Group> get ownedGroups => List.unmodifiable(
    _groups.where((group) => group.isOwnedBy(currentUserId)),
  );

  // My Groups > Joined: groups the user is in but doesn't own
  List<Group> get joinedGroups => List.unmodifiable(
    _groups.where(
      (group) =>
          group.hasMember(currentUserId) && !group.isOwnedBy(currentUserId),
    ),
  );

  // My Groups > My Requests: the user's pending and declined requests,
  // each with its group for the card
  List<JoinRequest> get myRequests {
    final requests = <JoinRequest>[];
    for (final request in _requests) {
      final group = groupById(request.groupId);
      final isMine = request.userId == currentUserId;
      if (isMine && request.status != RequestStatus.accepted && group != null) {
        requests.add(request.copyWith(group: group));
      }
    }
    return List.unmodifiable(requests);
  }

  // Manage Group: requests to this group the owner hasn't answered yet
  List<JoinRequest> pendingRequestsFor(String groupId) => List.unmodifiable(
    _requests.where(
      (request) =>
          request.groupId == groupId && request.status == RequestStatus.pending,
    ),
  );

  int pendingCountFor(String groupId) => pendingRequestsFor(groupId).length;

  // Group Detail: whether the user is waiting for an answer from this group
  bool hasPendingRequest(String groupId) {
    final id = JoinRequest.idFor(groupId, currentUserId);
    return _requests.any(
      (request) => request.id == id && request.status == RequestStatus.pending,
    );
  }

  // The latest version of a group, or null if it was deleted
  Group? groupById(String id) {
    for (final group in _groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  // O2 on Group Detail. Asking again after a decline replaces the old
  // request, since there is one request per user and group.
  void sendJoinRequest(Group group) {
    final id = JoinRequest.idFor(group.id, currentUserId);
    _requests.removeWhere((request) => request.id == id);
    _requests.add(
      JoinRequest(
        id: id,
        groupId: group.id,
        userId: currentUserId,
        ownerId: group.ownerId,
        status: RequestStatus.pending,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  // Cancels a pending request, or clears a declined one from My Requests
  void removeRequest(JoinRequest request) {
    _requests.removeWhere((r) => r.id == request.id);
    notifyListeners();
  }

  // Manage Group: adds the user to the members and marks the request
  // accepted. A full group can't accept anyone, so nothing changes then.
  void acceptRequest(JoinRequest request) {
    final group = groupById(request.groupId);
    if (group == null || group.isFull) return;

    _replaceGroup(
      group.copyWith(memberIds: [...group.memberIds, request.userId]),
    );
    _replaceRequest(request.copyWith(status: RequestStatus.accepted));
    notifyListeners();
  }

  void declineRequest(JoinRequest request) {
    _replaceRequest(request.copyWith(status: RequestStatus.declined));
    notifyListeners();
  }

  // Manage Group (the owner removes someone) and Leave Group. The old
  // request goes too, so the user can ask to join again later.
  void removeMember(Group group, String userId) {
    _replaceGroup(
      group.copyWith(
        memberIds: group.memberIds.where((id) => id != userId).toList(),
      ),
    );
    final requestId = JoinRequest.idFor(group.id, userId);
    _requests.removeWhere((request) => request.id == requestId);
    notifyListeners();
  }

  void leaveGroup(Group group) => removeMember(group, currentUserId);

  // Deletes the group together with every request to it
  void deleteGroup(Group group) {
    _groups.removeWhere((g) => g.id == group.id);
    _requests.removeWhere((request) => request.groupId == group.id);
    notifyListeners();
  }

  void _replaceGroup(Group updated) {
    final index = _groups.indexWhere((g) => g.id == updated.id);
    if (index != -1) _groups[index] = updated;
  }

  void _replaceRequest(JoinRequest updated) {
    final index = _requests.indexWhere((r) => r.id == updated.id);
    if (index != -1) _requests[index] = updated;
  }
}
