import 'package:cloud_firestore/cloud_firestore.dart';

// A post on one of the four boards: a group looking for members, or a
// student looking for a group. Stored in the `posts` collection.
enum PostType { group, person }

class Post {
  // The four boards. Only these names stay hard-coded.
  static const categories = [
    'Course Groups',
    'Erasmus',
    'Startups & Projects',
    'Events',
  ];

  final String id;
  final PostType type;
  final String category; // one of [categories]
  final String categoryField; // course code, school or event name
  final String categoryExtra; // Erasmus term or Events date, else empty
  final String title;
  final String description;
  final int capacity; // max members, group posts only (0 for person posts)
  final List<String> tags;
  final List<String> lookingFor;
  final String authorId;
  final String authorName;
  final DateTime createdAt;

  const Post({
    this.id = '',
    required this.type,
    required this.category,
    this.categoryField = '',
    this.categoryExtra = '',
    required this.title,
    this.description = '',
    this.capacity = 0,
    this.tags = const [],
    this.lookingFor = const [],
    required this.authorId,
    this.authorName = '',
    required this.createdAt,
  });

  bool get isGroup => type == PostType.group;

  // 'Course Groups · CS310', or just 'Startups & Projects'
  String get categoryLine =>
      categoryField.isEmpty ? category : '$category · $categoryField';

  // What categoryField means on this board
  String get categoryFieldLabel => switch (category) {
        'Course Groups' => 'Course code',
        'Erasmus' => 'School',
        'Events' => 'Event',
        _ => '',
      };

  // What categoryExtra means on this board
  String get categoryExtraLabel => switch (category) {
        'Erasmus' => 'Term',
        'Events' => 'Date',
        _ => '',
      };

  // Reads a Firestore document. Every field has a default, so a missing or
  // wrongly typed field never crashes the app.
  factory Post.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return Post(
      id: id,
      type: data['type'] == 'person' ? PostType.person : PostType.group,
      category: _string(data['category'], fallback: categories.first),
      categoryField: _string(data['categoryField']),
      categoryExtra: _string(data['categoryExtra']),
      title: _string(data['title'], fallback: 'Untitled post'),
      description: _string(data['description']),
      capacity: _int(data['capacity']),
      tags: _strings(data['tags']),
      lookingFor: _strings(data['lookingFor']),
      authorId: _string(data['authorId']),
      authorName: _string(data['authorName']),
      createdAt: _date(data['createdAt']),
    );
  }

  // createdAt is left out: PostService sets it to the server time
  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'category': category,
      'categoryField': categoryField,
      'categoryExtra': categoryExtra,
      'title': title,
      'description': description,
      'capacity': isGroup ? capacity : 0,
      'tags': tags,
      'lookingFor': lookingFor,
      'authorId': authorId,
      'authorName': authorName,
    };
  }

  Post copyWith({String? id, DateTime? createdAt}) {
    return Post(
      id: id ?? this.id,
      type: type,
      category: category,
      categoryField: categoryField,
      categoryExtra: categoryExtra,
      title: title,
      description: description,
      capacity: capacity,
      tags: tags,
      lookingFor: lookingFor,
      authorId: authorId,
      authorName: authorName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static String _string(Object? value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value;
    return fallback;
  }

  static int _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item,
    ];
  }

  static DateTime _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime(2000);
    // Not written yet (a server timestamp still on its way): treat as now
    return DateTime.now();
  }
}

// The author shown on Post Detail, read from users/{uid}
class PostAuthor {
  final String name;
  final String year;
  final String major;

  const PostAuthor({this.name = '', this.year = '', this.major = ''});

  // 'Elif Çamlıkaya', '3rd year · Computer Science'
  String get details => [year, major].where((s) => s.isNotEmpty).join(' · ');

  factory PostAuthor.fromMap(Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    final majors = data['majors'];
    return PostAuthor(
      name: data['name'] is String ? data['name'] as String : '',
      year: data['year'] is String ? data['year'] as String : '',
      major: majors is List && majors.isNotEmpty && majors.first is String
          ? majors.first as String
          : '',
    );
  }
}
