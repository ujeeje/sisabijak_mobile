import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/widgets/user_profile_avatar.dart';
import '../../authentication/models/auth_user.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../order/models/cart_draft.dart';

/// Bagian atas halaman Home/Merchant Location sesuai desain Figma terbaru:
/// 1. Baris kontrol atas: tombol Drawer menu (kiri), Search bar (tengah),
///    dan tombol Keranjang belanja dengan badge live dari [CartDraft] (kanan).
/// 2. Baris sapaan pengguna: Avatar bulat, `Hi, <Nama>`, dan pemilih lokasi aktif.
class MerchantLocationHeader extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final String locationLabel;
  final VoidCallback onMenuTap;
  final VoidCallback onLocationTap;
  final VoidCallback onCartTap;
  final VoidCallback? onAvatarTap;
  final bool showLogo;
  final bool showTopBar;

  const MerchantLocationHeader({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.locationLabel,
    required this.onMenuTap,
    required this.onLocationTap,
    required this.onCartTap,
    this.onAvatarTap,
    this.showLogo = false,
    this.showTopBar = true,
  });

  String _resolveDisplayName(AuthUser? user) {
    if (user == null) return 'User';
    final fullName = '${user.firstName} ${user.lastName}'.trim();
    if (fullName.isNotEmpty) return fullName;
    if (user.username.trim().isNotEmpty) return user.username;
    return 'User';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthUser?>(
      valueListenable: AuthService.instance.currentUserNotifier,
      builder: (context, user, _) {
        final displayName = _resolveDisplayName(user);
        final photoUrl = user?.profilePhotoUrl ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showTopBar)
              // Top row: full-width mint bar matching CatalogTopBar
              Container(
                width: double.infinity,
                color: AppColors.figmaMintTopBar,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    if (showLogo)
                      _TopLogoButton(onTap: onMenuTap)
                    else
                      _TopSquareButton(
                        icon: Icons.menu_rounded,
                        tooltip: 'Open navigation menu',
                        onTap: onMenuTap,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.figmaPinePrimary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search,
                              size: 16,
                              color: AppColors.figmaPlaceholderSearch,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchController,
                                onChanged: onSearchChanged,
                                onSubmitted: (query) {
                                  final trimmed = query.trim();
                                  if (trimmed.isEmpty) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CatalogPage(initialQuery: trimmed),
                                    ),
                                  );
                                },
                                textInputAction: TextInputAction.search,
                                cursorColor: AppColors.figmaWhite,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.figmaWhite,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search here',
                                  hintStyle: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.figmaPlaceholderSearch,
                                  ),
                                  suffixIcon: searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: AppColors
                                                .figmaPlaceholderSearch,
                                          ),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          onPressed: onClearSearch,
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ListenableBuilder(
                      listenable: CartDraft.instance,
                      builder: (context, _) {
                        final int totalQty = CartDraft.instance.items.fold(
                          0,
                          (sum, item) => sum + item.quantity,
                        );

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _TopSquareButton(
                              icon: Icons.shopping_cart_outlined,
                              tooltip: 'Open Cart',
                              onTap: onCartTap,
                            ),
                            if (totalQty > 0)
                              Positioned(
                                top: -5,
                                right: -5,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 19,
                                    minHeight: 19,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.figmaForestBrand,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    totalQty > 99 ? '99+' : '$totalQty',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            // Baris 2: Avatar + Sapaan + Lokasi Aktif
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  InkWell(
                    onTap: onAvatarTap,
                    borderRadius: BorderRadius.circular(24),
                    child: UserProfileAvatar(
                      displayName: displayName,
                      photoUrl: photoUrl,
                      size: 44,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi, $displayName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7770),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        InkWell(
                          onTap: onLocationTap,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  color: Color(0xFF11653E),
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    locationLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF18201B),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 17,
                                  color: Color(0xFF5D6B62),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TopSquareButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TopSquareButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.figmaPinePrimary,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 38,
            height: 36,
            child: Icon(icon, color: AppColors.figmaWhite, size: 19),
          ),
        ),
      ),
    );
  }
}

class _TopLogoButton extends StatelessWidget {
  final VoidCallback onTap;

  const _TopLogoButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Open navigation menu',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Image.asset(
              'assets/images/tinysisabijaklogo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.eco_outlined, color: Color(0xFF315438)),
            ),
          ),
        ),
      ),
    );
  }
}
