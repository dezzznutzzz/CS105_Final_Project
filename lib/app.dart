import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'core/constants/app_constants.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/auth_gate.dart';

class StressLensApp extends StatelessWidget {
  const StressLensApp({super.key, this.authStateStream});

  @visibleForTesting
  final Stream<User?>? authStateStream;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AuthGate(authStateStream: authStateStream),
      routes: AppRoutes.routes,
    );
  }
}
