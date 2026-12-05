import 'package:firebase_auth/firebase_auth.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.authProvider,
  });

  final String uid;
  final String fullName;
  final String email;
  final String authProvider;

  factory UserProfile.fromFirebaseUser(User user, {String? preferredFullName}) {
    final email = user.email?.trim() ?? '';
    final displayName = user.displayName?.trim() ?? '';
    final fallbackName = email.contains('@')
        ? email.substring(0, email.indexOf('@'))
        : 'StressLens user';
    final preferredName = preferredFullName?.trim() ?? '';
    final name = preferredName.isNotEmpty
        ? preferredName
        : displayName.isEmpty
        ? fallbackName
        : displayName;
    final providerIds =
        user.providerData
            .map((provider) => provider.providerId)
            .where((providerId) => providerId.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    return UserProfile(
      uid: user.uid,
      fullName: name.length > 100 ? name.substring(0, 100) : name,
      email: email,
      authProvider: providerIds.isEmpty ? 'password' : providerIds.join(','),
    );
  }
}
