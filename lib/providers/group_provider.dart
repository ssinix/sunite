import 'package:flutter/foundation.dart';
import 'package:sunite/data/sample_groups.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/join_request.dart';
import 'package:sunite/models/user_profile.dart';

// Shared state for the groups feature. My Groups, Group Detail and
// Manage Group read the groups from here and change them only through
// its methods, so a change on one screen shows up on the others.
//
// The groups are the sample data, kept in memory.
class GroupProvider extends ChangeNotifier {
  // Every group the user is related to: owned, joined or requested
  final List<Group> _groups = [
    ...SampleGroups.owned,
    ...SampleGroups.joined,
    for (final request in SampleGroups.myRequests) request.group,
  ];

  // Groups whose owner declined the user's request
  final Set<String> _declinedGroupIds = {
    for (final request in SampleGroups.myRequests)
      if (request.status == RequestStatus.declined) request.group.id,
  };

  // My Groups > Owned
  List<Group> get ownedGroups =>
      List.unmodifiable(_groups.where((group) => group.isOwnedBy(currentUser)));

  // My Groups > Joined: groups the user is in but doesn't own
  List<Group> get joinedGroups => List.unmodifiable(
    _groups.where(
      (group) => group.hasMember(currentUser) && !group.isOwnedBy(currentUser),
    ),
  );

  // My Groups > My Requests: pending and declined requests
  List<JoinRequest> get myRequests => List.unmodifiable([
    for (final group in _groups)
      if (group.hasRequestFrom(currentUser))
        JoinRequest(group: group, status: RequestStatus.pending)
      else if (_declinedGroupIds.contains(group.id))
        JoinRequest(group: group, status: RequestStatus.declined),
  ]);

  // The latest version of a group, or null if it was deleted
  Group? groupById(String id) {
    for (final group in _groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  // O2 on Group Detail
  void sendJoinRequest(Group group) {
    _declinedGroupIds.remove(group.id);
    _replace(
      group.copyWith(pendingRequests: [...group.pendingRequests, currentUser]),
    );
  }

  // Cancels a pending request, or clears a declined one from My Requests
  void removeRequest(JoinRequest request) {
    final group = request.group;
    if (request.status == RequestStatus.declined) {
      _declinedGroupIds.remove(group.id);
      notifyListeners();
      return;
    }
    _replace(
      group.copyWith(
        pendingRequests: _without(group.pendingRequests, currentUser),
      ),
    );
  }

  // Manage Group: moves the user from the requests to the members.
  // A full group can't accept anyone, so nothing changes then.
  void acceptRequest(Group group, UserProfile user) {
    if (group.isFull) return;
    _replace(
      group.copyWith(
        members: [...group.members, user],
        pendingRequests: _without(group.pendingRequests, user),
      ),
    );
  }

  void declineRequest(Group group, UserProfile user) {
    _replace(
      group.copyWith(pendingRequests: _without(group.pendingRequests, user)),
    );
  }

  // Manage Group (the owner removes someone) and Leave Group
  void removeMember(Group group, UserProfile user) {
    _replace(group.copyWith(members: _without(group.members, user)));
  }

  void leaveGroup(Group group) => removeMember(group, currentUser);

  void deleteGroup(Group group) {
    _groups.removeWhere((g) => g.id == group.id);
    notifyListeners();
  }

  // Swaps the stored group for its updated copy and rebuilds the screens
  void _replace(Group updated) {
    final index = _groups.indexWhere((g) => g.id == updated.id);
    if (index == -1) return;
    _groups[index] = updated;
    notifyListeners();
  }

  // The list without this user (users are compared by e-mail)
  List<UserProfile> _without(List<UserProfile> users, UserProfile user) {
    return users.where((u) => u.email != user.email).toList();
  }
}
