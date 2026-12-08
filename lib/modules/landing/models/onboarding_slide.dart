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
      titlePrefix: 'Selamat Datang di ',
      titleHighlight: 'SisaBijak',
      subtitle: 'Kelola sisa makanan lebih bijak, ubah jadi langkah nyata untuk bumi.',
      assetPath: 'assets/images/landing/onboarding_1.png',
      tagLabel: 'Kelola Bijak',
      fallbackIcon: Icons.compost_rounded,
    ),
    OnboardingSlide(
      id: 'save-cost',
      titlePrefix: 'Hemat Biaya, Kurangi Sisa',
      subtitle: 'Jangan biarkan makanan terbuang sia-sia. Saatnya jadi pahlawan pangan.',
      assetPath: 'assets/images/landing/onboarding_2.png',
      tagLabel: 'Pahlawan Pangan',
      fallbackIcon: Icons.savings_outlined,
    ),
    OnboardingSlide(
      id: 'healthy-earth',
      titlePrefix: 'Bumi Sehat, Kita Hebat',
      subtitle: 'Pantau jejak karbon yang berhasil kamu tekan untuk bumi yang lebih lestari.',
      assetPath: 'assets/images/landing/onboarding_3.png',
      tagLabel: 'Jejak Karbon',
      fallbackIcon: Icons.public_rounded,
    ),
  ];
}
