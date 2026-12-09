import 'package:flutter/material.dart';

/// Model data untuk setiap slide pada halaman onboarding / landing SisaBijak.
class OnboardingSlide {
  final String id;
  final String titlePrefix;
  final String? titleHighlight;
  final String subtitle;
  final String assetPath;
  final String tagLabel;
  final IconData fallbackIcon;

  const OnboardingSlide({
    required this.id,
    required this.titlePrefix,
    this.titleHighlight,
    required this.subtitle,
    required this.assetPath,
    required this.tagLabel,
    required this.fallbackIcon,
  });

  /// 3 slide utama sesuai desain Figma SisaBijak.
  static const List<OnboardingSlide> defaultSlides = [
    OnboardingSlide(
      id: 'welcome',
      titlePrefix: 'Welcome to ',
      titleHighlight: 'SisaBijak',
      subtitle: 'Manage food waste more wisely—turn it into concrete action for the planet.',
      assetPath: 'assets/images/landing/onboarding_1.png',
      tagLabel: 'Manage Wisely',
      fallbackIcon: Icons.compost_rounded,
    ),
    OnboardingSlide(
      id: 'save-cost',
      titlePrefix: 'Save Costs, Reduce Waste',
      subtitle: 'Don’t let food go to waste. It’s time to become a food hero.',
      assetPath: 'assets/images/landing/onboarding_2.png',
      tagLabel: 'Food Heroes',
      fallbackIcon: Icons.savings_outlined,
    ),
    OnboardingSlide(
      id: 'healthy-earth',
      titlePrefix: 'Healthy Earth, Great Us',
      subtitle: 'Track the carbon footprint you’ve managed to reduce for a more sustainable planet.',
      assetPath: 'assets/images/landing/onboarding_3.png',
      tagLabel: 'Carbon Footprint',
      fallbackIcon: Icons.public_rounded,
    ),
  ];
}
