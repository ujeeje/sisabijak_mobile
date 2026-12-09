import 'package:flutter/material.dart';

import '../../../common/utils/tab_slide_route.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../order/screens/simulator_bayar_page.dart';
import '../services/auth_service.dart';
import '../widgets/auth_ui_components.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  final String? initialUsername;

  const LoginPage({super.key, this.initialUsername});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _usernameController;
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(
      text: widget.initialUsername?.trim() ?? '',
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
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

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      _showSnackBar('Username and password are required.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await AuthService.instance.login(
        username: username,
        password: password,
      );
      if (!mounted) return;

      if (res.status && AuthService.instance.isAuthenticated) {
        _showSnackBar(
          res.message.isNotEmpty ? res.message : 'Sign-in successful!',
        );
        final role = res.role ?? AuthService.instance.role;
        final Widget destination = switch (role) {
          'merchant' => const HomeMerchantPage(),
          'admin' => const SimulatorBayarPage(preview: false),
          _ => const HomeConsumerPage(),
        };
        Navigator.pushAndRemoveUntil(
          context,
          buildInitialTabRoute(page: destination),
          (route) => false,
        );
      } else {
        _showSnackBar(
          res.message.isNotEmpty
              ? res.message
              : 'Invalid username or password.',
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Welcome, Eco-Warrior!',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AuthColors.pinePrimary,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Login',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: AuthColors.forestHeading,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 18),
            AuthTextField(
              label: 'Username',
              hintText: 'Input your username',
              controller: _usernameController,
              prefixIcon: Icons.person_outline,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Password',
              hintText: 'Input your password',
              controller: _passwordController,
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _isLoading ? null : _handleLogin(),
            ),
            const SizedBox(height: 20),
            AuthPrimaryButton(
              label: 'Sign In',
              isLoading: _isLoading,
              onPressed: _handleLogin,
            ),
            const SizedBox(height: 16),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AuthColors.black,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterPage(),
                        ),
                      );
                    },
                    child: const Text(
                      'Register here',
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
