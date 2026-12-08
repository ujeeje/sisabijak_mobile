import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../authentication/services/auth_service.dart';
import '../../order/models/cart_draft.dart';

/// Header bagian atas halaman Merchant Location sesuai desain Figma:
/// - Avatar bulat user
/// - Sapaan "Halo, `<Nama>`"
/// - Pemilih lokasi interaktif ("Depok, Jawa Barat v")
/// - Tombol keranjang belanja dengan badge jumlah item live dari [CartDraft]
class MerchantLocationHeader extends StatelessWidget {
  final String locationLabel;
  final VoidCallback onLocationTap;
  final VoidCallback onCartTap;
  final VoidCallback? onAvatarTap;
  final bool showCart;

  const MerchantLocationHeader({
    super.key,
    required this.locationLabel,
    required this.onLocationTap,
    required this.onCartTap,
    this.onAvatarTap,
    this.showCart = true,
  });

  String _resolveDisplayName() {
    final user = AuthService.instance.currentUser;
    if (user == null) return 'Hina Chono';
    final fullName = '${user.firstName} ${user.lastName}'.trim();
    if (fullName.isNotEmpty) return fullName;
    if (user.username.trim().isNotEmpty) return user.username;
    return 'Sobat SisaBijak';
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SB';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _resolveDisplayName();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Avatar user
        InkWell(
          onTap: onAvatarTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFE5EFE8), Color(0xFFC8E2CF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(displayName),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Sapaan & Dropdown Lokasi
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7770),
                  ),
                  children: [
                    const TextSpan(text: 'Halo, '),
                    TextSpan(
                      text: displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3E4A43),
                      ),
                    ),
                  ],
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
                        color: AppColors.primary,
                        size: 17,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A221D),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 19,
                        color: Color(0xFF546159),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showCart) ...[
          const SizedBox(width: 10),

          // Cart button with a live item-count badge.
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
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    elevation: 2,
                    shadowColor: Colors.black.withValues(alpha: 0.12),
                    child: InkWell(
                      onTap: onCartTap,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE7ECE9)),
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: Color(0xFF1D2620),
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                  if (totalQty > 0)
                    Positioned(
                      top: -5,
                      right: -5,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F6E43),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          totalQty > 99 ? '99+' : '$totalQty',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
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
      ],
    );
  }
}
