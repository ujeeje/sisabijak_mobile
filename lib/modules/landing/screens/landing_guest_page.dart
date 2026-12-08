import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../authentication/screens/login_page.dart';
import '../../authentication/screens/register_page.dart';
import '../controllers/landing_onboarding_controller.dart';
import '../widgets/landing_splash_view.dart';
import '../widgets/onboarding_bottom_sheet_card.dart';
import '../widgets/onboarding_illustration.dart';

/// Halaman pembuka (Landing & Onboarding) SisaBijak saat aplikasi dijalankan:
/// 1. Menampilkan Splash Screen logo SisaBijak terlebih dahulu (1x per sesi)
/// 2. Bertransisi mulus ke 3 slide onboarding interaktif sesuai desain Figma:
///    - Slide 1: "Selamat Datang di SisaBijak"
///    - Slide 2: "Hemat Biaya, Kurangi Sisa"
///    - Slide 3: "Bumi Sehat, Kita Hebat"
/// 3. Tombol "Daftar" -> [RegisterPage] dan "Masuk" -> [LoginPage].
class LandingGuestPage extends StatefulWidget {
  final bool skipSplash;

  const LandingGuestPage({super.key, this.skipSplash = false});

  @override
  State<LandingGuestPage> createState() => _LandingGuestPageState();
}

class _LandingGuestPageState extends State<LandingGuestPage> {
  late final LandingOnboardingController _controller;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _controller = LandingOnboardingController(skipSplash: widget.skipSplash);

    _pageController.addListener(_onPageScroll);
    _controller.onAutoAdvanceRequested = _animateToSlide;
    _controller.start();
  }

  void _onPageScroll() {
    if (!_pageController.hasClients) return;
    final page = _pageController.page;
    if (page != null) {
      _controller.updatePageOffset(page);
    }
  }

  Future<void> _animateToSlide(int index, {bool userInitiated = false}) async {
    if (userInitiated) {
      _controller.pauseAutoPlay();
    }
    if (!_pageController.hasClients) return;
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _navigateToLogin() {
    _controller.pauseAutoPlay();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _navigateToRegister() {
    _controller.pauseAutoPlay();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
  }

  @override
  void dispose() {
    _pageController
      ..removeListener(_onPageScroll)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _controller.isShowingSplash
                ? LandingSplashView(
                    key: const ValueKey('landing_splash'),
                    onSkipSplash: _controller.completeSplash,
                  )
                : _buildOnboardingBody(),
          );
        },
      ),
    );
  }

  Widget _buildOnboardingBody() {
    final slides = _controller.slides;
    final currentSlide = _controller.currentSlide;

    return LayoutBuilder(
      key: const ValueKey('landing_onboarding'),
      builder: (context, constraints) {
        final bool isWideViewport = constraints.maxWidth > 540;

        final content = Column(
          children: [
            // === Area Atas (Putih): Header ringkas + Carousel Ilustrasi ===
            Expanded(
              flex: 11,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Indikator step halus & tombol navigasi slide (UX enhancement)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6F1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.eco_rounded,
                                  size: 14,
                                  color: Color(0xFF11653E),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${_controller.currentIndex + 1}/${_controller.slideCount} · ${currentSlide.tagLabel}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF11653E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (!_controller.isLastSlide)
                            TextButton(
                              onPressed: () => _animateToSlide(
                                _controller.slideCount - 1,
                                userInitiated: true,
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF5D6C63),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // PageView Ilustrasi (mendukung swipe sentuh & drag mouse di Web)
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ScrollConfiguration(
                            behavior: const _LandingDragScrollBehavior(),
                            child: PageView.builder(
                              controller: _pageController,
                              physics: const BouncingScrollPhysics(),
                              itemCount: slides.length,
                              onPageChanged: (index) {
                                _controller.setCurrentIndex(index);
                              },
                              itemBuilder: (context, index) {
                                return Listener(
                                  onPointerDown: (_) =>
                                      _controller.pauseAutoPlay(),
                                  child: OnboardingIllustration(
                                    slide: slides[index],
                                  ),
                                );
                              },
                            ),
                          ),

                          // Panah kiri/kanan halus agar navigasi klik mudah di Chrome Web
                          if (!_controller.isFirstSlide)
                            Positioned(
                              left: 8,
                              child: _SlideNavArrow(
                                icon: Icons.chevron_left_rounded,
                                tooltip: 'Slide sebelumnya',
                                onTap: () => _animateToSlide(
                                  _controller.currentIndex - 1,
                                  userInitiated: true,
                                ),
                              ),
                            ),
                          if (!_controller.isLastSlide)
                            Positioned(
                              right: 8,
                              child: _SlideNavArrow(
                                icon: Icons.chevron_right_rounded,
                                tooltip: 'Slide berikutnya',
                                onTap: () => _animateToSlide(
                                  _controller.currentIndex + 1,
                                  userInitiated: true,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // === Area Bawah (Panel Sage Melengkung): Teks, Progress, Daftar & Masuk ===
            OnboardingBottomSheetCard(
              slide: currentSlide,
              slideCount: _controller.slideCount,
              pageOffset: _controller.pageOffset,
              onSegmentTap: (index) =>
                  _animateToSlide(index, userInitiated: true),
              onRegisterTap: _navigateToRegister,
              onLoginTap: _navigateToLogin,
            ),
          ],
        );

        // Responsif: di layar desktop/web lebar, pusatkan proporsi mobile agar
        // ilustrasi dan tombol tetap rapi seperti di Figma.
        if (isWideViewport) {
          return Container(
            color: const Color(0xFFF3F7F4),
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 28,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: content,
              ),
            ),
          );
        }

        return content;
      },
    );
  }
}

/// Mengaktifkan gestur drag pakai mouse & trackpad pada [PageView] di Flutter Web.
class _LandingDragScrollBehavior extends MaterialScrollBehavior {
  const _LandingDragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class _SlideNavArrow extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _SlideNavArrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFFF2F7F3).withValues(alpha: 0.9),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 22, color: const Color(0xFF11653E)),
          ),
        ),
      ),
    );
  }
}
