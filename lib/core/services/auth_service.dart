import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firestore_service.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    FirestoreService? firestoreService,
  }) : _auth = firebaseAuth ?? FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _firestoreService = firestoreService ?? FirestoreService.instance;

  static final instance = AuthService();

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final FirestoreService _firestoreService;
  Future<void>? _googleInitialization;

  final profileSyncWarning = ValueNotifier<String?>(null);

  Stream<User?> get userChanges => _auth.userChanges();

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) await _syncProfile(user);
      return credential;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForAuthError(error));
    }
  }

  Future<UserCredential> createAccount({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Account creation could not be completed.');
      }

      String? displayNameWarning;
      try {
        await user.updateDisplayName(fullName.trim());
        await user.reload();
      } catch (_) {
        displayNameWarning =
            'Your account was created, but the display name could not be updated.';
      }
      final currentUser = _auth.currentUser ?? user;
      await _syncProfile(currentUser, preferredFullName: fullName.trim());
      if (displayNameWarning != null && profileSyncWarning.value == null) {
        profileSyncWarning.value = displayNameWarning;
      }
      return credential;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForAuthError(error));
    }
  }

  Future<User?> signInWithGoogle() async {
    try {
      _googleInitialization ??= _googleSignIn.initialize();
      await _googleInitialization;

      final googleUser = await _googleSignIn.authenticate();
      final googleAuthentication = googleUser.authentication;
      final idToken = googleAuthentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          'Google sign-in did not return an authentication token. Please try again.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user != null) await _syncProfile(user);
      return user;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      _googleInitialization = null;
      throw AuthFailure(_messageForGoogleError(error));
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForAuthError(error));
    } on AuthFailure {
      rethrow;
    } catch (_) {
      _googleInitialization = null;
      throw const AuthFailure(
        'Google sign-in could not be completed. Check your connection and try again.',
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForAuthError(error));
    }
  }

  Future<void> signOut() async {
    final hadGoogleProvider =
        _auth.currentUser?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ??
        false;

    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForAuthError(error));
    }

    if (hadGoogleProvider) {
      try {
        _googleInitialization ??= _googleSignIn.initialize();
        await _googleInitialization;
        await _googleSignIn.signOut();
      } catch (_) {
        // Firebase is already signed out; a provider-side sign-out failure
        // should not restore the Firebase session.
      }
    }
  }

  Future<void> _syncProfile(User user, {String? preferredFullName}) async {
    profileSyncWarning.value = null;
    try {
      await _firestoreService.syncUserProfile(
        user,
        preferredFullName: preferredFullName,
      );
    } on FirebaseException catch (error) {
      profileSyncWarning.value = _messageForFirestoreError(error);
    } catch (_) {
      profileSyncWarning.value =
          'You are signed in, but your profile could not be synchronized. Please try again later.';
    }
  }

  String _messageForAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'The email address or password is incorrect.';
      case 'email-already-in-use':
        return 'An account already exists for this email address.';
      case 'weak-password':
        return 'Choose a stronger password with at least six characters.';
      case 'network-request-failed':
        return 'Could not connect. Check your internet connection and try again.';
      case 'too-many-requests':
        return 'There have been too many attempts. Please wait and try again.';
      case 'user-disabled':
        return 'This account is disabled. Please contact support.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Console yet.';
      case 'account-exists-with-different-credential':
        return 'An account with this email uses another sign-in method. Sign in with that method first.';
      default:
        return 'Authentication could not be completed. Please try again.';
    }
  }

  String _messageForGoogleError(GoogleSignInException error) {
    switch (error.code) {
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google sign-in is not configured correctly. Check the Firebase Google provider and Android OAuth settings.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Google sign-in is temporarily unavailable. Please try again.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Google sign-in was interrupted. Please try again.';
      case GoogleSignInExceptionCode.userMismatch:
        return 'The selected Google account could not be used. Choose another account.';
      case GoogleSignInExceptionCode.unknownError:
        return 'Google sign-in failed. Check your connection and try again.';
      case GoogleSignInExceptionCode.canceled:
        return '';
    }
  }

  String _messageForFirestoreError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'You are signed in, but profile access was denied. Check the Firestore security rules.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'You are signed in, but your profile could not be synchronized because the service is unavailable.';
      default:
        return 'You are signed in, but your profile could not be synchronized. Please try again later.';
    }
  }
}
