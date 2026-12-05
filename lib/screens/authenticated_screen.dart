import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/services/auth_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/primary_button.dart';

class AuthenticatedScreen extends StatefulWidget {
  const AuthenticatedScreen({super.key, required this.user});

  final User user;

  @override
  State<AuthenticatedScreen> createState() => _AuthenticatedScreenState();
}

class _AuthenticatedScreenState extends State<AuthenticatedScreen> {
  bool _isSigningOut = false;

  String get _displayName {
    final name = widget.user.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return widget.user.email?.split('@').first ?? 'student';
  }

  String get _initials {
    final parts = _displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'S';
    return parts.map((part) => part[0]).join().toUpperCase();
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await AuthService.instance.signOut();
    } on AuthFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign-out could not be completed.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(),
                  const SizedBox(height: 36),
                  CircleAvatar(
                    radius: 36,
                    child: Text(_initials, style: textTheme.headlineSmall),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome, $_displayName',
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  if (widget.user.email != null)
                    Text(widget.user.email!, style: textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text(
                    '${AppConstants.appName} authentication is connected.',
                    style: textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  ValueListenableBuilder<String?>(
                    valueListenable: AuthService.instance.profileSyncWarning,
                    builder: (context, warning, _) => warning == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: MaterialBanner(
                              content: Text(warning),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      AuthService
                                              .instance
                                              .profileSyncWarning
                                              .value =
                                          null,
                                  child: const Text('Dismiss'),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: 'Sign out',
                    icon: Icons.logout_rounded,
                    isLoading: _isSigningOut,
                    onPressed: _signOut,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
