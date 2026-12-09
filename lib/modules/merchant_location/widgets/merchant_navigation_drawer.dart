import 'package:flutter/material.dart';

import '../../authentication/services/auth_service.dart';

/// Drawer navigasi yang dibuka dari tombol hamburger di pojok kiri atas
/// halaman Home sesuai desain Figma & spesifikasi Base Platform.
class MerchantNavigationDrawer extends StatelessWidget {
  final VoidCallback onOpenHome;
  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenFullscreenMap;

  const MerchantNavigationDrawer({
    super.key,
    required this.onOpenHome,
    required this.onOpenCatalog,
    required this.onOpenOrders,
    required this.onOpenCart,
    required this.onOpenProfile,
    required this.onOpenFullscreenMap,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SB';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final fullName = user == null
        ? ''
        : '${user.firstName} ${user.lastName}'.trim();
    final name = fullName.isNotEmpty
        ? fullName
        : ((user?.username.trim().isNotEmpty ?? false)
              ? user!.username.trim()
              : 'User');
    final email = user?.email.trim() ?? '';

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            InkWell(
              onTap: () {
                Navigator.of(context).pop();
                onOpenProfile();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFEAF3EC),
                  border: Border(bottom: BorderSide(color: Color(0xFFD6E5DA))),
                ),
                child: Row(
                  children: [
                    // Avatar foto profil consumer (serasi dengan header Home)
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1F6E43), Color(0xFF3E8E5E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initials(name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF18201B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email.isNotEmpty ? email : 'View my profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF55635A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF55635A),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  _DrawerItem(
                    icon: Icons.home_rounded,
                    label: 'Home & Daily Deals',
                    selected: true,
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenHome();
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.map_outlined,
                    label: 'Nearby Partner Map (Fullscreen)',
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenFullscreenMap();
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.storefront_outlined,
                    label: 'Catalog Surplus',
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenCatalog();
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'Orders',
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenOrders();
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Cart & Checkout',
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenCart();
                    },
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

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        size: 21,
        color: selected ? const Color(0xFF11653E) : const Color(0xFF55635A),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: selected ? const Color(0xFF11653E) : const Color(0xFF18201B),
        ),
      ),
      selected: selected,
      selectedTileColor: const Color(0xFFEAF4ED),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18),
      onTap: onTap,
    );
  }
}
