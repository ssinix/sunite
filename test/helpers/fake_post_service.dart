import 'dart:async';

import 'package:sunite/models/post.dart';
import 'package:sunite/services/board_filter_service.dart';
import 'package:sunite/services/post_service.dart';

// Fake posts collection for widget tests: posts live in a list, and every
// stream gets the new list when it changes
class FakePostService implements PostService {
  FakePostService({List<Post>? posts}) : _posts = [...?posts];

  final List<Post> _posts;
  final _changes = StreamController<void>.broadcast();
  final Map<String, PostAuthor> authors = {};
  bool failLoading = false;
  bool failSaving = false;
  int members = 1;
  int _nextId = 1;

  List<Post> get posts => List.unmodifiable(_posts);

  List<Post> _newestFirst(Iterable<Post> posts) =>
      posts.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Stream<T> _watch<T>(T Function() read) async* {
    if (failLoading) throw Exception('offline');
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<Post>> latestPosts({int limit = 30}) =>
      _watch(() => _newestFirst(_posts).take(limit).toList());

  @override
  Stream<List<Post>> postsInCategory(String category) =>
      _watch(() => _newestFirst(_posts.where((p) => p.category == category)));

  @override
  Stream<List<Post>> postsBy(String authorId) =>
      _watch(() => _newestFirst(_posts.where((p) => p.authorId == authorId)));

  @override
  Stream<Post?> watchPost(String id) =>
      _watch(() => _posts.where((p) => p.id == id).firstOrNull);

  @override
  Future<String> addPost(Post post) async {
    if (failSaving) throw Exception('offline');
    final id = 'post-${_nextId++}';
    _posts.add(post.copyWith(id: id, createdAt: DateTime.now()));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> updatePost(Post post) async {
    if (failSaving) throw Exception('offline');
    final index = _posts.indexWhere((p) => p.id == post.id);
    if (index >= 0) _posts[index] = post;
    _changes.add(null);
  }

  @override
  Future<void> deletePost(Post post) async {
    if (failSaving) throw Exception('offline');
    _posts.removeWhere((p) => p.id == post.id);
    _changes.add(null);
  }

  @override
  Stream<int?> memberCount(String postId) => _watch(() => members);

  @override
  Future<PostAuthor?> getAuthor(String uid) async => authors[uid];
}

// Board filter kept in memory instead of Shared Preferences
class FakeBoardFilterService implements BoardFilterService {
  FakeBoardFilterService([this.saved = BoardFilter.all]);

  BoardFilter saved;

  @override
  Future<BoardFilter> load() async => saved;

  @override
  Future<void> save(BoardFilter filter) async => saved = filter;
}

Post testPost({
  String id = 'p1',
  PostType type = PostType.group,
  String category = 'Course Groups',
  String categoryField = 'CS310',
  String title = 'CS310 app team needs 2 more',
  List<String> lookingFor = const ['Flutter'],
  String authorId = 'uid-azra',
  String authorName = 'Azra At',
  int capacity = 5,
  DateTime? createdAt,
}) {
  return Post(
    id: id,
    type: type,
    category: category,
    categoryField: categoryField,
    title: title,
    capacity: type == PostType.group ? capacity : 0,
    lookingFor: lookingFor,
    authorId: authorId,
    authorName: authorName,
    createdAt: createdAt ?? DateTime(2026, 12, 10),
  );
}
