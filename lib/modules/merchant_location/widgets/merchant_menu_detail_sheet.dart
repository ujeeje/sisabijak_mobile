import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../order/models/cart_draft.dart';
import '../models/merchant_menu_item.dart';
import '../utils/location_utils.dart';

/// Modal bottom sheet detail menu sesuai desain Figma terbaru:
/// - Foto hero rounded dengan tombol tutup (X) di kanan atas & badge oranye `Save XX%` di kiri bawah
/// - Judul menu, ikon toko + nama merchant · jarak + rating bintang kuning
/// - Deskripsi menu
/// - Kartu info berborder hijau: **Pickup Window** & **Availability (`Available (X left)`)**
/// - Bar bawah: Harga coret + Harga akhir & tombol hijau tua **`Reserve Daily Deal`**
class MerchantMenuDetailSheet extends StatelessWidget {
  final MerchantMenuItem item;
  final VoidCallback? onFocusMerchantOnMap;
  final VoidCallback? onAddedToCart;

  const MerchantMenuDetailSheet({
    super.key,
    required this.item,
    this.onFocusMerchantOnMap,
    this.onAddedToCart,
  });

  static Future<void> show(
    BuildContext context, {
    required MerchantMenuItem item,
    VoidCallback? onFocusMerchantOnMap,
    VoidCallback? onAddedToCart,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MerchantMenuDetailSheet(
        item: item,
        onFocusMerchantOnMap: onFocusMerchantOnMap,
        onAddedToCart: onAddedToCart,
      ),
    );
  }

  void _handleReserve(BuildContext context) {
    final added = CartDraft.instance.add(item.toCatalogProduct());
    Navigator.of(context).pop();

    if (added) {
      onAddedToCart?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF11653E),
          content: Text('${item.name} added to cart.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFB71C1C),
          content: Text(
            'Cart limit reached or pickup window has already ended.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9E0DB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),

              // Foto Hero + Badge "Save XX%" (kiri bawah) + Close "X" (kanan atas)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 196,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item.imageUrl.trim().isNotEmpty)
                        Image.network(
                          item.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _heroPlaceholder(),
                        )
                      else
                        _heroPlaceholder(),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 64,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.42),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (item.isSurplusDiscount)
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD85B25),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Save ${item.discountPercent.round()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.35),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  width: 1.6,
                                ),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Nama menu
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 19.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.figmaForestBrand,
                ),
              ),
              const SizedBox(height: 6),

              // Metadata merchant: ikon toko + nama · jarak + bintang kuning
              Row(
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 16,
                    color: Color(0xFF7B8780),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${item.merchantName} · ${item.formattedDistance}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5D6B62),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.star_rounded,
                    size: 17,
                    color: Color(0xFFF5A623),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    item.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF3E4A43),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Deskripsi menu
              Text(
                item.description,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: Color(0xFF55635A),
                ),
              ),
              const SizedBox(height: 18),

              // Kartu Info Berborder Hijau: Pickup Window & Availability (persis Figma)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FBF9),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF4D9165),
                    width: 1.1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            color: Color(0xFF11653E),
                            size: 22,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pickup Window',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6B7770),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.formattedPickupWindow,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF18201B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            color: Color(0xFF11653E),
                            size: 22,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Availability',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6B7770),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Available (${item.stock} left)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF18201B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bar Aksi Bawah: Harga coret + Harga akhir & Tombol "Reserve Daily Deal"
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.isSurplusDiscount)
                          Text(
                            LocationUtils.formatRupiah(item.originalPrice),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF8C9A91),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        Text(
                          LocationUtils.formatRupiah(item.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF18201B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => _handleReserve(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF11653E),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          item.isSurplusDiscount
                              ? 'Reserve Daily Deal'
                              : 'Add to Pickup',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroPlaceholder() {
    return Container(
      color: const Color(0xFFE9EFEA),
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_menu_rounded,
        size: 46,
        color: Color(0xFF9EB3A4),
      ),
    );
  }
}
