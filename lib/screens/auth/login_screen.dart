import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../widgets/auth_hero.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/auth_section_heading.dart';
import '../../widgets/entrance_animation.dart';
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/auth_bottom_decoration.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _passwordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) =>
      value == null || value.isEmpty ? 'Enter your password' : null;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _runAuth(
    Future<void> Function() operation, {
    String? successMessage,
  }) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await operation();
      if (mounted && successMessage != null) _showMessage(successMessage);
    } on AuthFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await _runAuth(() async {
      await AuthService.instance.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
    });
  }

  Future<void> _continueWithGoogle() => _runAuth(() async {
    await AuthService.instance.signInWithGoogle();
  });

  Future<void> _forgotPassword() async {
    final resetController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final resetFormKey = GlobalKey<FormState>();

    try {
      final email = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reset password'),
          content: Form(
            key: resetFormKey,
            child: TextFormField(
              controller: resetController,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.send,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: _validateEmail,
              onFieldSubmitted: (_) {
                if (resetFormKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, resetController.text.trim());
                }
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (resetFormKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, resetController.text.trim());
                }
              },
              child: const Text('Send email'),
            ),
          ],
        ),
      );

      if (!mounted || email == null) return;
      await _runAuth(
        () => AuthService.instance.sendPasswordResetEmail(email),
        successMessage:
            'If an account uses that email, a password reset link has been sent.',
      );
    } finally {
      resetController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.viewPaddingOf(context).bottom + 8,
            child: const AuthBottomDecoration(),
          ),
          Column(
            children: [
              const AuthHero(),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(30, 14, 30, 30),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight > 38
                                  ? constraints.maxHeight - 38
                                  : 0,
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const AuthSectionHeading(
                                    title: 'Welcome Back',
                                  ),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 80),
                                    child: AuthTextField(
                                      controller: _emailController,
                                      label: 'Email address',
                                      hintText: 'dezzryl.v@gmail.com',
                                      prefixIcon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      validator: _validateEmail,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 150),
                                    child: AuthTextField(
                                      controller: _passwordController,
                                      label: 'Password',
                                      hintText: 'admin123',
                                      prefixIcon: Icons.lock_outline_rounded,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      obscureText: !_passwordVisible,
                                      onToggleObscure: () => setState(
                                        () => _passwordVisible =
                                            !_passwordVisible,
                                      ),
                                      onFieldSubmitted: (_) => _submit(),
                                      validator: _validatePassword,
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _isLoading
                                          ? null
                                          : _forgotPassword,
                                      child: const Text('Forgot password?'),
                                    ),
                                  ),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 220),
                                    child: PrimaryButton(
                                      isLoading: _isLoading,
                                      label: 'Login',
                                      onPressed: _submit,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 18),
                                    child: _AuthDivider(),
                                  ),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 290),
                                    child: GoogleSignInButton(
                                      isLoading: _isLoading,
                                      onPressed: _continueWithGoogle,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 350),
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          'New to StressLens? ',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pushNamed(
                                            context,
                                            AppRoutes.signup,
                                          ),
                                          child: const Text('Create account'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthDivider extends StatelessWidget {
  const _AuthDivider();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Divider()),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'or continue with',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      const Expanded(child: Divider()),
    ],
  );
}
