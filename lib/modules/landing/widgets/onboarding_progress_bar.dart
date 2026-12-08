import 'package:flutter/material.dart';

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
          // Track abu-abu kapsul
          Container(
            width: totalWidth,
            height: barHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFC9D5CD),
              borderRadius: BorderRadius.circular(99),
            ),
          ),

          // Segmen aktif hijau tua yang bergerak mulus
          Positioned(
            left: leftOffset,
            child: Container(
              width: segmentWidth,
              height: barHeight,
              decoration: BoxDecoration(
                color: const Color(0xFF11663F),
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
