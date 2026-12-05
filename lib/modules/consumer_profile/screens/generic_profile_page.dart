import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../authentication/screens/logout_page.dart';
import '../../authentication/services/auth_service.dart';
import '../../landing/screens/home_consumer_page.dart';

class GenericProfilePage extends StatelessWidget {
  final String? title;

  const GenericProfilePage({super.key, this.title});

  void _handleLogout(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LogoutPage()),
    );
  }

  void _openDashboard(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeConsumerPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final username = user?.username ?? 'Pengguna';
    final email = user?.email ?? 'Email belum tersedia';
    final pageTitle = title ?? 'Profil Pengguna';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      appBar: AppBar(
        title: Text(pageTitle),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),

            const CircleAvatar(
              radius: 48,
              backgroundColor: Color(0xFFDCEBD8),
              child: Icon(Icons.person, size: 55, color: Color(0xFF294B2E)),
            ),

            const SizedBox(height: 18),

            Text(
              username,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF263B29),
              ),
            ),

            const SizedBox(height: 5),

            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),

            const SizedBox(height: 30),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE4EBDD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'INFORMASI AKUN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF64816A),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Username',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    username,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const Divider(height: 25),

                  const Text(
                    'Email',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    email,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => _openDashboard(context),
                icon: const Icon(Icons.dashboard_outlined),
                label: const Text('Dashboard Customer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF294B2E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _handleLogout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Log Out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
