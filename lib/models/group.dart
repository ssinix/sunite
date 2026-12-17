import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunite/utils/firestore_readers.dart';

// A group post: shown on My Groups and Group Detail, and managed by its
// owner on Manage Group. Stored in Firestore as groups/{id}.
class Group {
  final String id;
  final String title;
  final String category; // e.g. 'Course Groups'
  final String categoryDetail; // e.g. 'CS310'; empty for Startups & Projects
  final String description;
  final List<String> lookingFor;
  final int capacity; // the most members the group can have
  final String ownerId;
  final List<String> memberIds; // user IDs, including the owner
  final DateTime? createdAt;

  const Group({
    required this.id,
    required this.title,
    required this.category,
    this.categoryDetail = '',
    this.description = '',
    this.lookingFor = const [],
    required this.capacity,
    required this.ownerId,
    required this.memberIds,
    this.createdAt,
  });

  // The document ID is passed separately because Firestore keeps it
  // outside the document's data. Missing fields get safe defaults.
  factory Group.fromMap(String id, Map<String, dynamic> data) {
    return Group(
      id: id,
      title: readString(data['title']),
      category: readString(data['category']),
      categoryDetail: readString(data['categoryDetail']),
      description: readString(data['description']),
      lookingFor: readStringList(data['lookingFor']),
      capacity: readInt(data['capacity']),
      ownerId: readString(data['ownerId']),
      memberIds: readStringList(data['memberIds']),
      createdAt: readDate(data['createdAt']),
    );
  }

  // The document's data; the ID is the document's name, not a field
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'category': category,
      'categoryDetail': categoryDetail,
      'description': description,
      'lookingFor': lookingFor,
      'capacity': capacity,
      'ownerId': ownerId,
      'memberIds': memberIds,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
  }

  int get memberCount => memberIds.length;
  bool get isFull => memberCount >= capacity;

  // 'Course Groups · CS310', or just 'Startups & Projects'
  String get categoryLine =>
      categoryDetail.isEmpty ? category : '$category · $categoryDetail';

  // What categoryDetail means on this board, shown on Group Detail
  String get categoryDetailLabel {
    if (category == 'Course Groups') return 'Course code';
    if (category == 'Erasmus') return 'School';
    if (category == 'Events') return 'Date';
    return ''; // Startups & Projects has no extra field
  }

  bool isOwnedBy(String userId) => ownerId == userId;
  bool hasMember(String userId) => memberIds.contains(userId);

  // Returns a copy with a new member list
  Group copyWith({List<String>? memberIds}) {
    return Group(
      id: id,
      title: title,
      category: category,
      categoryDetail: categoryDetail,
      description: description,
      lookingFor: lookingFor,
      capacity: capacity,
      ownerId: ownerId,
      memberIds: memberIds ?? this.memberIds,
      createdAt: createdAt,
    );
  }
}
