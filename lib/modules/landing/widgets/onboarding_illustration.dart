import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../models/onboarding_slide.dart';

/// Menampilkan ilustrasi isometrik setiap slide onboarding dari Figma,
/// lengkap dengan fallback kartu vektor elegan jika file aset belum disalin.
class OnboardingIllustration extends StatelessWidget {
  final OnboardingSlide slide;

  const OnboardingIllustration({super.key, required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320, maxHeight: 280),
          child: Image.asset(
            slide.assetPath,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _FallbackIllustration(slide: slide),
          ),
        ),
      ),
    );
  }
}

class _FallbackIllustration extends StatelessWidget {
  final OnboardingSlide slide;

  const _FallbackIllustration({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      height: 230,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.figmaMintTopBar, AppColors.figmaSageCard],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.figmaPinePrimary.withValues(alpha: 0.16),
          width: 2,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.figmaPinePrimary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              slide.fallbackIcon,
              size: 46,
              color: AppColors.figmaPinePrimary,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              slide.tagLabel,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.figmaPinePrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
