import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/services/board_filter_service.dart';
import 'package:sunite/services/post_service.dart';

// Posts for Home and the four Boards, plus the saved Board filter.
// Lists listen to Firestore, so a new post shows up everywhere without a
// refresh.
class PostProvider extends ChangeNotifier {
  // Starts loading once setUser gives it a signed-in user
  PostProvider(this._service, this._filters) {
    _loadFilter();
  }

  final PostService _service;
  final BoardFilterService _filters;

  _PostList _latest = _PostList();
  final Map<String, _PostList> _boards = {};
  String? _uid;

  BoardFilter _boardFilter = BoardFilter.all;
  bool _isSaving = false;

  // Home: newest posts from every board
  List<Post> get latestPosts => _latest.posts;
  bool get isLoadingLatest => _latest.isLoading;
  String? get latestError => _latest.error;

  // A Board: starts listening the first time the Board asks
  List<Post> postsIn(String category) => _board(category).posts;
  bool isLoadingBoard(String category) => _board(category).isLoading;
  String? boardError(String category) => _board(category).error;

  BoardFilter get boardFilter => _boardFilter;
  bool get isSaving => _isSaving;

  // Saves a new post; returns an error message, or null when it worked
  Future<String?> addPost(Post post) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _service.addPost(post);
      return null;
    } catch (e) {
      debugPrint('Could not save the post: $e');
      return 'Could not publish your post. Check your connection and try again.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // A user's own posts, newest first (counted on the profile screens)
  Stream<List<Post>> postsBy(String uid) => _service.postsBy(uid);

  // Post Detail reads these straight from Firestore
  Stream<Post?> watchPost(String id) => _service.watchPost(id);
  Stream<int?> memberCount(String postId) => _service.memberCount(postId);
  Future<PostAuthor?> getAuthor(String uid) => _service.getAuthor(uid);

  // Called from main.dart whenever the signed-in user changes. Firestore
  // stops the lists when the user logs out (the rules only let signed-in
  // users read posts), so they start again for the next user.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _stopAll();
    if (uid != null) _listen(_latest, _service.latestPosts());
  }

  void _stopAll() {
    _latest.subscription?.cancel();
    for (final list in _boards.values) {
      list.subscription?.cancel();
    }
    _boards.clear();
    _latest = _PostList();
  }

  // "Try again" after a load error: listen to Firestore again
  void retryLatest() {
    _latest.subscription?.cancel();
    _latest
      ..isLoading = true
      ..error = null;
    notifyListeners();
    _listen(_latest, _service.latestPosts());
  }

  void retryBoard(String category) {
    _boards.remove(category)?.subscription?.cancel();
    notifyListeners();
  }

  Future<void> setBoardFilter(BoardFilter filter) async {
    if (filter == _boardFilter) return;
    _boardFilter = filter;
    notifyListeners();
    try {
      await _filters.save(filter);
    } catch (e) {
      debugPrint('Could not save the Board filter: $e');
    }
  }

  Future<void> _loadFilter() async {
    try {
      _boardFilter = await _filters.load();
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load the Board filter: $e');
    }
  }

  _PostList _board(String category) {
    return _boards.putIfAbsent(category, () {
      final list = _PostList();
      _listen(list, _service.postsInCategory(category));
      return list;
    });
  }

  void _listen(_PostList list, Stream<List<Post>> stream) {
    list.subscription = stream.listen(
      (posts) {
        list
          ..posts = posts
          ..isLoading = false
          ..error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Could not load posts: $e');
        list
          ..isLoading = false
          ..error = 'Could not load posts. Check your connection and try again.';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _stopAll();
    super.dispose();
  }
}

// One live list of posts and its loading / error state
class _PostList {
  List<Post> posts = const [];
  bool isLoading = true;
  String? error;
  StreamSubscription<List<Post>>? subscription;
}
