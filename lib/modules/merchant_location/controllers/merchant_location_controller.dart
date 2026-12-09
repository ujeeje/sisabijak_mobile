import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../config/maps_config.dart';
import '../models/merchant_dashboard_stats.dart';
import '../models/merchant_location.dart';
import '../models/merchant_menu_item.dart';
import '../models/user_area.dart';
import '../repositories/merchant_location_repository.dart';
import '../services/device_location_service.dart';
import '../services/google_maps_api_service.dart';

/// Filter cepat yang dapat dipilih pengguna pada halaman Merchant Location.
enum MerchantQuickFilter {
  all('Semua'),
  nearest('Terdekat'),
  surplusOnly('Promo Surplus'),
  openNow('Buka Sekarang'),
  topRated('Rating 4.8+');

  final String label;
  const MerchantQuickFilter(this.label);
}

/// Controller berbasis [ChangeNotifier] untuk mengelola seluruh state
/// halaman fitur Merchant Location: lokasi user, peta Google Maps,
/// pin merchant aktif, pencarian/filter, serta daftar menu diskon & reguler.
class MerchantLocationController extends ChangeNotifier {
  final IMerchantLocationRepository _repository;
  final IDeviceLocationService _locationService;
  final bool autoDetectLocation;

  MerchantLocationController({
    IMerchantLocationRepository? repository,
    IDeviceLocationService? locationService,
    this.autoDetectLocation = true,
  }) : _repository = repository ?? MerchantLocationRepository(),
       _locationService =
           locationService ?? const GeolocatorDeviceLocationService() {
    final presets = _repository.getPresetAreas();
    _selectedArea = presets.first;
  }

  late UserArea _selectedArea;
  MerchantDashboardStats _stats = const MerchantDashboardStats.empty();

  List<MerchantLocation> _merchants = const [];
  List<MerchantMenuItem> _menus = const [];
  MerchantLocation? _selectedMerchant;
  RouteEstimate? _selectedMerchantRoute;
  bool _filterMenusBySelectedMerchant = false;

  MerchantQuickFilter _activeFilter = MerchantQuickFilter.all;
  String _searchQuery = '';
  MerchantMapStyle _mapStyle = MerchantMapStyle.standard;
  double _selectedRadiusKm = 5.0;

  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isDetectingLocation = false;
  bool _hasAttemptedAutoLocation = false;
  bool _isUsingFallbackData = false;
  bool _isDisposed = false;
  String? _errorMessage;

  static const List<double> radiusOptionsKm = [1.0, 3.0, 5.0];

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  // === Getters ===
  UserArea get selectedArea => _selectedArea;
  List<UserArea> get presetAreas => _repository.getPresetAreas();
  MerchantDashboardStats get stats => _stats;
  MerchantLocation? get selectedMerchant => _selectedMerchant;
  RouteEstimate? get selectedMerchantRoute => _selectedMerchantRoute;
  bool get filterMenusBySelectedMerchant => _filterMenusBySelectedMerchant;
  MerchantQuickFilter get activeFilter => _activeFilter;
  String get searchQuery => _searchQuery;
  MerchantMapStyle get mapStyle => _mapStyle;
  double get selectedRadiusKm => _selectedRadiusKm;
  double get selectedRadiusMeters => _selectedRadiusKm * 1000.0;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  bool get isDetectingLocation => _isDetectingLocation;
  bool get isUsingFallbackData => _isUsingFallbackData;
  String? get errorMessage => _errorMessage;

  /// Merchant yang lolos pencarian, radius peta, & filter untuk ditampilkan.
  List<MerchantLocation> get filteredMerchants {
    final q = _searchQuery.trim().toLowerCase();
    final radiusMatches = _merchants.where((m) {
      if (q.isNotEmpty) {
        final matchMerchant =
            m.name.toLowerCase().contains(q) ||
            m.category.toLowerCase().contains(q) ||
            m.address.toLowerCase().contains(q);
        final matchMenu = _menus.any(
          (item) =>
              item.merchantId == m.id && item.name.toLowerCase().contains(q),
        );
        if (!matchMerchant && !matchMenu) return false;
      }

      if (m.distanceMeters > selectedRadiusMeters) {
        return false;
      }

      switch (_activeFilter) {
        case MerchantQuickFilter.all:
          return true;
        case MerchantQuickFilter.nearest:
          return m.distanceMeters <= 1500;
        case MerchantQuickFilter.surplusOnly:
          return m.hasSurplusPromo;
        case MerchantQuickFilter.openNow:
          return m.isOpen;
        case MerchantQuickFilter.topRated:
          return m.rating >= 4.8;
      }
    }).toList();

    return radiusMatches;
  }

  /// Jumlah total merchant aktif dalam radius saat ini.
  int get nearbyWithinRadiusCount => filteredMerchants.length;

  /// Jumlah total paket Daily Deals yang tersedia saat ini.
  int get availableDealsCount => discountMenus.length;

  /// Mengambil diskon terbesar milik satu merchant untuk ditampilkan pada pin peta.
  int topDiscountForMerchant(String merchantId) {
    int best = 0;
    for (final item in _menus) {
      if (item.merchantId == merchantId && item.discountPercent > best) {
        best = item.discountPercent.round();
      }
    }
    return best;
  }

  /// Mengambil menu Daily Deal utama milik suatu merchant (untuk overlay peta).
  MerchantMenuItem? topDealForMerchant(String merchantId) {
    final deals =
        _menus
            .where((m) => m.merchantId == merchantId && m.isSurplusDiscount)
            .toList()
          ..sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
    if (deals.isNotEmpty) return deals.first;
    for (final m in _menus) {
      if (m.merchantId == merchantId) return m;
    }
    return null;
  }

  /// Menu kategori "Diskon 12.12" (Daily Deals: diurutkan dari diskon terbesar).
  List<MerchantMenuItem> get discountMenus {
    final items = _filterMenus(MerchantMenuType.surplusDiscount);
    items.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
    return items;
  }

  /// Menu kategori "Menu Reguler Merchant" (harga normal).
  List<MerchantMenuItem> get regularMenus =>
      _filterMenus(MerchantMenuType.regular);

  /// Diskon terbesar untuk ditampilkan pada subtitle: "Up to XX% off today".
  int get maxDiscountPercent {
    final surplus = discountMenus;
    if (surplus.isEmpty) return 0;
    final maxRate = surplus.fold<double>(
      0,
      (prev, item) => math.max(prev, item.discountPercent),
    );
    return maxRate.round();
  }

  List<MerchantMenuItem> _filterMenus(MerchantMenuType type) {
    final q = _searchQuery.trim().toLowerCase();
    final allowedMerchantIds = filteredMerchants.map((e) => e.id).toSet();

    return _menus.where((item) {
      if (item.menuType != type) return false;

      if (_filterMenusBySelectedMerchant && _selectedMerchant != null) {
        if (item.merchantId != _selectedMerchant!.id) return false;
      } else if (allowedMerchantIds.isNotEmpty &&
          !allowedMerchantIds.contains(item.merchantId)) {
        return false;
      }

      if (q.isNotEmpty) {
        return item.name.toLowerCase().contains(q) ||
            item.merchantName.toLowerCase().contains(q) ||
            item.description.toLowerCase().contains(q);
      }

      return true;
    }).toList();
  }

  /// Mencari merchant pemilik suatu [MerchantMenuItem].
  MerchantLocation? findMerchantById(String merchantId) {
    for (final m in _merchants) {
      if (m.id == merchantId) return m;
    }
    return null;
  }

  // === Actions ===

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await _loadOverview();

    _isLoading = false;
    notifyListeners();

    if (autoDetectLocation && !_hasAttemptedAutoLocation && !_isDisposed) {
      _hasAttemptedAutoLocation = true;
      unawaited(useCurrentLocation(silent: true));
    }
  }

  /// Meminta izin lokasi & mendeteksi koordinat GPS pengguna saat ini,
  /// lalu memperbarui nama area (via reverse geocoding), fokus peta, dan jarak merchant.
  Future<DeviceLocationResult> useCurrentLocation({bool silent = false}) async {
    if (_isDetectingLocation) {
      return const DeviceLocationResult(
        status: DeviceLocationStatus.failed,
        message: 'Detecting location is already in progress.',
      );
    }

    _isDetectingLocation = true;
    notifyListeners();

    try {
      final result = await _locationService.getCurrentLocation();
      if (_isDisposed) return result;

      if (!result.isSuccess || result.coordinates == null) {
        return result;
      }

      final coords = result.coordinates!;
      final resolvedLabel = await _repository.reverseGeocode(coords);
      if (_isDisposed) return result;

      final label = (resolvedLabel != null && resolvedLabel.trim().isNotEmpty)
          ? resolvedLabel.trim()
          : 'Current Location';
      final area = UserArea(
        id: 'gps-current',
        label: label,
        sublabel:
            'GPS (${coords.latitude.toStringAsFixed(4)}, ${coords.longitude.toStringAsFixed(4)})',
        latitude: coords.latitude,
        longitude: coords.longitude,
      );

      _selectedArea = area;
      _selectedMerchant = null;
      _selectedMerchantRoute = null;
      _filterMenusBySelectedMerchant = false;
      notifyListeners();

      await _loadOverview();
      notifyListeners();
      return result;
    } finally {
      _isDetectingLocation = false;
      notifyListeners();
    }
  }

  Future<bool> openLocationSettings() =>
      _locationService.openLocationSettings();

  Future<bool> openAppSettings() => _locationService.openAppSettings();

  Future<void> refresh() async {
    _isRefreshing = true;
    _errorMessage = null;
    notifyListeners();

    await _loadOverview();

    _isRefreshing = false;
    notifyListeners();
  }

  Future<void> _loadOverview() async {
    try {
      final overview = await _repository.fetchOverview(userArea: _selectedArea);
      _stats = overview.stats;
      _merchants = overview.merchants;
      _menus = overview.menus;
      _isUsingFallbackData = overview.isUsingFallbackData;

      // Pilih merchant terdekat secara default agar kartu preview peta langsung terisi.
      if (_selectedMerchant != null) {
        _selectedMerchant = findMerchantById(_selectedMerchant!.id);
        if (_selectedMerchant == null) {
          _filterMenusBySelectedMerchant = false;
          _selectedMerchantRoute = null;
        }
      } else if (_merchants.isNotEmpty) {
        _selectedMerchant = _merchants.first;
      }
    } catch (e) {
      _errorMessage =
          'Could not load merchant location data. Please try again later.';
    }
  }

  /// Mengganti lokasi area user dari dropdown header & memuat ulang jarak.
  Future<void> selectArea(UserArea area) async {
    if (area.id == _selectedArea.id &&
        area.latitude == _selectedArea.latitude &&
        area.longitude == _selectedArea.longitude) {
      return;
    }
    _selectedArea = area;
    _selectedMerchant = null;
    _selectedMerchantRoute = null;
    _filterMenusBySelectedMerchant = false;
    notifyListeners();

    await refresh();
  }

  /// Memilih pin merchant pada peta, mengambil detail koordinat presisi dari
  /// endpoint DRF `/merchants/locations/<id_merchant>/`, serta estimasi rute.
  Future<void> selectMerchant(
    MerchantLocation? merchant, {
    bool filterMenus = false,
  }) async {
    _selectedMerchant = merchant;
    _filterMenusBySelectedMerchant = merchant != null && filterMenus;
    _selectedMerchantRoute = null;
    notifyListeners();

    if (merchant == null) return;

    final detailFuture = _repository.fetchMerchantDetail(
      merchant.id,
      userArea: _selectedArea,
      fallback: merchant,
    );
    final routeFuture = _repository.getRouteEstimate(
      origin: _selectedArea.latLng,
      destination: merchant.latLng,
    );

    final detailed = await detailFuture;
    final route = await routeFuture;

    // Pastikan merchant yang dipilih belum berubah saat await selesai.
    if (_selectedMerchant?.id == merchant.id) {
      if (detailed != null) {
        _selectedMerchant = detailed;
      }
      _selectedMerchantRoute = route;
      notifyListeners();
    }
  }

  void toggleFilterMenusBySelectedMerchant() {
    if (_selectedMerchant == null) return;
    _filterMenusBySelectedMerchant = !_filterMenusBySelectedMerchant;
    notifyListeners();
  }

  void clearSelectedMerchant() {
    _selectedMerchant = null;
    _selectedMerchantRoute = null;
    _filterMenusBySelectedMerchant = false;
    notifyListeners();
  }

  void setFilter(MerchantQuickFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setMapStyle(MerchantMapStyle style) {
    if (_mapStyle == style) return;
    _mapStyle = style;
    notifyListeners();
  }

  /// Mengubah radius pencarian pada peta (`1 km`, `3 km`, `5 km`).
  void setRadiusKm(double radiusKm) {
    if (_selectedRadiusKm == radiusKm) return;
    _selectedRadiusKm = radiusKm;
    final visible = filteredMerchants;
    if (_selectedMerchant != null &&
        !visible.any((m) => m.id == _selectedMerchant!.id)) {
      _selectedMerchant = visible.isNotEmpty ? visible.first : null;
      _filterMenusBySelectedMerchant = false;
    }
    notifyListeners();
  }

  Future<List<UserArea>> searchAreas(String query) {
    return _repository.searchAreas(query);
  }

  Uri buildDirectionsUri(MerchantLocation merchant) {
    return _repository.buildDirectionsUri(merchant);
  }
}
