import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sunite/models/post.dart';

// The `posts` collection in Firestore. Screens never call this directly:
// they go through PostProvider.
class PostService {
  PostService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore; // null = the app's Firestore

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  // 10.0.2.2 = this computer from the Android emulator
  static void useEmulator({int port = 8080}) {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    FirebaseFirestore.instance.useFirestoreEmulator(
      isAndroid ? '10.0.2.2' : 'localhost',
      port,
    );
  }

  // Newest posts from every board, for Home
  Stream<List<Post>> latestPosts({int limit = 30}) {
    return _posts
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(_toPosts);
  }

  // One board's posts, newest first. Sorted here instead of in the query, so
  // Firestore needs no extra index for category + createdAt.
  Stream<List<Post>> postsInCategory(String category) {
    return _posts
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snapshot) => _toPosts(snapshot)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  // A user's own posts, newest first (for My Posts)
  Stream<List<Post>> postsBy(String authorId) {
    return _posts
        .where('authorId', isEqualTo: authorId)
        .snapshots()
        .map((snapshot) => _toPosts(snapshot)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  // One post; null once it is deleted
  Stream<Post?> watchPost(String id) {
    return _posts.doc(id).snapshots().map(
          (doc) => doc.exists ? Post.fromMap(doc.id, _data(doc)) : null,
        );
  }

  // Saves a new post and returns its id. A group post also gets its
  // groups/{postId} document, with the author as owner and first member,
  // written in the same batch so one never exists without the other.
  Future<String> addPost(Post post) async {
    final doc = _posts.doc();
    final batch = _db.batch();

    batch.set(doc, {
      ...post.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (post.isGroup) {
      batch.set(_db.collection('groups').doc(doc.id), {
        // Same fields as Azra's Group.toMap, so My Groups and Group
        // Detail can read it
        'title': post.title,
        'category': post.category,
        'categoryDetail': post.categoryField,
        'description': post.description,
        'lookingFor': post.lookingFor,
        'capacity': post.capacity,
        'ownerId': post.authorId,
        'memberIds': [post.authorId],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    return doc.id;
  }

  // Edits a post (for My Posts); createdAt and the author stay as they are.
  // A group post's groups document gets the same changes.
  Future<void> updatePost(Post post) async {
    final fields = post.toMap()
      ..remove('authorId')
      ..remove('authorName');
    final batch = _db.batch()..update(_posts.doc(post.id), fields);

    if (post.isGroup) {
      final group = await _db.collection('groups').doc(post.id).get();
      if (group.exists) {
        batch.update(group.reference, {
          'title': post.title,
          'category': post.category,
          'categoryDetail': post.categoryField,
          'description': post.description,
          'lookingFor': post.lookingFor,
          'capacity': post.capacity,
        });
      }
    }

    await batch.commit();
  }

  // Deletes a post and, for a group post, its groups document and the join
  // requests to it
  Future<void> deletePost(Post post) async {
    final batch = _db.batch()
      ..delete(_posts.doc(post.id))
      ..delete(_db.collection('groups').doc(post.id));

    if (post.isGroup) {
      final requests = await _db
          .collection('joinRequests')
          .where('groupId', isEqualTo: post.id)
          .where('ownerId', isEqualTo: post.authorId)
          .get();
      for (final doc in requests.docs) {
        batch.delete(doc.reference);
      }
    }

    await batch.commit();
  }

  // Members in a group post's group (null when it has no groups document)
  Stream<int?> memberCount(String postId) {
    return _db.collection('groups').doc(postId).snapshots().map((doc) {
      if (!doc.exists) return null;
      final members = doc.data()?['memberIds'];
      return members is List ? members.length : 0;
    });
  }

  // The post's author from users/{uid}; null if there is no profile yet
  Future<PostAuthor?> getAuthor(String uid) async {
    if (uid.isEmpty) return null;
    final doc = await _db.collection('users').doc(uid).get();
    return doc.exists ? PostAuthor.fromMap(doc.data()) : null;
  }

  static List<Post> _toPosts(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return [
      for (final doc in snapshot.docs) Post.fromMap(doc.id, _data(doc)),
    ];
  }

  // A post that was just written has no server time yet: Post.fromMap then
  // treats its createdAt as now
  static Map<String, dynamic>? _data(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return doc.data();
  }
}
