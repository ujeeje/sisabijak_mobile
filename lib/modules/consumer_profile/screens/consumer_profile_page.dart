import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../authentication/screens/logout_page.dart';
import 'edit_profile_page.dart';

class ConsumerProfilePage extends StatefulWidget {
  const ConsumerProfilePage({super.key});

  @override
  State<ConsumerProfilePage> createState() => _ConsumerProfilePageState();
}

class _ConsumerProfilePageState extends State<ConsumerProfilePage> {
  static const green = Color(0xFF405C40);
  static const darkGreen = Color(0xFF315438);
  static const paleGreen = Color(0xFFE8F0E5);

  bool isLoading = true;
  String? errorMessage;
  Map<String, dynamic> profile = {};

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  Map<String, dynamic> asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  dynamic findValue(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      if (source.containsKey(key) && source[key] != null) {
        return source[key];
      }
    }
    return null;
  }

  Future<void> fetchProfile() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await AuthService.instance.get(ApiEndpoints.profile);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Gagal mengambil profil (${response.statusCode}).');
      }

      final decoded = jsonDecode(response.body);
      final root = asMap(decoded);

      final data = asMap(
        findValue(root, ['profile', 'data', 'consumer_profile']),
      );

      if (!mounted) return;

      setState(() {
        profile = data.isNotEmpty ? data : root;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  String get username {
    final value = findValue(profile, ['username']);
    if (value?.toString().isNotEmpty == true) return value.toString();
    return AuthService.instance.currentUser?.username ?? '-';
  }

  String get email {
    final value = findValue(profile, ['email']);
    if (value?.toString().isNotEmpty == true) return value.toString();
    return AuthService.instance.currentUser?.email ?? '-';
  }

  String get phoneNumber {
    final value = findValue(profile, ['phone_number', 'phone']);
    return value?.toString().isNotEmpty == true ? value.toString() : '-';
  }

  String statValue(List<String> keys, {String suffix = ''}) {
    final value = findValue(profile, keys);
    if (value == null) return '0$suffix';
    return '$value$suffix';
  }

  Widget statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: paleGreen,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, color: darkGreen, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11)),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget infoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: green, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.eco, color: darkGreen),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Text(
                        '‹ Back to Home',
                        style: TextStyle(fontSize: 11, color: darkGreen),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.notifications_none),
                    const SizedBox(width: 15),
                    const Icon(Icons.shopping_cart_outlined),
                  ],
                ),
                const SizedBox(height: 25),
                const Text(
                  'Profil Saya',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Kelola informasi dan aktivitas akun Anda.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 22),

                if (isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(35),
                      child: CircularProgressIndicator(color: green),
                    ),
                  )
                else if (errorMessage != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                        TextButton(
                          onPressed: fetchProfile,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: paleGreen,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 35,
                          backgroundColor: green,
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          username,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: darkGreen,
                          ),
                        ),
                        Text(email, style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 5),
                        const Text(
                          'Consumer',
                          style: TextStyle(
                            color: darkGreen,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Informasi Akun',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  infoRow('Username', username, Icons.person_outline),
                  infoRow('Email', email, Icons.email_outlined),
                  infoRow('Nomor Telepon', phoneNumber, Icons.phone_outlined),
                  const SizedBox(height: 18),
                  const Text(
                    'Statistik Saya',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
                  statCard(
                    'Pesanan Selesai',
                    statValue(['total_orders_completed']),
                    Icons.shopping_bag_outlined,
                  ),
                  const SizedBox(height: 10),
                  statCard(
                    'Total Uang Dihemat',
                    statValue(['total_money_saved'], suffix: ' Rp'),
                    Icons.savings_outlined,
                  ),
                  const SizedBox(height: 10),
                  statCard(
                    'Emisi CO₂ Dicegah',
                    statValue(['total_co2_prevented'], suffix: ' kg'),
                    Icons.eco_outlined,
                  ),
                ],

                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfilePage(),
                        ),
                      );
                      if (result == true) fetchProfile();
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profil'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkGreen,
                      side: const BorderSide(color: green),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LogoutPage()),
                      );
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
