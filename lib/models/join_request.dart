import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/utils/firestore_readers.dart';

enum RequestStatus { pending, accepted, declined }

// A user's request to join a group. Stored in Firestore as
// joinRequests/{groupId}_{userId}, so a user has at most one request
// per group.
class JoinRequest {
  final String id;
  final String groupId;
  final String userId; // who wants to join
  final String ownerId; // the group's owner, who accepts or declines
  final RequestStatus status;
  final DateTime? createdAt;

  // The requested group, shown on the My Requests card. It is not part
  // of the document; GroupProvider adds it.
  final Group? group;

  const JoinRequest({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.ownerId,
    required this.status,
    this.createdAt,
    this.group,
  });

  // The document ID for a user's request to a group
  static String idFor(String groupId, String userId) => '${groupId}_$userId';

  factory JoinRequest.fromMap(String id, Map<String, dynamic> data) {
    return JoinRequest(
      id: id,
      groupId: readString(data['groupId']),
      userId: readString(data['userId']),
      ownerId: readString(data['ownerId']),
      status: _readStatus(data['status']),
      createdAt: readDate(data['createdAt']),
    );
  }

  // The document's data; the status is saved by name, e.g. 'pending'
  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'userId': userId,
      'ownerId': ownerId,
      'status': status.name,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
  }

  // Returns a copy with only the given fields changed
  JoinRequest copyWith({RequestStatus? status, Group? group}) {
    return JoinRequest(
      id: id,
      groupId: groupId,
      userId: userId,
      ownerId: ownerId,
      status: status ?? this.status,
      createdAt: createdAt,
      group: group ?? this.group,
    );
  }

  // An unknown or missing status counts as pending
  static RequestStatus _readStatus(Object? value) {
    for (final status in RequestStatus.values) {
      if (status.name == value) return status;
    }
    return RequestStatus.pending;
  }
}
