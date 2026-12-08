import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../models/merchant_location.dart';

/// Section horizontal "Mitra Merchant Terdekat" di bawah Diskon 12.12.
/// Menampilkan daftar toko mitra terurut dari jarak terdekat, lengkap dengan
/// status buka/tutup, jumlah paket surplus, estimasi waktu tempuh, serta aksi
/// untuk langsung memfokuskan pin merchant pada Google Maps.
class NearbyMerchantsCarousel extends StatefulWidget {
  final List<MerchantLocation> merchants;
  final String? selectedMerchantId;
  final ValueChanged<MerchantLocation> onFocusOnMap;
  final ValueChanged<MerchantLocation> onFilterMerchantMenus;
  final VoidCallback? onOpenFullscreenMap;

  const NearbyMerchantsCarousel({
    super.key,
    required this.merchants,
    required this.selectedMerchantId,
    required this.onFocusOnMap,
    required this.onFilterMerchantMenus,
    this.onOpenFullscreenMap,
  });

  @override
  State<NearbyMerchantsCarousel> createState() =>
      _NearbyMerchantsCarouselState();
}

class _NearbyMerchantsCarouselState extends State<NearbyMerchantsCarousel> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final nextProgress = maxExtent <= 0
        ? 0.0
        : (_scrollController.offset / maxExtent).clamp(0.0, 1.0);
    if ((nextProgress - _scrollProgress).abs() > 0.01) {
      setState(() => _scrollProgress = nextProgress);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header section
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nearby Merchants',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF18201B),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Sorted by nearest distance · Tap to focus on map',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7770)),
                  ),
                ],
              ),
            ),
            if (widget.onOpenFullscreenMap != null)
              TextButton(
                onPressed: widget.onOpenFullscreenMap,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Full Map',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        if (widget.merchants.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7EDE9)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.store_mall_directory_outlined,
                  size: 18,
                  color: Color(0xFF6B7770),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No partner merchants found within this radius.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF5F6D64)),
                  ),
                ),
              ],
            ),
          )
        else ...[
          SizedBox(
            height: 224,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: widget.merchants.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final merchant = widget.merchants[index];
                final isSelected = merchant.id == widget.selectedMerchantId;

                return _NearbyMerchantCard(
                  merchant: merchant,
                  isSelected: isSelected,
                  onTap: () => widget.onFocusOnMap(merchant),
                  onFilterMenusTap: () =>
                      widget.onFilterMerchantMenus(merchant),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Custom horizontal scroll indicator bar agar serasi dengan Diskon 12.12
          LayoutBuilder(
            builder: (context, constraints) {
              final trackWidth = constraints.maxWidth;
              final thumbWidth = (trackWidth * 0.58).clamp(80.0, trackWidth);
              final maxOffset = (trackWidth - thumbWidth).clamp(
                0.0,
                trackWidth,
              );
              final thumbLeft = maxOffset * _scrollProgress;

              return Container(
                height: 6,
                width: trackWidth,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF1EE),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 80),
                      left: thumbLeft,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: thumbWidth,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD0D7D2),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _NearbyMerchantCard extends StatelessWidget {
  final MerchantLocation merchant;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onFilterMenusTap;

  const _NearbyMerchantCard({
    required this.merchant,
    required this.isSelected,
    required this.onTap,
    required this.onFilterMenusTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 236,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.primary : const Color(0xFFEAEEEC),
              width: isSelected ? 1.8 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto toko + badge buka/tutup & paket surplus
              SizedBox(
                height: 98,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (merchant.imageUrl.trim().isNotEmpty)
                      Image.network(
                        merchant.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _merchantPlaceholder(),
                      )
                    else
                      _merchantPlaceholder(),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: merchant.isOpen
                              ? const Color(0xFF1F6E43)
                              : const Color(0xFFC62828),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          merchant.isOpen ? 'Open' : 'Closed',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (merchant.activeSurplusCount > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${merchant.activeSurplusCount} surplus',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Detail info merchant
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              merchant.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF18201B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: Color(0xFFF5A623),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            merchant.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF3E4A43),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${merchant.category} · ${merchant.openHours}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.2,
                          color: Color(0xFF6B7770),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        merchant.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8A978F),
                        ),
                      ),
                      const Spacer(),
                      const Divider(height: 10, color: Color(0xFFEFF3F0)),
                      Row(
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 13.5,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${merchant.formattedDistance} · ${merchant.estimatedMinutes} min',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF18201B),
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: onFilterMenusTap,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : const Color(0xFFEAF4ED),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                isSelected ? 'On Map' : 'Focus Map',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.primary,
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

  Widget _merchantPlaceholder() {
    return Container(
      color: const Color(0xFFE9EFEA),
      alignment: Alignment.center,
      child: const Icon(
        Icons.storefront_rounded,
        color: Color(0xFF9EB3A4),
        size: 32,
      ),
    );
  }
}
