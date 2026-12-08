import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/onboarding_slide.dart';

/// Controller berbasis [ChangeNotifier] untuk mengatur alur:
/// 1. Tampilan Splash Screen logo SisaBijak saat aplikasi pertama kali dibuka
/// 2. Carousel 3 slide onboarding interaktif (swipe, tap segmen, tombol panah,
///    serta auto-advance halus yang otomatis berhenti saat user berinteraksi)
class LandingOnboardingController extends ChangeNotifier {
  static bool _hasShownSplashInSession = false;

  final List<OnboardingSlide> slides;
  final Duration splashDuration;
  final Duration autoPlayInterval;

  bool _isShowingSplash;
  int _currentIndex = 0;
  double _pageOffset = 0.0;
  bool _userHasInteracted = false;

  Timer? _splashTimer;
  Timer? _autoPlayTimer;

  /// Callback opsional agar halaman dapat menganimasikan [PageController]
  /// saat timer auto-advance berpindah slide.
  void Function(int nextIndex)? onAutoAdvanceRequested;

  LandingOnboardingController({
    this.slides = OnboardingSlide.defaultSlides,
    bool forceShowSplash = false,
    bool skipSplash = false,
    this.splashDuration = const Duration(milliseconds: 1900),
    this.autoPlayInterval = const Duration(seconds: 5),
  }) : _isShowingSplash =
           !skipSplash && (forceShowSplash || !_hasShownSplashInSession);

  bool get isShowingSplash => _isShowingSplash;
  int get currentIndex => _currentIndex;
  double get pageOffset => _pageOffset;
  int get slideCount => slides.length;
  OnboardingSlide get currentSlide => slides[_currentIndex];
  bool get isFirstSlide => _currentIndex == 0;
  bool get isLastSlide => _currentIndex == slides.length - 1;

  /// Memulai timer splash (jika aktif) lalu langsung mengaktifkan auto-advance.
  void start() {
    if (_isShowingSplash) {
      _splashTimer?.cancel();
      _splashTimer = Timer(splashDuration, completeSplash);
    } else {
      _startAutoPlay();
    }
  }

  /// Menyelesaikan splash screen (bisa dipanggil otomatis oleh timer atau
  /// saat user mengetuk layar splash agar terasa responsif).
  void completeSplash() {
    if (!_isShowingSplash) return;
    _splashTimer?.cancel();
    _hasShownSplashInSession = true;
    _isShowingSplash = false;
    notifyListeners();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    if (_userHasInteracted || slides.length <= 1) return;
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(autoPlayInterval, (_) {
      if (_userHasInteracted || _isShowingSplash) return;
      final nextIndex = (_currentIndex + 1) % slides.length;
      onAutoAdvanceRequested?.call(nextIndex);
    });
  }

  /// Dipanggil saat user mulai menggeser atau memilih slide manual.
  void pauseAutoPlay() {
    if (_userHasInteracted) return;
    _userHasInteracted = true;
    _autoPlayTimer?.cancel();
  }

  void updatePageOffset(double offset) {
    final clamped = offset.clamp(0.0, (slides.length - 1).toDouble());
    if ((clamped - _pageOffset).abs() > 0.002) {
      _pageOffset = clamped;
      notifyListeners();
    }
  }

  void setCurrentIndex(int index) {
    final clamped = index.clamp(0, slides.length - 1);
    if (_currentIndex == clamped) return;
    _currentIndex = clamped;
    _pageOffset = clamped.toDouble();
    notifyListeners();
  }

  /// Mengatur ulang flag sesi (berguna saat unit testing).
  @visibleForTesting
  static void resetSessionSplashFlag() {
    _hasShownSplashInSession = false;
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _autoPlayTimer?.cancel();
    super.dispose();
  }
}
