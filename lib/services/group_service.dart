import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/group_exception.dart';
import 'package:sunite/models/join_request.dart';

// groups/{groupId} and joinRequests/{groupId}_{userId} documents in
// Firestore. Queries only filter by equality and the lists are sorted
// here, so Firestore needs no composite indexes.
class GroupService {
  GroupService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('groups');

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('joinRequests');

  // Groups the user owns or has joined (the owner is in memberIds too),
  // newest first
  Stream<List<Group>> watchMyGroups(String userId) {
    final query = _groups.where('memberIds', arrayContains: userId);
    return query.snapshots().map((snapshot) {
      final groups = [
        for (final doc in snapshot.docs) Group.fromMap(doc.id, doc.data()),
      ];
      groups.sort((a, b) => _newestFirst(a.createdAt, b.createdAt));
      return groups;
    });
  }

  // Live updates of one group; emits null once the group is deleted
  Stream<Group?> watchGroup(String groupId) {
    return _groups.doc(groupId).snapshots().map(_toGroup);
  }

  // Reads one group once; null if it doesn't exist
  Future<Group?> getGroup(String groupId) async {
    final doc = await _groups.doc(groupId).get();
    return _toGroup(doc);
  }

  // Saves a new group as groups/{group.id}, with the owner as its only
  // member
  Future<void> createGroup(Group group) {
    return _groups.doc(group.id).set({
      ...group.toMap(),
      'memberIds': [group.ownerId],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Takes a member out of the group and deletes their join request, so
  // they can ask to join again
  Future<void> removeMember(Group group, String userId) {
    final batch = _db.batch();
    batch.update(_groups.doc(group.id), {
      'memberIds': FieldValue.arrayRemove([userId]),
    });
    batch.delete(_requests.doc(JoinRequest.idFor(group.id, userId)));
    return batch.commit();
  }

  // Deletes the group, its post on Home and the Boards (posts/{group.id})
  // and every join request to it in one batch, so nothing is left pointing
  // at a missing group. The ownerId filter matches the security rules: an
  // owner may read the requests to their own groups.
  Future<void> deleteGroup(Group group) async {
    final requests = await _requests
        .where('groupId', isEqualTo: group.id)
        .where('ownerId', isEqualTo: group.ownerId)
        .get();

    // Only delete the post if it exists: the security rules refuse to
    // delete a missing one, and then the whole batch would fail
    final post = await _db.collection('posts').doc(group.id).get();

    final batch = _db.batch();
    if (post.exists) batch.delete(post.reference);
    for (final doc in requests.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_groups.doc(group.id));
    await batch.commit();
  }

  // Requests the user has sent, newest first
  Stream<List<JoinRequest>> watchSentRequests(String userId) {
    return _watchRequests(_requests.where('userId', isEqualTo: userId));
  }

  // Pending requests to the groups the user owns, newest first
  Stream<List<JoinRequest>> watchIncomingRequests(String ownerId) {
    return _watchRequests(
      _requests
          .where('ownerId', isEqualTo: ownerId)
          .where('status', isEqualTo: RequestStatus.pending.name),
    );
  }

  // Sends a pending request. The document ID is fixed per user and
  // group, so asking again after a decline replaces the old request.
  Future<void> sendJoinRequest(Group group, String userId) {
    final request = JoinRequest(
      id: JoinRequest.idFor(group.id, userId),
      groupId: group.id,
      userId: userId,
      ownerId: group.ownerId,
      status: RequestStatus.pending,
    );
    return _requests.doc(request.id).set({
      ...request.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Cancels a pending request or removes a declined one
  Future<void> deleteRequest(JoinRequest request) {
    return _requests.doc(request.id).delete();
  }

  // Adds the user to the group and marks the request accepted. The group
  // is read inside the transaction, so the capacity check sees its latest
  // members, and the two writes are saved together or not at all.
  Future<void> acceptRequest(JoinRequest request) {
    final groupDoc = _groups.doc(request.groupId);
    return _db.runTransaction((transaction) async {
      final group = _toGroup(await transaction.get(groupDoc));
      if (group == null) {
        throw const GroupException('This group no longer exists.');
      }
      if (group.isFull) {
        throw const GroupException('This group is already full.');
      }

      transaction.update(groupDoc, {
        'memberIds': FieldValue.arrayUnion([request.userId]),
      });
      transaction.update(_requests.doc(request.id), {
        'status': RequestStatus.accepted.name,
      });
    });
  }

  // Marks the request declined; the user still sees it under My Requests
  Future<void> declineRequest(JoinRequest request) {
    return _requests.doc(request.id).update({
      'status': RequestStatus.declined.name,
    });
  }

  Stream<List<JoinRequest>> _watchRequests(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snapshot) {
      final requests = [
        for (final doc in snapshot.docs)
          JoinRequest.fromMap(doc.id, doc.data()),
      ];
      requests.sort((a, b) => _newestFirst(a.createdAt, b.createdAt));
      return requests;
    });
  }

  // A group from its document, or null if the document doesn't exist
  static Group? _toGroup(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return data == null ? null : Group.fromMap(doc.id, data);
  }

  // Compares creation times, newest first. A document written a moment
  // ago has no createdAt until the server sets it, so it counts as the
  // newest.
  static int _newestFirst(DateTime? a, DateTime? b) {
    if (a == null) return b == null ? 0 : -1;
    if (b == null) return 1;
    return b.compareTo(a);
  }
}
