import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/auth_section_heading.dart';
import '../../widgets/auth_hero.dart';
import '../../widgets/entrance_animation.dart';
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/password_rule_checklist.dart';
import '../../widgets/auth_bottom_decoration.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter your full name';
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Create a password';
    if (value.length < 6) return 'Use at least 6 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value)) {
      return 'Include at least one letter';
    }
    if (!RegExp(r'\d').hasMatch(value)) {
      return 'Include at least one number';
    }
    return null;
  }

  String? _validatePasswordConfirmation(String? value) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != _passwordController.text) return 'Passwords do not match';
    return null;
  }

  List<PasswordRequirement> get _passwordRequirements {
    final password = _passwordController.text;
    return [
      PasswordRequirement(
        label: 'At least 6 characters',
        isMet: password.length >= 6,
      ),
      PasswordRequirement(
        label: 'At least one letter',
        isMet: RegExp(r'[A-Za-z]').hasMatch(password),
      ),
      PasswordRequirement(
        label: 'At least one number',
        isMet: RegExp(r'\d').hasMatch(password),
      ),
    ];
  }

  bool get _passwordsMatch =>
      _confirmPasswordController.text.isNotEmpty &&
      _confirmPasswordController.text == _passwordController.text;

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      await AuthService.instance.createAccount(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Account creation could not be completed. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final user = await AuthService.instance.signInWithGoogle();
      if (mounted && user != null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google sign-in could not be completed. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
              const AuthHero(
                compact: true,
                subtitle: 'A gentle first step toward well-being.',
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(28, 12, 28, 30),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight > 30
                                  ? constraints.maxHeight - 30
                                  : 0,
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const AuthSectionHeading(
                                    title: 'Create Account',
                                  ),
                                  EntranceAnimation(
                                    child: AuthTextField(
                                      controller: _nameController,
                                      label: 'Full name',
                                      hintText: 'John Doe',
                                      prefixIcon: Icons.person_outline_rounded,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [AutofillHints.name],
                                      validator: _validateName,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 60),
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
                                  const SizedBox(height: 12),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 120),
                                    child: AuthTextField(
                                      controller: _passwordController,
                                      label: 'Password',
                                      hintText: 'admin123',
                                      prefixIcon: Icons.lock_outline_rounded,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.newPassword,
                                      ],
                                      obscureText: !_passwordVisible,
                                      onChanged: (_) => setState(() {}),
                                      onToggleObscure: () => setState(
                                        () => _passwordVisible =
                                            !_passwordVisible,
                                      ),
                                      validator: _validatePassword,
                                    ),
                                  ),
                                  PasswordRuleChecklist(
                                    requirements: _passwordRequirements,
                                  ),
                                  const SizedBox(height: 12),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 180),
                                    child: AuthTextField(
                                      controller: _confirmPasswordController,
                                      label: 'Confirm password',
                                      hintText: 'Repeat your password',
                                      prefixIcon: Icons.lock_reset_rounded,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.newPassword,
                                      ],
                                      obscureText: !_confirmPasswordVisible,
                                      onChanged: (_) => setState(() {}),
                                      onToggleObscure: () => setState(
                                        () => _confirmPasswordVisible =
                                            !_confirmPasswordVisible,
                                      ),
                                      onFieldSubmitted: (_) => _submit(),
                                      validator: _validatePasswordConfirmation,
                                    ),
                                  ),
                                  PasswordRuleChecklist(
                                    requirements: [
                                      PasswordRequirement(
                                        label: 'Passwords match',
                                        isMet: _passwordsMatch,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 240),
                                    child: PrimaryButton(
                                      isLoading: _isSubmitting,
                                      label: 'Sign up',
                                      onPressed: _submit,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: _SignupDivider(),
                                  ),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 300),
                                    child: GoogleSignInButton(
                                      isLoading: _isSubmitting,
                                      onPressed: _continueWithGoogle,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  EntranceAnimation(
                                    delay: const Duration(milliseconds: 350),
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          'Already have an account? ',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                        TextButton(
                                          onPressed: _isSubmitting
                                              ? null
                                              : () {
                                                  if (Navigator.of(
                                                    context,
                                                  ).canPop()) {
                                                    Navigator.of(context).pop();
                                                  } else {
                                                    Navigator.pushReplacementNamed(
                                                      context,
                                                      AppRoutes.login,
                                                    );
                                                  }
                                                },
                                          child: const Text('Sign in'),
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

class _SignupDivider extends StatelessWidget {
  const _SignupDivider();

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
