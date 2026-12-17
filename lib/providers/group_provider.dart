import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/group_exception.dart';
import 'package:sunite/models/join_request.dart';
import 'package:sunite/services/group_service.dart';

// Shared state for the groups feature: the signed-in user's groups, the
// join requests they sent and the pending requests to their groups.
// My Groups, Group Detail and Manage Group read from here and change
// data only through its methods.
//
// Data flow: Firestore -> GroupService -> Group/JoinRequest.fromMap ->
// GroupProvider -> screens (rebuilt with notifyListeners). After a
// change, the Firestore streams send the new data, so the methods don't
// update the lists themselves. main.dart tells it who is signed in, from
// AuthProvider.
class GroupProvider extends ChangeNotifier {
  GroupProvider(this._service);

  final GroupService _service;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  String? _userId;
  String? _error;

  // null until the first snapshot arrives
  List<Group>? _myGroups;
  List<JoinRequest>? _sentRequests;
  List<JoinRequest>? _incomingRequests;

  // The signed-in user's ID. The group screens are only shown to a
  // signed-in user, so it is empty only after signing out.
  String get userId => _userId ?? '';

  bool get isLoading =>
      _myGroups == null || _sentRequests == null || _incomingRequests == null;

  // A message for the error state, or null if loading worked
  String? get error => _error;

  // My Groups > Owned
  List<Group> get ownedGroups => List.unmodifiable(
    (_myGroups ?? []).where((group) => group.isOwnedBy(userId)),
  );

  // My Groups > Joined: groups the user is in but doesn't own
  List<Group> get joinedGroups => List.unmodifiable(
    (_myGroups ?? []).where((group) => !group.isOwnedBy(userId)),
  );

  // My Groups > My Requests: pending and declined requests. An accepted
  // request's group is under Joined instead.
  List<JoinRequest> get myRequests => List.unmodifiable(
    (_sentRequests ?? []).where(
      (request) => request.status != RequestStatus.accepted,
    ),
  );

  // Manage Group: requests to this group the owner hasn't answered yet
  List<JoinRequest> pendingRequestsFor(String groupId) => List.unmodifiable(
    (_incomingRequests ?? []).where((request) => request.groupId == groupId),
  );

  int pendingCountFor(String groupId) => pendingRequestsFor(groupId).length;

  // Group Detail: whether the user is waiting for an answer from this group
  bool hasPendingRequest(String groupId) {
    final id = JoinRequest.idFor(groupId, userId);
    return (_sentRequests ?? []).any(
      (request) => request.id == id && request.status == RequestStatus.pending,
    );
  }

  // One of the user's groups, or null if it isn't one (any more)
  Group? groupById(String id) {
    for (final group in _myGroups ?? <Group>[]) {
      if (group.id == id) return group;
    }
    return null;
  }

  // Live updates of any group, for Group Detail and the My Requests
  // cards; emits null once the group is deleted
  Stream<Group?> watchGroup(String groupId) => _service.watchGroup(groupId);

  // Called by main.dart whenever AuthProvider's user changes. It runs
  // while widgets are being built, so it doesn't notify listeners; the
  // Firestore streams do that when the data arrives.
  void setUser(AppUser? user) {
    if (user?.uid == _userId) return;
    _userId = user?.uid;
    _listen();
  }

  // "Try again" on the error state
  void retry() {
    _listen();
    notifyListeners();
  }

  // O2 on Group Detail. Asking again after a decline replaces the old
  // request, since there is one request per user and group.
  Future<void> sendJoinRequest(Group group) {
    return _run(
      () => _service.sendJoinRequest(group, userId),
      'Could not send the request.',
    );
  }

  // Cancels a pending request, or clears a declined one from My Requests
  Future<void> removeRequest(JoinRequest request) {
    return _run(
      () => _service.deleteRequest(request),
      'Could not remove the request.',
    );
  }

  // Manage Group. Fails with a GroupException if the group is full.
  Future<void> acceptRequest(JoinRequest request) {
    return _run(
      () => _service.acceptRequest(request),
      'Could not accept the request.',
    );
  }

  Future<void> declineRequest(JoinRequest request) {
    return _run(
      () => _service.declineRequest(request),
      'Could not decline the request.',
    );
  }

  // Manage Group: the owner removes someone
  Future<void> removeMember(Group group, String memberId) {
    return _run(
      () => _service.removeMember(group, memberId),
      'Could not remove the member.',
    );
  }

  // Group Detail: the user leaves a group they joined
  Future<void> leaveGroup(Group group) {
    return _run(
      () => _service.removeMember(group, userId),
      'Could not leave the group.',
    );
  }

  // Deletes the group together with every request to it
  Future<void> deleteGroup(Group group) {
    return _run(
      () => _service.deleteGroup(group),
      'Could not delete the group.',
    );
  }

  // Starts the three streams for the signed-in user, or clears
  // everything after signing out
  void _listen() {
    _cancelSubscriptions();
    _myGroups = null;
    _sentRequests = null;
    _incomingRequests = null;
    _error = null;

    final userId = _userId;
    if (userId == null) return;

    _subscriptions.addAll([
      _service.watchMyGroups(userId).listen((groups) {
        _myGroups = groups;
        notifyListeners();
      }, onError: _onLoadError),
      _service.watchSentRequests(userId).listen((requests) {
        _sentRequests = requests;
        notifyListeners();
      }, onError: _onLoadError),
      _service.watchIncomingRequests(userId).listen((requests) {
        _incomingRequests = requests;
        notifyListeners();
      }, onError: _onLoadError),
    ]);
  }

  void _onLoadError(Object error) {
    debugPrint('Could not load groups: $error');
    _error = 'Check your connection and try again.';
    notifyListeners();
  }

  // Runs a GroupService call. A GroupException already has a message for
  // the user (e.g. the group is full); any other error, such as no
  // connection, gets [failMessage].
  Future<void> _run(Future<void> Function() action, String failMessage) async {
    try {
      await action();
    } on GroupException {
      rethrow;
    } catch (error) {
      debugPrint('$failMessage $error');
      throw GroupException('$failMessage Please try again.');
    }
  }

  void _cancelSubscriptions() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }
}
