import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';

/// Indikator progress bar horizontal 3 segmen sesuai desain Figma:
/// kapsul abu-abu muda dengan segmen aktif hijau tua yang bergeser halus
/// mengikuti [pageOffset], sekaligus dapat diketuk untuk langsung berpindah slide.
class OnboardingProgressBar extends StatelessWidget {
  final int count;
  final double pageOffset;
  final ValueChanged<int> onSegmentTap;

  const OnboardingProgressBar({
    super.key,
    required this.count,
    required this.pageOffset,
    required this.onSegmentTap,
  });

  @override
  Widget build(BuildContext context) {
    const double totalWidth = 104;
    const double barHeight = 5.5;
    final double segmentWidth = totalWidth / count;
    final double leftOffset =
        (pageOffset.clamp(0.0, (count - 1).toDouble())) * segmentWidth;

    return SizedBox(
      width: totalWidth,
      height: 24,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // Track abu-abu sage kapsul
          Container(
            width: totalWidth,
            height: barHeight,
            decoration: BoxDecoration(
              color: AppColors.figmaSageCardHeader.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(99),
            ),
          ),

          // Segmen aktif hijau pine yang bergerak mulus
          Positioned(
            left: leftOffset,
            child: Container(
              width: segmentWidth,
              height: barHeight,
              decoration: BoxDecoration(
                color: AppColors.figmaPinePrimary,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),

          // Area ketuk transparan agar setiap segmen bisa diklik langsung
          Row(
            children: List.generate(count, (index) {
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSegmentTap(index),
                  child: const SizedBox(height: 24),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
