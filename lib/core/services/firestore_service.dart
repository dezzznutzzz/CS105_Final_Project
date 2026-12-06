import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/assessment_record.dart';
import '../../models/user_profile.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  static final instance = FirestoreService();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get signedInUserId => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _assessmentCollection(String uid) {
    _requireSignedInOwner(uid);
    return _firestore.collection('users').doc(uid).collection('assessments');
  }

  void _requireSignedInOwner(String uid) {
    if (signedInUserId != uid) {
      throw StateError(
        'Assessment access is limited to the signed-in account.',
      );
    }
  }

  Future<List<AssessmentRecord>> getRemoteAssessments(String uid) async {
    final snapshot = await _assessmentCollection(
      uid,
    ).get(const GetOptions(source: Source.server));
    return snapshot.docs
        .map(
          (document) => AssessmentRecord.fromFirestoreDocument(
            userId: uid,
            documentId: document.id,
            data: document.data(),
          ),
        )
        .toList(growable: false);
  }

  Future<AssessmentRecord?> getRemoteAssessment(
    String uid,
    String assessmentId,
  ) async {
    final snapshot = await _assessmentCollection(
      uid,
    ).doc(assessmentId).get(const GetOptions(source: Source.server));
    if (!snapshot.exists) return null;
    return AssessmentRecord.fromFirestoreDocument(
      userId: uid,
      documentId: snapshot.id,
      data: snapshot.data()!,
    );
  }

  Future<void> createRemoteAssessment(AssessmentRecord record) async {
    final document = _assessmentCollection(
      record.userId,
    ).doc(record.assessmentId);
    final data = record.toFirestoreDocument()
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await document.set(data);
  }

  Future<void> updateRemotePredictionExplanation(
    AssessmentRecord record,
  ) async {
    await _assessmentCollection(record.userId).doc(record.assessmentId).update({
      'record.model_explanation': record.prediction.modelExplanation?.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteRemoteAssessment(String uid, String assessmentId) async {
    await _assessmentCollection(uid).doc(assessmentId).delete();
  }

  /// Returns only locally cached profile data; it never waits for a network
  /// request before the Profile screen can render its auth-backed fallback.
  Future<Map<String, dynamic>?> getCachedUserProfile(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .get(const GetOptions(source: Source.cache));
      return snapshot.data();
    } on FirebaseException {
      return null;
    }
  }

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
