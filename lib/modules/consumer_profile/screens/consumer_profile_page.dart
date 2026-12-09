import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../common/constants/api_endpoints.dart';
import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../authentication/services/auth_service.dart';
import '../../authentication/screens/logout_page.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../../common/widgets/user_profile_avatar.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../../order/screens/merchant_orders_page.dart';
import '../../order/screens/my_orders_page.dart';
import '../widgets/consumer_profile_header.dart';
import 'edit_profile_page.dart';

class ConsumerProfilePage extends StatefulWidget {
  final bool isMerchant;
  final bool isAdmin;

  const ConsumerProfilePage({
    super.key,
    this.isMerchant = false,
    this.isAdmin = false,
  });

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
      final endpoint = (widget.isMerchant || widget.isAdmin)
          ? ApiEndpoints.accountProfile
          : ApiEndpoints.profile;
      final response = await AuthService.instance.get(endpoint);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Could not load profile (${response.statusCode}).');
      }

      final decoded = jsonDecode(response.body);
      final root = asMap(decoded);

      final data = asMap(
        findValue(root, ['profile', 'data', 'consumer_profile', 'user']),
      );

      if (!mounted) return;

      setState(() {
        profile = data.isNotEmpty ? {...root, ...data} : root;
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

  String get profilePhotoUrl {
    final value = findValue(profile, ['profile_photo_url']);
    if (value != null && value.toString().trim().isNotEmpty) {
      return value.toString().trim();
    }
    return AuthService.instance.currentUser?.profilePhotoUrl ?? '';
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

  void openConsumerTab(int index) {
    if (index == 3) return;
    final page = widget.isMerchant
        ? switch (index) {
            0 => const HomeMerchantPage(),
            1 => const MyProductsPage(),
            2 => const MerchantOrdersPage(),
            _ => null,
          }
        : switch (index) {
            0 => const HomeConsumerPage(),
            1 => const CatalogPage(),
            2 => const MyOrdersPage(),
            _ => null,
          };
    if (page != null) {
      Navigator.pushReplacement(
        context,
        buildBottomTabSlideRoute(page: page, fromIndex: 3, toIndex: index),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            if (widget.isAdmin)
              Container(
                width: double.infinity,
                color: AppColors.figmaMintTopBar,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 2,
                        ),
                        child: Text(
                          '← Back',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SisaBijakBrandMark(size: 30, borderRadius: 8),
                        SizedBox(width: 8),
                        Text(
                          'SisaBijak',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.figmaForestBrand,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              ConsumerProfileHeader(showLogout: widget.isMerchant),
            Expanded(
              child: RefreshIndicator(
                onRefresh: fetchProfile,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isAdmin ? 'Admin profile' : 'My profile',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: darkGreen,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.isAdmin
                            ? 'Manage your admin profile photo and account settings.'
                            : 'View your orders and your impact on reducing food waste.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF404840),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (isLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(36),
                            child: CircularProgressIndicator(color: green),
                          ),
                        )
                      else if (errorMessage != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                              ),
                              const SizedBox(height: 8),
                              Text(errorMessage!, textAlign: TextAlign.center),
                              TextButton(
                                onPressed: fetchProfile,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF9DBE9B), Color(0xFFD9E8D6)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  UserProfileAvatar(
                                    displayName: username,
                                    photoUrl: profilePhotoUrl,
                                    size: 58,
                                    darkVariant: true,
                                    borderColor: Colors.white,
                                    borderWidth: 2,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _profileIdentity(
                                            'Username',
                                            username,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _profileIdentity(
                                            widget.isAdmin
                                                ? 'Role'
                                                : 'Phone number',
                                            widget.isAdmin
                                                ? 'Admin'
                                                : (phoneNumber == '-'
                                                      ? 'Not provided'
                                                      : phoneNumber),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (!widget.isAdmin) ...[
                                const Divider(
                                  height: 22,
                                  color: Color(0x55708A70),
                                ),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Completed orders',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: darkGreen,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      statValue(['total_orders_completed']),
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: darkGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: paleGreen,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Account settings',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: darkGreen,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Update your photo, details, or password.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF536653),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 42,
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditProfilePage(
                                          isMerchant: widget.isMerchant,
                                          isAdmin: widget.isAdmin,
                                        ),
                                      ),
                                    );
                                    if (result == true) fetchProfile();
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.black,
                                    backgroundColor: Colors.white,
                                    side: const BorderSide(color: darkGreen),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                  child: const Text(
                                    'Edit profile',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                height: 42,
                                child: FilledButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const LogoutPage(),
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.figmaDangerRed,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                  child: const Text(
                                    'Logout',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.isAdmin
          ? null
          : widget.isMerchant
          ? MerchantBottomNav(currentIndex: 3, onTap: openConsumerTab)
          : ConsumerBottomNav(currentIndex: 3, onTap: openConsumerTab),
    );
  }

  Widget _profileIdentity(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 10, color: darkGreen)),
      const SizedBox(height: 4),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: darkGreen,
        ),
      ),
    ],
  );
}
