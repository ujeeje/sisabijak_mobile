import 'package:flutter/material.dart';

import '../../../common/constants/api_endpoints.dart';
import '../../../common/constants/colors.dart';
import '../models/merchant_product.dart';
import 'merchant_product_ui.dart';

/// Kartu produk merchant sesuai komponen `Merchant/Product Card` di Figma.
class MerchantProductCard extends StatelessWidget {
  final MerchantProduct product;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const MerchantProductCard({
    super.key,
    required this.product,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isAvailable = product.isAvailable;
    final hasDiscount = product.discountRate > 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.figmaWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.figmaBorderMuted, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Product Header (#9DB797)
          Container(
            color: AppColors.figmaSageCardHeader,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.figmaInkDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.productId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: AppColors.figmaInkDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? AppColors.figmaMintTopBar
                        : AppColors.figmaCreamSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isAvailable
                          ? AppColors.figmaAvailableBorder
                          : AppColors.figmaDangerRed,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    product.statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isAvailable
                          ? AppColors.figmaPinePrimary
                          : AppColors.figmaDangerRed,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Product Details (white body)
          Container(
            color: AppColors.figmaWhite,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Thumbnail Preview + Price/Stock/Pickup Info
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MerchantProductThumbnail(photoUrl: product.photoUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Price & Stock Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      formatMerchantRupiah(
                                        product.discountPrice,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.figmaInkDark,
                                      ),
                                    ),
                                    if (hasDiscount)
                                      Text(
                                        formatMerchantRupiah(product.realPrice),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w400,
                                          color: AppColors.figmaTextMuted,
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                      ),
                                    if (hasDiscount)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.figmaPinePrimary,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          '${product.discountRate.round()}%',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.figmaWhite,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Stock: ${product.productStock}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.figmaPinePrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Pickup Window Pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.figmaCreamSurface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.access_time,
                                  size: 13,
                                  color: AppColors.figmaPinePrimary,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    formatPickupWindow(
                                      product.startPickup,
                                      product.endPickup,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.figmaInkDark,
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
                ),
                const SizedBox(height: 10),

                // Actions: Delete & Edit
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _CardActionButton(
                      label: 'Delete',
                      icon: Icons.delete_outline,
                      backgroundColor: AppColors.figmaDangerRed,
                      textColor: AppColors.figmaWhite,
                      horizontalPadding: 12,
                      onTap: onDelete,
                    ),
                    const SizedBox(width: 8),
                    _CardActionButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      backgroundColor: AppColors.figmaPinePrimary,
                      textColor: AppColors.figmaLightButtonText,
                      horizontalPadding: 14,
                      onTap: onEdit,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantProductThumbnail extends StatelessWidget {
  final String photoUrl;

  const _MerchantProductThumbnail({required this.photoUrl});

  String _resolveUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '${ApiEndpoints.baseUrl}$trimmed';
    }
    return '${ApiEndpoints.baseUrl}/$trimmed';
  }

  Widget _placeholder() {
    return Container(
      width: 68,
      height: 68,
      color: AppColors.figmaSageCard,
      alignment: Alignment.center,
      child: const Icon(
        Icons.fastfood_outlined,
        size: 26,
        color: AppColors.figmaPinePrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolved = _resolveUrl(photoUrl);
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: AppColors.figmaSageCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.figmaBorderMuted.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: resolved.isNotEmpty
          ? Image.network(
              resolved,
              width: 68,
              height: 68,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _placeholder(),
            )
          : _placeholder(),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color textColor;
  final double horizontalPadding;
  final VoidCallback? onTap;

  const _CardActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.textColor,
    required this.horizontalPadding,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 7,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: textColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
