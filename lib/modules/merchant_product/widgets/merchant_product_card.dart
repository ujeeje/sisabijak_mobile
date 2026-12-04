import 'package:flutter/material.dart';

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
        color: MerchantProductColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: MerchantProductColors.borderMuted,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Product Header (#9DB797)
          Container(
            color: MerchantProductColors.sageCardHeader,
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
                          color: MerchantProductColors.inkDark,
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
                          color: MerchantProductColors.inkDark,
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
                        ? MerchantProductColors.mintTopBar
                        : MerchantProductColors.creamSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isAvailable
                          ? MerchantProductColors.availableBorder
                          : MerchantProductColors.dangerRed,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    product.statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isAvailable
                          ? MerchantProductColors.pinePrimary
                          : MerchantProductColors.dangerRed,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Product Details (white body)
          Container(
            color: MerchantProductColors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Price & Stock Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            formatMerchantRupiah(product.discountPrice),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: MerchantProductColors.inkDark,
                            ),
                          ),
                          if (hasDiscount)
                            Text(
                              formatMerchantRupiah(product.realPrice),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: MerchantProductColors.textMuted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          if (hasDiscount)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: MerchantProductColors.pinePrimary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${product.discountRate.round()}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: MerchantProductColors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Stock: ${product.productStock}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: MerchantProductColors.inkDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Pickup Window Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: MerchantProductColors.creamSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 14,
                        color: MerchantProductColors.pinePrimary,
                      ),
                      const SizedBox(width: 6),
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
                            color: MerchantProductColors.inkDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Actions: Delete & Edit
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _CardActionButton(
                      label: 'Delete',
                      icon: Icons.delete_outline,
                      backgroundColor: MerchantProductColors.dangerRed,
                      textColor: MerchantProductColors.white,
                      horizontalPadding: 12,
                      onTap: onDelete,
                    ),
                    const SizedBox(width: 8),
                    _CardActionButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      backgroundColor: MerchantProductColors.pinePrimary,
                      textColor: MerchantProductColors.lightButtonText,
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
