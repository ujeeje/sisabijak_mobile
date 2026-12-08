import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../models/merchant_menu_item.dart';

/// Kartu menu horizontal sesuai desain Figma terbaru dengan 2 gaya:
/// - `isDailyDealStyle = true`: Kartu **Daily Deals** (badge oranye `-65%`,
///   overlay `Pickup 19:00–21:00 · 3 left`, border hijau saat aktif, harga coret,
///   dan tombol `+` hijau tua).
/// - `isDailyDealStyle = false`: Kartu **Merchant Terdekat** (harga standar,
///   `Ready in 15 min · ★ 4.9`, dan tombol `+` abu-hijau lembut).
class MerchantMenuCard extends StatelessWidget {
  final MerchantMenuItem item;
  final VoidCallback onTap;
  final VoidCallback? onQuickAdd;
  final bool isDailyDealStyle;
  final bool isHighlighted;

  const MerchantMenuCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onQuickAdd,
    this.isDailyDealStyle = false,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final double cardWidth = isDailyDealStyle ? 214 : 196;
    final double imageHeight = isDailyDealStyle ? 124 : 112;
    final bool showGreenBorder = isDailyDealStyle && isHighlighted;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: cardWidth,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: showGreenBorder
                  ? const Color(0xFF1A6D43)
                  : const Color(0xFFE7ECE9),
              width: showGreenBorder ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto menu + overlay badge diskon / jam pickup
              SizedBox(
                height: imageHeight,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _MenuCardImage(imageUrl: item.imageUrl),
                    if (isDailyDealStyle) ...[
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 46,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.72),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (item.isSurplusDiscount)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFC85A28),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '-${item.discountPercent.round()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 8,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Pickup ${item.formattedPickupWindow}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${item.stock} left',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Konten teks & harga + tombol (+)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF18201B),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.merchantName} · ${item.formattedDistance}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.2,
                          color: Color(0xFF6B7770),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (isDailyDealStyle) ...[
                            const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: Color(0xFF7B8780),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              item.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B7770),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Flexible(
                              child: Text(
                                '· Eco box included',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF839188),
                                ),
                              ),
                            ),
                          ] else ...[
                            Flexible(
                              child: Text(
                                'Ready in ${item.prepMinutes} min · ',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF839188),
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: Color(0xFF9AA79F),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              item.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B7770),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const Spacer(),
                      const Divider(height: 12, color: Color(0xFFEFF3F0)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isDailyDealStyle && item.isSurplusDiscount)
                                  Text(
                                    item.formattedOriginalPrice,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: Color(0xFF94A199),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                Text(
                                  item.formattedPrice,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF18201B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: isDailyDealStyle
                                ? const Color(0xFF11653E)
                                : const Color(0xFFF1F5F2),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              onTap: onQuickAdd ?? onTap,
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 19,
                                  color: isDailyDealStyle
                                      ? Colors.white
                                      : const Color(0xFF18201B),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuCardImage extends StatelessWidget {
  final String imageUrl;

  const _MenuCardImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.trim().isEmpty) {
      return _buildPlaceholder();
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return _buildPlaceholder(isLoading: true);
      },
      errorBuilder: (_, _, _) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder({bool isLoading = false}) {
    return Container(
      color: const Color(0xFFE9EFEA),
      alignment: Alignment.center,
      child: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          : const Icon(
              Icons.fastfood_rounded,
              color: Color(0xFF9EB3A4),
              size: 32,
            ),
    );
  }
}
