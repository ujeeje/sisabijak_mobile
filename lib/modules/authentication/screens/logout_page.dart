import 'package:flutter/material.dart';
import '../../landing/screens/landing_guest_page.dart';
import '../services/auth_service.dart';
import '../widgets/auth_ui_components.dart';

class LogoutPage extends StatefulWidget {
  const LogoutPage({super.key});

  @override
  State<LogoutPage> createState() => _LogoutPageState();
}

class _LogoutPageState extends State<LogoutPage> {
  bool _isLoading = false;

  Future<void> _handleConfirmLogout() async {
    setState(() => _isLoading = true);
    try {
      await AuthService.instance.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LandingGuestPage()),
        (route) => false,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleCancel() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LandingGuestPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawUsername = AuthService.instance.currentUser?.username.trim();
    final displayUsername =
        (rawUsername != null && rawUsername.isNotEmpty)
            ? rawUsername
            : 'username';

    return AuthScreenScaffold(
      onBackPressed: _handleCancel,
      child: AuthCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AuthColors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AuthColors.pinePrimary,
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.logout,
                size: 28,
                color: AuthColors.forestHeading,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'SEE YOU SOON',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AuthColors.pinePrimary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
            const Text(
              'Are you sure you want to logout?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AuthColors.black,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                  const SizedBox(width: 8),
                  Text(
                    '@$displayUsername',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AuthColors.inkDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AuthPrimaryButton(
              label: 'Yes, Logout',
              isLoading: _isLoading,
              onPressed: _handleConfirmLogout,
            ),
            const SizedBox(height: 10),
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
