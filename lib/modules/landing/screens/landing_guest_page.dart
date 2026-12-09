import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../authentication/screens/login_page.dart';
import '../../authentication/screens/register_page.dart';
import '../../authentication/services/auth_service.dart';
import '../../order/screens/simulator_bayar_page.dart';
import '../controllers/landing_onboarding_controller.dart';
import '../widgets/landing_splash_view.dart';
import '../widgets/onboarding_bottom_sheet_card.dart';
import '../widgets/onboarding_illustration.dart';
import 'home_consumer_page.dart';
import 'home_merchant_page.dart';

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
  bool _hasRestoredSession = false;
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _controller = LandingOnboardingController(skipSplash: widget.skipSplash);

    _pageController.addListener(_onPageScroll);
    _controller.addListener(_handleControllerChanged);
    _controller.onAutoAdvanceRequested = _animateToSlide;
    _controller.start();
    _checkPersistedSession();
  }

  Future<void> _checkPersistedSession() async {
    final restored = await AuthService.instance.restoreSession();
    if (!mounted || !restored) return;
    _hasRestoredSession = true;
    if (!_controller.isShowingSplash) {
      _redirectAuthenticatedUser();
    }
  }

  void _handleControllerChanged() {
    if (_hasRestoredSession && !_controller.isShowingSplash) {
      _redirectAuthenticatedUser();
    }
  }

  void _redirectAuthenticatedUser() {
    if (_hasRedirected || !mounted || !AuthService.instance.isAuthenticated) {
      return;
    }
    _hasRedirected = true;
    _controller.pauseAutoPlay();
    final role = AuthService.instance.role;
    final Widget destination = switch (role) {
      'merchant' => const HomeMerchantPage(),
      'admin' => const SimulatorBayarPage(preview: false),
      _ => const HomeConsumerPage(),
    };
    Navigator.pushAndRemoveUntil(
      context,
      buildInitialTabRoute(page: destination),
      (route) => false,
    );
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
    _controller
      ..removeListener(_handleControllerChanged)
      ..dispose();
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
                                tooltip: 'Previous slide',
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
                                tooltip: 'Next slide',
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
            color: AppColors.figmaMintTopBar,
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
        color: AppColors.figmaMintTopBar.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 22, color: AppColors.figmaPinePrimary),
          ),
        ),
      ),
    );
  }
}
