import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'core/controllers/theme_controller.dart';
import 'core/controllers/theme_controller_scope.dart';
import 'core/constants/app_constants.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/auth_gate.dart';

class StressLensApp extends StatefulWidget {
  const StressLensApp({super.key, this.authStateStream, this.initialThemeMode});

  @visibleForTesting
  final Stream<User?>? authStateStream;
  final ThemeMode? initialThemeMode;

  @override
  State<StressLensApp> createState() => _StressLensAppState();
}

class _StressLensAppState extends State<StressLensApp> {
  late final ThemeController _themeController = ThemeController(
    initialMode: widget.initialThemeMode ?? ThemeMode.system,
  );

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeController,
      builder: (context, _) => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeController.mode,
        themeAnimationDuration:
            WidgetsBinding
                .instance
                .platformDispatcher
                .accessibilityFeatures
                .disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 260),
        themeAnimationCurve: Curves.easeInOutCubic,
        home: AuthGate(authStateStream: widget.authStateStream),
        routes: AppRoutes.routes,
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark
                ? const SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.light,
                    systemNavigationBarColor: Color(0xFF101C1E),
                    systemNavigationBarIconBrightness: Brightness.light,
                  )
                : const SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.dark,
                    systemNavigationBarColor: Color(0xFFF5F9F8),
                    systemNavigationBarIconBrightness: Brightness.dark,
                  ),
            child: ThemeControllerScope(
              controller: _themeController,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
