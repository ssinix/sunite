import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunite/models/app_user.dart';
import 'package:sunite/models/user_profile.dart';

// users/{uid} documents in Firestore.
// Screens don't use this class directly: AuthProvider creates the
// document on sign up, and ProfileProvider reads and updates it.
class UserService {
  UserService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  // Creates users/{uid} for a new account; does nothing if it already exists
  Future<void> createProfileIfMissing(AppUser user) async {
    final doc = _db.collection('users').doc(user.uid);
    final snapshot = await doc.get();
    if (snapshot.exists) return;

    await doc.set({
      'name': user.name,
      'email': user.email,
      'year': '',
      'majors': <String>[],
      'minors': <String>[],
      'skills': <String>[],
      'photoUrl': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Live updates of one profile; emits null if the document doesn't exist
  Stream<UserProfile?> watchUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map(
          (doc) => doc.exists ? UserProfile.fromMap(doc.id, doc.data()) : null,
        );
  }

  // Reads one profile once; null if the document doesn't exist
  Future<UserProfile?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? UserProfile.fromMap(doc.id, doc.data()) : null;
  }

  // Groups the user is in, for "Current groups" on profiles: every
  // groups/{groupId} whose memberIds contains [uid]. Groups the user owns
  // come first, then the rest by name.
  Stream<List<GroupMembership>> watchGroupsOf(String uid) {
    return _db
        .collection('groups')
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          final groups = [
            for (final doc in snapshot.docs)
              GroupMembership.fromGroup(uid, doc.id, doc.data()),
          ];
          groups.sort((a, b) {
            if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
            return a.groupName.toLowerCase().compareTo(
              b.groupName.toLowerCase(),
            );
          });
          return groups;
        });
  }

  // Saves the fields Edit Profile can change. Name and e-mail come from
  // the account, so they are not changed here.
  Future<void> updateProfile(UserProfile profile) {
    return _users.doc(profile.uid).update({
      'year': profile.year,
      'majors': profile.majors,
      'minors': profile.minors,
      'skills': profile.skills,
      'photoUrl': profile.photoUrl,
    });
  }
}
