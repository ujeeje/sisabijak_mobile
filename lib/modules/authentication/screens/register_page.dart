import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/auth_ui_components.dart';
import 'login_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? AuthColors.inkDark
              : AuthColors.pinePrimary,
        ),
      );
  }

  void _navigateToLogin({String? initialUsername}) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LoginPage(initialUsername: initialUsername),
      ),
    );
  }

  Future<void> _handleRegister() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (username.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showSnackBar(
        'Username, password, and password confirmation are required.',
        isError: true,
      );
      return;
    }

    if (password.length < 8) {
      _showSnackBar(
        'Password must be at least 8 characters long.',
        isError: true,
      );
      return;
    }

    if (password != confirmPassword) {
      _showSnackBar(
        'Password and password confirmation do not match.',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await AuthService.instance.register(
        username: username,
        password: password,
        passwordConfirm: confirmPassword,
      );
      if (!mounted) return;

      if (res.status) {
        _showSnackBar(
          res.message.isNotEmpty
              ? res.message
              : 'Registration successful! Please sign in.',
        );
        _navigateToLogin(initialUsername: username);
      } else {
        _showSnackBar(
          res.message.isNotEmpty ? res.message : 'Registration failed.',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Could not connect to the server.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScreenScaffold(
      backLabel: '← Back',
      child: AuthCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'JOIN THE MOVEMENT',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AuthColors.pinePrimary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Register',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: AuthColors.forestHeading,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Username',
              hintText: 'Create a username',
              controller: _usernameController,
              prefixIcon: Icons.person_outline,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Password',
              hintText: 'Minimum 8 characters',
              controller: _passwordController,
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Confirm your password',
              hintText: 'Repeat your password',
              controller: _confirmPasswordController,
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _isLoading ? null : _handleRegister(),
            ),
            const SizedBox(height: 18),
            AuthPrimaryButton(
              label: 'Register',
              isLoading: _isLoading,
              onPressed: _handleRegister,
            ),
            const SizedBox(height: 14),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Already have an account? ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AuthColors.black,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _navigateToLogin(),
                    child: const Text(
                      'Login here',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AuthColors.forestHeading,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
