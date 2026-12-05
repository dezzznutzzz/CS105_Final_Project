import 'package:flutter/material.dart';

import '../../screens/auth/login_screen.dart';
import '../../screens/auth/signup_screen.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const signup = '/signup';

  static Map<String, WidgetBuilder> get routes => {
    login: (_) => const LoginScreen(),
    signup: (_) => const SignupScreen(),
  };
}
