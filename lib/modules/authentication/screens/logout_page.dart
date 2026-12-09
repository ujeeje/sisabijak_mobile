import 'package:flutter/material.dart';

import '../../landing/screens/home_consumer_page.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../landing/screens/landing_guest_page.dart';
import '../../order/models/cart_draft.dart';
import '../../order/screens/simulator_bayar_page.dart';
import '../services/auth_service.dart';
import '../widgets/auth_ui_components.dart';

class LogoutPage extends StatefulWidget {
  const LogoutPage({super.key});

  @override
  State<LogoutPage> createState() => _LogoutPageState();
}

class _LogoutPageState extends State<LogoutPage> {
  bool _isLoading = false;

  String get _username =>
      AuthService.instance.currentUser?.username.trim() ?? '';

  Future<void> _handleConfirmLogout() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await AuthService.instance.logout();
    } catch (_) {
      // AuthService clears the local session even if the server is offline.
    } finally {
      CartDraft.instance.clear();
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('You have logged out.'),
          backgroundColor: AuthColors.pinePrimary,
        ),
      );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LandingGuestPage(skipSplash: true),
      ),
      (_) => false,
    );
  }

  void _handleCancel() {
    if (_isLoading) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }

    final auth = AuthService.instance;
    final Widget destination = !auth.isAuthenticated
        ? const LandingGuestPage(skipSplash: true)
        : switch (auth.role) {
            'merchant' => const HomeMerchantPage(),
            'admin' => const SimulatorBayarPage(preview: false),
            _ => const HomeConsumerPage(),
          };

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final username = _username;

    return AuthScreenScaffold(
      onBackPressed: _handleCancel,
      child: AuthCard(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AuthColors.sageCard,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AuthColors.pinePrimary,
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.logout_rounded,
                size: 28,
                color: AuthColors.forestHeading,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'SEE YOU SOON',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AuthColors.pinePrimary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Logout?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: AuthColors.forestHeading,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Are you sure you want to logout?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AuthColors.inkDark,
              ),
            ),
            if (username.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AuthColors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AuthColors.pinePrimary,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 16,
                      color: AuthColors.pinePrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '@$username',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AuthColors.inkDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            AuthPrimaryButton(
              label: 'Yes, Logout',
              isLoading: _isLoading,
              onPressed: _handleConfirmLogout,
            ),
            const SizedBox(height: 12),
            AuthSecondaryButton(
              label: 'Cancel',
              onPressed: _isLoading ? null : _handleCancel,
            ),
          ],
        ),
      ),
    );
  }
}
