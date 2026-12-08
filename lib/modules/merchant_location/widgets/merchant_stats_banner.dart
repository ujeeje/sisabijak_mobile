import 'package:flutter/material.dart';

import '../models/merchant_dashboard_stats.dart';

/// Kartu statistik ringkas dua kolom sesuai desain Figma terbaru:
/// - Kiri: `Partner Merchants` (`142 +12 new`, `5 nearby within 5 km`)
/// - Kanan: `Available Daily Deals` (`4 packs ready`, `Up to 65% off today`)
class MerchantStatsBanner extends StatelessWidget {
  final MerchantDashboardStats stats;
  final int nearbyCount;
  final double radiusKm;
  final int availableDealsCount;
  final int maxDiscountPercent;

  const MerchantStatsBanner({
    super.key,
    required this.stats,
    required this.nearbyCount,
    required this.radiusKm,
    required this.availableDealsCount,
    required this.maxDiscountPercent,
  });

  @override
  Widget build(BuildContext context) {
    final radiusText = radiusKm == radiusKm.roundToDouble()
        ? '${radiusKm.round()} km'
        : '${radiusKm.toStringAsFixed(1)} km';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4ECE7)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Kolom Kiri: Partner Merchants
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Partner Merchants',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF6B7770),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          '${stats.joinedMerchants}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF18201B),
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '+12 new',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF147A4B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$nearbyCount nearby within $radiusText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF6B7770),
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(
              width: 24,
              thickness: 1,
              color: Color(0xFFE1E9E3),
            ),

            // Kolom Kanan: Available Daily Deals
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Available Daily Deals',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF6B7770),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$availableDealsCount',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFD05A2B),
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Flexible(
                        child: Text(
                          'packs ready',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF18201B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Up to $maxDiscountPercent% off today',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF6B7770),
                    ),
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
