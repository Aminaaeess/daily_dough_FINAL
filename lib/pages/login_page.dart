import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../theme/app_colors.dart';

// ============================================================
// LOGIN / SIGN UP PAGE
// One screen that switches between "Log in" and "Sign up".
// After success, the auth stream in DailyDoughApp shows the app.
// ============================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isSignUp = false;
  bool isBusy = false;
  bool hidePassword = true;
  String? errorText;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => errorText = 'Enter your email and password.');
      return;
    }
    if (isSignUp && password.length < 6) {
      setState(() => errorText = 'Password must be at least 6 characters.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      isBusy = true;
      errorText = null;
    });

    try {
      if (isSignUp) {
        await AuthService.signUp(
          name: nameController.text,
          email: email,
          password: password,
        );
      } else {
        await AuthService.signIn(email: email, password: password);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => errorText = AuthService.messageFor(e));
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      setState(() => errorText = 'Enter your email first, then tap again.');
      return;
    }

    try {
      await AuthService.sendPasswordReset(email);
      if (!mounted) return;
      setState(() => errorText = null);
      showCupertinoDialog(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Check your email'),
          content: Text('We sent a password reset link to $email.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => errorText = AuthService.messageFor(e));
    }
  }

  void toggleMode() {
    setState(() {
      isSignUp = !isSignUp;
      errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // LOGO
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        CupertinoIcons.checkmark_alt,
                        size: 38,
                        color: Color(0xFF171717),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  Text(
                    isSignUp ? 'Create account' : 'Welcome back',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    isSignUp
                        ? 'Start planning your little things.'
                        : 'Log in to see your tasks.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.secondary,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // FIELDS
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        if (isSignUp) ...[
                          _Field(
                            controller: nameController,
                            placeholder: 'Name',
                            icon: CupertinoIcons.person,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                          ),
                          const Divider(height: 1),
                        ],
                        _Field(
                          controller: emailController,
                          placeholder: 'Email',
                          icon: CupertinoIcons.mail,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                        ),
                        const Divider(height: 1),
                        _Field(
                          controller: passwordController,
                          placeholder: 'Password',
                          icon: CupertinoIcons.lock,
                          obscureText: hidePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => submit(),
                          autofillHints: [
                            isSignUp
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          suffix: CupertinoButton(
                            padding: const EdgeInsets.only(right: 12),
                            minimumSize: Size.zero,
                            onPressed: () =>
                                setState(() => hidePassword = !hidePassword),
                            child: Icon(
                              hidePassword
                                  ? CupertinoIcons.eye
                                  : CupertinoIcons.eye_slash,
                              size: 19,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (!isSignUp)
                    Align(
                      alignment: Alignment.centerRight,
                      child: CupertinoButton(
                        padding: const EdgeInsets.only(top: 10, bottom: 4),
                        minimumSize: Size.zero,
                        onPressed: isBusy ? null : forgotPassword,
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ),

                  if (errorText != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.red.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.exclamationmark_circle,
                            size: 18,
                            color: AppColors.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              errorText!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // SUBMIT
                  CupertinoButton(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    onPressed: isBusy ? null : submit,
                    child: isBusy
                        ? const CupertinoActivityIndicator(
                            color: Color(0xFF171717),
                          )
                        : Text(
                            isSignUp ? 'Sign up' : 'Log in',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF171717),
                            ),
                          ),
                  ),

                  const SizedBox(height: 18),

                  // SWITCH MODE
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isSignUp
                            ? 'Already have an account?'
                            : 'New to Daily Dough?',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.secondary,
                        ),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.only(left: 6),
                        minimumSize: Size.zero,
                        onPressed: isBusy ? null : toggleMode,
                        child: Text(
                          isSignUp ? 'Log in' : 'Sign up',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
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

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final Widget? suffix;

  const _Field({
    required this.controller,
    required this.placeholder,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      autofillHints: autofillHints,
      autocorrect: false,
      enableSuggestions: !obscureText,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      style: const TextStyle(fontSize: 15, color: AppColors.text),
      placeholderStyle: const TextStyle(
        fontSize: 15,
        color: Color(0xFF9A9A9A),
      ),
      decoration: const BoxDecoration(),
      prefix: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Icon(icon, size: 19, color: AppColors.text),
      ),
      suffix: suffix,
    );
  }
}
