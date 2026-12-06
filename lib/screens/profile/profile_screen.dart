import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/controllers/theme_controller_scope.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/firestore_service.dart';
import '../../models/user_profile.dart';
import 'about_model_screen.dart';
import '../../widgets/dialogs/logout_confirmation_sheet.dart';
import '../../widgets/entrance_animation.dart';
import '../../widgets/profile/profile_header.dart';
import '../../widgets/profile/profile_menu_tile.dart';
import '../../widgets/profile/profile_section.dart';
import '../../widgets/settings/appearance_settings_sheet.dart';

String _themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.light => 'Light',
  ThemeMode.dark => 'Dark',
  ThemeMode.system => 'System default',
};

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late UserProfile _profile = widget.profile;
  DateTime? _accountCreatedAt;
  bool _isSigningOut = false;
  bool _isLogoutPromptOpen = false;

  @override
  void initState() {
    super.initState();
    _accountCreatedAt = widget.profile.accountCreatedAt;
    _loadCachedProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final profileChanged =
        oldWidget.profile.uid != widget.profile.uid ||
        oldWidget.profile.fullName != widget.profile.fullName ||
        oldWidget.profile.email != widget.profile.email ||
        oldWidget.profile.authProvider != widget.profile.authProvider;
    if (!profileChanged) return;

    setState(() {
      _profile = widget.profile;
      _accountCreatedAt = widget.profile.accountCreatedAt;
    });
    if (oldWidget.profile.uid != widget.profile.uid) {
      _loadCachedProfile();
    }
  }

  Future<void> _loadCachedProfile() async {
    try {
      final cached = await FirestoreService.instance.getCachedUserProfile(
        _profile.uid,
      );
      if (!mounted || cached == null) return;

      final cachedName = cached['fullName'];
      final cachedEmail = cached['email'];
      final cachedProvider = cached['authProvider'];
      final cachedCreatedAt = cached['createdAt'];
      final createdAt = cachedCreatedAt is Timestamp
          ? cachedCreatedAt.toDate()
          : _accountCreatedAt;
      final updated = _profile.copyWith(
        fullName: cachedName is String && cachedName.trim().isNotEmpty
            ? cachedName.trim()
            : null,
        email: cachedEmail is String && cachedEmail.trim().isNotEmpty
            ? cachedEmail.trim()
            : null,
        authProvider: cachedProvider is String && cachedProvider.isNotEmpty
            ? cachedProvider
            : null,
      );
      if (updated.fullName != _profile.fullName ||
          updated.email != _profile.email ||
          updated.authProvider != _profile.authProvider ||
          createdAt != _accountCreatedAt) {
        setState(() {
          _profile = updated;
          _accountCreatedAt = createdAt;
        });
      }
    } catch (_) {
      // Render the profile using cached Firebase Authentication data.
    }
  }

  Future<void> _requestSignOut() async {
    if (_isSigningOut || _isLogoutPromptOpen) return;
    setState(() => _isLogoutPromptOpen = true);
    bool confirmed;
    try {
      confirmed = await showLogoutConfirmationSheet(context);
    } finally {
      if (mounted) setState(() => _isLogoutPromptOpen = false);
    }
    if (!confirmed || !mounted || _isSigningOut) return;

    setState(() => _isSigningOut = true);
    try {
      await AuthService.instance.signOut();
      // AuthGate observes the Firebase state change and returns to Login.
    } on AuthFailure catch (error) {
      if (mounted) _showError(error.message);
    } catch (_) {
      if (mounted) _showError('Sign-out could not be completed. Try again.');
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showInformationSheet({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool fillWidth = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _InformationSheet(
        title: title,
        icon: icon,
        fillWidth: fillWidth,
        children: children,
      ),
    );
  }

  void _showPersonalInformation() => _showInformationSheet(
    title: 'Personal information',
    icon: Icons.person_outline_rounded,
    fillWidth: true,
    children: [
      _DetailRow(label: 'Full name', value: _profile.fullName),
      _DetailRow(
        label: 'Email address',
        value: _profile.email.isEmpty ? 'Unavailable' : _profile.email,
      ),
      _DetailRow(
        label: 'Account created',
        value: _formatDate(_accountCreatedAt),
      ),
    ],
  );

  void _showSecurityInformation() => _showInformationSheet(
    title: 'Sign-in and security',
    icon: Icons.shield_outlined,
    children: [
      _DetailRow(
        label: 'Sign-in method',
        value: _providerLabel(_profile.authProvider),
      ),
      const SizedBox(height: 12),
      Text(
        'Your account sign-in is managed by Firebase Authentication. StressLens does not display or store your password in the profile screen.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );

  void _showAbout() => _showInformationSheet(
    title: 'About StressLens',
    icon: Icons.spa_outlined,
    children: [
      Text(
        'StressLens is an educational student wellness project designed to help students reflect on factors associated with stress in study and daily life.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      const SizedBox(height: 12),
      Text(
        'It is not a diagnostic tool or a replacement for professional support.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );

  void _showPrivacy() => _showInformationSheet(
    title: 'Privacy information',
    icon: Icons.lock_outline_rounded,
    children: [
      Text(
        'StressLens uses Firebase Authentication to manage account access. Firestore stores the profile information associated with your account, such as your name, email address, sign-in provider, and account timestamps.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 12),
      Text(
        'Stress assessment history is not implemented in this phase. Do not enter sensitive health information into the app.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            EntranceAnimation(child: ProfileHeader(profile: _profile)),
            const SizedBox(height: 28),
            EntranceAnimation(
              delay: const Duration(milliseconds: 80),
              child: ProfileSection(
                title: 'Account',
                children: [
                  ProfileMenuTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Personal information',
                    subtitle: 'Name, email, and account date',
                    onTap: _showPersonalInformation,
                  ),
                  ProfileMenuTile(
                    icon: Icons.shield_outlined,
                    title: 'Sign-in and security',
                    subtitle: _providerLabel(_profile.authProvider),
                    onTap: _showSecurityInformation,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            EntranceAnimation(
              delay: const Duration(milliseconds: 150),
              child: ProfileSection(
                title: 'About the app',
                children: [
                  ProfileMenuTile(
                    icon: Icons.info_outline_rounded,
                    title: 'About StressLens',
                    subtitle: 'Student wellness project',
                    onTap: _showAbout,
                  ),
                  ProfileMenuTile(
                    icon: Icons.psychology_outlined,
                    title: 'About Model',
                    subtitle: 'Explore the intelligence behind StressLens',
                    onTap: _openAboutModel,
                  ),
                  ProfileMenuTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy information',
                    subtitle: 'How account information is used',
                    onTap: _showPrivacy,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            EntranceAnimation(
              delay: const Duration(milliseconds: 185),
              child: ProfileSection(
                title: 'Preferences',
                children: [
                  AnimatedBuilder(
                    animation: ThemeControllerScope.of(context),
                    builder: (context, _) => ProfileMenuTile(
                      icon: Icons.palette_outlined,
                      title: 'Appearance',
                      subtitle:
                          'Customize how StressLens looks · ${_themeModeLabel(ThemeControllerScope.of(context).mode)}',
                      onTap: () => showAppearanceSettingsSheet(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isSigningOut || _isLogoutPromptOpen
                    ? null
                    : _requestSignOut,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: colors.error,
                  side: BorderSide(color: colors.error.withValues(alpha: .42)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: _isSigningOut
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.error,
                        ),
                      )
                    : const Icon(Icons.logout_rounded),
                label: Text(_isSigningOut ? 'Signing out…' : 'Sign out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAboutModel() {
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, secondaryAnimation) =>
            const AboutModelScreen(),
        transitionsBuilder: (_, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(.04, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  static String _providerLabel(String providerIds) {
    if (providerIds.trim().isEmpty) return 'Unavailable';
    return providerIds
        .split(',')
        .map((id) {
          switch (id.trim()) {
            case 'google.com':
              return 'Google';
            case 'password':
              return 'Email and password';
            default:
              return id.trim();
          }
        })
        .toSet()
        .join(', ');
  }

  static String _formatDate(DateTime? date) {
    if (date == null) return 'Unavailable';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _InformationSheet extends StatelessWidget {
  const _InformationSheet({
    required this.title,
    required this.icon,
    required this.children,
    this.fillWidth = false,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: colors.primary),
        ),
        const SizedBox(height: 14),
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 18),
        ...children,
      ],
    );
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: fillWidth
              ? SizedBox(width: constraints.maxWidth, child: content)
              : content,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          SelectableText(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
