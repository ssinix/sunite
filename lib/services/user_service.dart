import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunite/models/app_user.dart';

// users/{uid} documents in Firestore
class UserService {
  UserService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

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
}
