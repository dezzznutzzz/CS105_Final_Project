import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_profile.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final instance = FirestoreService();

  final FirebaseFirestore _firestore;

  Future<void> syncUserProfile(User user, {String? preferredFullName}) async {
    final profile = UserProfile.fromFirebaseUser(
      user,
      preferredFullName: preferredFullName,
    );
    final document = _firestore.collection('users').doc(profile.uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(document);
      final now = FieldValue.serverTimestamp();

      if (!snapshot.exists) {
        transaction.set(document, {
          'uid': profile.uid,
          'fullName': profile.fullName,
          'email': profile.email,
          'authProvider': profile.authProvider,
          'createdAt': now,
          'updatedAt': now,
          'lastLoginAt': now,
        });
        return;
      }

      final existing = snapshot.data() ?? <String, dynamic>{};
      final existingName = existing['fullName'];
      final profileUpdate = <String, dynamic>{
        'uid': profile.uid,
        'email': profile.email,
        'authProvider': profile.authProvider,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      };

      if (existingName is! String || existingName.trim().isEmpty) {
        profileUpdate['fullName'] = profile.fullName;
      }

      // Merge preserves createdAt and any future profile fields this app does
      // not own yet.
      transaction.set(document, profileUpdate, SetOptions(merge: true));
    });
  }
}
