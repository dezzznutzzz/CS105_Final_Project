import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../main/main_screen.dart';
import 'login_screen.dart';
import '../../widgets/wellness_illustration.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.authStateStream});

  final Stream<User?>? authStateStream;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  int _streamGeneration = 0;
  bool _introAnimationFinished = false;

  void _finishIntroAnimation() {
    if (mounted && !_introAnimationFinished) {
      setState(() => _introAnimationFinished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      key: ValueKey(_streamGeneration),
      stream: widget.authStateStream ?? AuthService.instance.userChanges,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 44),
                    const SizedBox(height: 16),
                    const Text(
                      'We could not check your sign-in status. Please try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() => _streamGeneration++),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!_introAnimationFinished ||
            snapshot.connectionState == ConnectionState.waiting) {
          return _IntroScreen(
            animate: !_introAnimationFinished,
            onFinished: _finishIntroAnimation,
          );
        }
        final user = snapshot.data;
        return user == null ? const LoginScreen() : MainScreen(user: user);
      },
    );
  }
}

class _IntroScreen extends StatefulWidget {
  const _IntroScreen({required this.animate, required this.onFinished});

  final bool animate;
  final VoidCallback onFinished;

  @override
  State<_IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<_IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, .55, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _scale = Tween<double>(begin: .78, end: 1)
      .animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, .7, curve: Curves.easeOutBack),
        ),
      );

  @override
  void initState() {
    super.initState();
    if (!widget.animate) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        widget.onFinished();
        return;
      }
      _controller.forward().whenComplete(() {
        if (mounted) widget.onFinished();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const WellnessIllustration(),
        const SizedBox(height: 12),
        Text(
          AppConstants.appName,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontSize: 32,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppConstants.tagline,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Colors.white.withValues(alpha: .94),
          ),
        ),
      ],
    );

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [AppColors.darkHeroStart, AppColors.darkHeroEnd]
                : [AppColors.primary, const Color(0xFF216A66)],
          ),
        ),
        child: Center(
          child: !widget.animate || reduceMotion
              ? content
              : FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(scale: _scale, child: content),
                ),
        ),
      ),
    );
  }
}
