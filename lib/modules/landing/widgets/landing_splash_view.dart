import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';

/// Tampilan Splash Screen awal (Desain Figma 1):
/// Latar putih bersih dengan kartu logo SisaBijak di tengah dan animasi
/// fade + scale-in yang halus. Mengetuk layar akan langsung lanjut ke onboarding.
class LandingSplashView extends StatefulWidget {
  final VoidCallback onSkipSplash;

  const LandingSplashView({super.key, required this.onSkipSplash});

  @override
  State<LandingSplashView> createState() => _LandingSplashViewState();
}

class _LandingSplashViewState extends State<LandingSplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onSkipSplash,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: SizedBox(
                    width: 210,
                    height: 210,
                    child: Image.asset(
                      'assets/images/landing/landing_logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const _FallbackLogoCard(),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              FadeTransition(
                opacity: _fadeAnimation,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 32),
                  child: Text(
                    'Save Food · Protect the Planet',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.figmaPinePrimary,
                      letterSpacing: 0.4,
                    ),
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

/// Fallback logo vektor/aset bawaan jika `assets/images/landing/landing_logo.png`
/// belum disalin ke project.
class _FallbackLogoCard extends StatelessWidget {
  const _FallbackLogoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9F5),
        borderRadius: BorderRadius.circular(34),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFAFDF9),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFE5ECE3), width: 3.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipOval(
              child: Container(
                width: 82,
                height: 82,
                color: const Color(0xFF364D38),
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/images/tinysisabijaklogo.png',
                  width: 62,
                  height: 62,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.eco_rounded,
                    size: 42,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
                children: [
                  TextSpan(
                    text: 'Sisa',
                    style: TextStyle(color: Color(0xFF6B7F62)),
                  ),
                  TextSpan(
                    text: 'Bijak',
                    style: TextStyle(color: Color(0xFF2E4730)),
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
