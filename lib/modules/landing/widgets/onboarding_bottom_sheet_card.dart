import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../models/onboarding_slide.dart';
import 'onboarding_progress_bar.dart';

/// Panel bawah melengkung berwarna hijau sage lembut sesuai desain Figma:
/// - Judul & highlight hijau (contoh: "Welcome to SisaBijak")
/// - Subjudul deskriptif 2 baris
/// - Indikator progress bar 3 segmen interaktif
/// - Dua tombol pill sejajar: "Register" & "Login"
class OnboardingBottomSheetCard extends StatelessWidget {
  final OnboardingSlide slide;
  final int slideCount;
  final double pageOffset;
  final ValueChanged<int> onSegmentTap;
  final VoidCallback onRegisterTap;
  final VoidCallback onLoginTap;

  const OnboardingBottomSheetCard({
    super.key,
    required this.slide,
    required this.slideCount,
    required this.pageOffset,
    required this.onSegmentTap,
    required this.onRegisterTap,
    required this.onLoginTap,
  });

  static const Color _cardSageSurface = AppColors.figmaSageCard;
  static const Color _brandGreen = AppColors.figmaPinePrimary;
  static const Color _brandGreenPressed = AppColors.figmaForestBrand;
  static const Color _highlightGreen = AppColors.figmaForestBrand;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _cardSageSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(42)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 36, 26, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Judul + subjudul dengan transisi fade halus saat slide berubah
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: Column(
                  key: ValueKey(slide.id),
                  children: [
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.figmaInkDark,
                          height: 1.25,
                          letterSpacing: -0.3,
                        ),
                        children: [
                          TextSpan(text: slide.titlePrefix),
                          if (slide.titleHighlight != null)
                            TextSpan(
                              text: slide.titleHighlight,
                              style: const TextStyle(color: _highlightGreen),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Text(
                        slide.subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.figmaDialogBodyText,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              // Progress indicator 3 segmen sesuai Figma
              OnboardingProgressBar(
                count: slideCount,
                pageOffset: pageOffset,
                onSegmentTap: onSegmentTap,
              ),
              const SizedBox(height: 26),

              // Tombol sejajar: Daftar (Sign Up) & Masuk (Login)
              Row(
                children: [
                  Expanded(
                    child: _PrimaryLandingButton(
                      label: 'Register',
                      backgroundColor: _brandGreen,
                      pressedColor: _brandGreenPressed,
                      onPressed: onRegisterTap,
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: _PrimaryLandingButton(
                      label: 'Login',
                      backgroundColor: _brandGreen,
                      pressedColor: _brandGreenPressed,
                      onPressed: onLoginTap,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryLandingButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color pressedColor;
  final VoidCallback onPressed;

  const _PrimaryLandingButton({
    required this.label,
    required this.backgroundColor,
    required this.pressedColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) return pressedColor;
            return backgroundColor;
          }),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          elevation: const WidgetStatePropertyAll(0),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}
