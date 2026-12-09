import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../order/models/cart_draft.dart';
import '../../order/screens/cart_page.dart';
import '../../order/screens/merchant_orders_page.dart';
import '../../order/screens/my_orders_page.dart';
import '../config/maps_config.dart';
import '../controllers/merchant_location_controller.dart';
import '../models/merchant_location.dart';
import '../models/merchant_menu_item.dart';
import '../models/user_area.dart';
import '../services/device_location_service.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/merchant_google_map_card.dart';
import '../widgets/merchant_location_header.dart';
import '../widgets/merchant_menu_carousel.dart';
import '../widgets/merchant_menu_detail_sheet.dart';
import '../widgets/merchant_navigation_drawer.dart';
import '../widgets/merchant_stats_banner.dart';
import '../widgets/nearby_merchants_carousel.dart';
import 'merchant_fullscreen_map_page.dart';

/// Halaman utama Home / **Merchant Location** sesuai desain Figma terbaru:
/// 1. Top bar (Drawer menu, Search bar, & Keranjang) + Sapaan & lokasi aktif
/// 2. Kartu statistik dua kolom: `Partner Merchants` & `Available Daily Deals`
/// 3. Section `Nearby Partner Map` (radius `1 km / 3 km / 5 km`, `Expand`,
///    pin diskon `-65%`, & overlay card merchant terpilih + tombol `Details`)
/// 4. Carousel `Daily Deals` (diurutkan dari potongan harga terbesar)
/// 5. Carousel `Merchant Terdekat` (daftar gerai mitra terdekat terhubung ke peta)
/// 6. Bottom Sheet detail menu (`Reserve Daily Deal` + `Pickup Window` & `Availability`)
/// 7. Bottom Navigation Bar (`Home`, `Catalog`, `Orders`, `Profile`) + Drawer
class MerchantMapPage extends StatefulWidget {
  final MerchantLocationController? controller;
  final bool embeddedInShell;
  final ValueListenable<String>? externalSearchQuery;
  final ValueChanged<int>? onSwitchTab;

  const MerchantMapPage({
    super.key,
    this.controller,
    this.embeddedInShell = false,
    this.externalSearchQuery,
    this.onSwitchTab,
  });

  @override
  State<MerchantMapPage> createState() => _MerchantMapPageState();
}

class _MerchantMapPageState extends State<MerchantMapPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final MerchantLocationController _controller;
  late final bool _ownsController;

  final ScrollController _pageScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  LatLng? _lastCenteredLatLng;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? MerchantLocationController();
    _lastCenteredLatLng = _controller.selectedArea.latLng;
    _controller.addListener(_onControllerUpdated);
    widget.externalSearchQuery?.addListener(_onExternalSearchChanged);
    if (widget.externalSearchQuery != null) {
      _controller.setSearchQuery(widget.externalSearchQuery!.value);
    }
    if (_ownsController ||
        (_controller.filteredMerchants.isEmpty && !_controller.isLoading)) {
      _controller.initialize();
    }
  }

  void _onControllerUpdated() {
    if (!mounted) return;
    final areaLatLng = _controller.selectedArea.latLng;
    if (_lastCenteredLatLng != areaLatLng) {
      _lastCenteredLatLng = areaLatLng;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _moveCamera(
          areaLatLng,
          zoom: _zoomForRadius(_controller.selectedRadiusKm),
        );
      });
    }
  }

  void _onExternalSearchChanged() {
    if (!mounted) return;
    _controller.setSearchQuery(widget.externalSearchQuery?.value ?? '');
  }

  @override
  void didUpdateWidget(covariant MerchantMapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearchQuery != widget.externalSearchQuery) {
      oldWidget.externalSearchQuery?.removeListener(_onExternalSearchChanged);
      widget.externalSearchQuery?.addListener(_onExternalSearchChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdated);
    widget.externalSearchQuery?.removeListener(_onExternalSearchChanged);
    _pageScrollController.dispose();
    _searchController.dispose();
    _mapController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _moveCamera(LatLng target, {double? zoom}) {
    try {
      _mapController.move(target, zoom ?? MapsConfig.defaultZoom);
    } catch (_) {}
  }

  double _zoomForRadius(double radiusKm) {
    if (radiusKm <= 1.0) return 15.2;
    if (radiusKm <= 3.0) return 13.8;
    return 12.8;
  }

  Future<UserArea?> _detectCurrentLocation({bool showFeedback = true}) async {
    final result = await _controller.useCurrentLocation();
    if (!mounted) return null;

    if (result.isSuccess) {
      final area = _controller.selectedArea;
      _moveCamera(
        area.latLng,
        zoom: _zoomForRadius(_controller.selectedRadiusKm),
      );
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF11653E),
            content: Text('Location updated to ${area.label}.'),
          ),
        );
      }
      return area;
    }

    if (showFeedback && result.message != null) {
      final canOpenSettings =
          result.status == DeviceLocationStatus.serviceDisabled ||
          result.status == DeviceLocationStatus.permissionDeniedForever;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.figmaDangerRed,
          content: Text(result.message!),
          action: canOpenSettings
              ? SnackBarAction(
                  label: 'Settings',
                  textColor: Colors.white,
                  onPressed: () {
                    if (result.status == DeviceLocationStatus.serviceDisabled) {
                      _controller.openLocationSettings();
                    } else {
                      _controller.openAppSettings();
                    }
                  },
                )
              : null,
        ),
      );
    }
    return null;
  }

  Future<void> _openLocationPicker() async {
    final picked = await LocationPickerSheet.show(
      context,
      currentArea: _controller.selectedArea,
      presetAreas: _controller.presetAreas,
      onSearchAreas: _controller.searchAreas,
      onUseCurrentLocation: () => _detectCurrentLocation(),
    );

    if (picked == null) return;
    await _controller.selectArea(picked);
    if (!mounted) return;
    _moveCamera(
      picked.latLng,
      zoom: _zoomForRadius(_controller.selectedRadiusKm),
    );
  }

  Future<void> _openFullscreenMap() async {
    final selectedFromFullscreen = await Navigator.push<MerchantLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => MerchantFullscreenMapPage(controller: _controller),
      ),
    );

    if (selectedFromFullscreen != null) {
      _moveCamera(
        selectedFromFullscreen.latLng,
        zoom: MapsConfig.focusedMerchantZoom,
      );
    }
  }

  void _handleMerchantPinTapped(MerchantLocation merchant) {
    _controller.selectMerchant(merchant);
    _moveCamera(merchant.latLng, zoom: MapsConfig.focusedMerchantZoom);
  }

  void _focusMerchantFromNearbyList(
    MerchantLocation merchant, {
    bool filterMenus = false,
  }) {
    _controller.selectMerchant(merchant, filterMenus: filterMenus);
    _moveCamera(merchant.latLng, zoom: MapsConfig.focusedMerchantZoom);
    if (_pageScrollController.hasClients) {
      _pageScrollController.animateTo(
        180,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleSelectedMerchantDetails() {
    final merchant = _controller.selectedMerchant;
    if (merchant == null) return;
    final topDeal = _controller.topDealForMerchant(merchant.id);
    if (topDeal != null) {
      _openMenuDetail(topDeal);
      return;
    }
    _controller.toggleFilterMenusBySelectedMerchant();
  }

  void _handleQuickAdd(MerchantMenuItem item) {
    final added = CartDraft.instance.add(item.toCatalogProduct());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: added
            ? const Color(0xFF11653E)
            : const Color(0xFFB71C1C),
        content: Text(
          added
              ? '${item.name} added to cart.'
              : 'Cart limit reached or pickup window has already ended.',
        ),
      ),
    );
  }

  void _openMenuDetail(MerchantMenuItem item) {
    final ownerMerchant = _controller.findMerchantById(item.merchantId);

    MerchantMenuDetailSheet.show(
      context,
      item: item,
      onFocusMerchantOnMap: ownerMerchant == null
          ? null
          : () {
              _controller.selectMerchant(ownerMerchant);
              _moveCamera(
                ownerMerchant.latLng,
                zoom: MapsConfig.focusedMerchantZoom,
              );
              if (_pageScrollController.hasClients) {
                _pageScrollController.animateTo(
                  150,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                );
              }
            },
    );
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartPage()),
    );
  }

  void _handleBottomNavTap(int index) {
    if (index == 0) {
      if (_pageScrollController.hasClients) {
        _pageScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    if (widget.onSwitchTab != null) {
      widget.onSwitchTab!(index);
      return;
    }

    final isMerchant = AuthService.instance.currentUser?.isMerchant == true;
    final Widget? target = isMerchant
        ? switch (index) {
            1 => const MyProductsPage(),
            2 => const MerchantOrdersPage(),
            3 => const ConsumerProfilePage(isMerchant: true),
            _ => null,
          }
        : switch (index) {
            1 => const CatalogPage(),
            2 => const MyOrdersPage(),
            3 => const ConsumerProfilePage(),
            _ => null,
          };

    if (target != null) {
      Navigator.pushReplacement(
        context,
        buildBottomTabSlideRoute(page: target, fromIndex: 0, toIndex: index),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 12),
                Text(
                  'Loading map & nearby deals...',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B7770)),
                ),
              ],
            ),
          );
        }

        final merchants = _controller.filteredMerchants;
        final discountMenus = _controller.discountMenus;
        final selectedMerchant =
            _controller.selectedMerchant ??
            (merchants.isNotEmpty ? merchants.first : null);
        final selectedTopDeal = selectedMerchant == null
            ? null
            : _controller.topDealForMerchant(selectedMerchant.id);

        return RefreshIndicator(
          color: const Color(0xFF11653E),
          onRefresh: _controller.refresh,
          child: SingleChildScrollView(
            controller: _pageScrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Bar (Menu + Search + Cart) & Greeting + Location
                MerchantLocationHeader(
                  searchController: _searchController,
                  onSearchChanged: _controller.setSearchQuery,
                  onClearSearch: () {
                    _searchController.clear();
                    _controller.setSearchQuery('');
                  },
                  locationLabel: _controller.selectedArea.label,
                  onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  onLocationTap: _openLocationPicker,
                  onCartTap: _openCart,
                  onAvatarTap: () => _handleBottomNavTap(3),
                  showLogo: true,
                  showTopBar: !widget.embeddedInShell,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),

                      // 2. Kartu Statistik Dua Kolom: Partner Merchants & Available Daily Deals
                      MerchantStatsBanner(
                        stats: _controller.stats,
                        nearbyCount: merchants.length,
                        radiusKm: _controller.selectedRadiusKm,
                        availableDealsCount: discountMenus.length,
                        maxDiscountPercent: _controller.maxDiscountPercent,
                      ),
                      const SizedBox(height: 20),

                      // 3. Header Section Nearby Partner Map
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          const Expanded(
                            child: Text(
                              'Nearby Partner Map',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF18201B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${merchants.length} outlets · Tap pin for details',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF6B7770),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 4. Widget Peta Interaktif Nearby Partner Map
                      MerchantGoogleMapCard(
                        mapController: _mapController,
                        userArea: _controller.selectedArea,
                        merchants: merchants,
                        selectedMerchant: selectedMerchant,
                        selectedMerchantTopDeal: selectedTopDeal,
                        selectedMerchantRoute:
                            _controller.selectedMerchantRoute,
                        discountPercentForMerchant:
                            _controller.topDiscountForMerchant,
                        selectedRadiusKm: _controller.selectedRadiusKm,
                        onRadiusChanged: (km) {
                          _controller.setRadiusKm(km);
                          _moveCamera(
                            _controller.selectedArea.latLng,
                            zoom: _zoomForRadius(km),
                          );
                        },
                        mapStyle: _controller.mapStyle,
                        onMapStyleChanged: _controller.setMapStyle,
                        onMerchantTapped: _handleMerchantPinTapped,
                        onDetailsTap: _handleSelectedMerchantDetails,
                        onRecenter: () => _detectCurrentLocation(),
                        onExpandFullscreen: _openFullscreenMap,
                      ),

                      if (_controller.filterMenusBySelectedMerchant &&
                          selectedMerchant != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF4ED),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCDE2D3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.filter_alt_outlined,
                                size: 16,
                                color: Color(0xFF11653E),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Showing deals from ${selectedMerchant.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF11653E),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _controller
                                    .toggleFilterMenusBySelectedMerchant,
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF11653E),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Reset',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),

                      // 5. Carousel Daily Deals (Sorted by highest discount)
                      MerchantMenuCarousel(
                        title: 'Daily Deals',
                        subtitle:
                            "Today's surplus · Sorted by highest discount",
                        items: discountMenus,
                        isDailyDealStyle: true,
                        highlightedMerchantId: selectedMerchant?.id,
                        onItemTap: _openMenuDetail,
                        onQuickAdd: _handleQuickAdd,
                      ),
                      const SizedBox(height: 24),

                      // 6. Carousel Merchant Terdekat (Daftar Gerai Mitra Terdekat)
                      NearbyMerchantsCarousel(
                        merchants: merchants,
                        selectedMerchantId: selectedMerchant?.id,
                        onFocusOnMap: (merchant) =>
                            _focusMerchantFromNearbyList(merchant),
                        onFilterMerchantMenus: (merchant) =>
                            _focusMerchantFromNearbyList(
                              merchant,
                              filterMenus: true,
                            ),
                        onOpenFullscreenMap: _openFullscreenMap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (widget.embeddedInShell) {
      return content;
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: MerchantNavigationDrawer(
        onOpenHome: () => _handleBottomNavTap(0),
        onOpenCatalog: () => _handleBottomNavTap(1),
        onOpenOrders: () => _handleBottomNavTap(2),
        onOpenCart: _openCart,
        onOpenProfile: () => _handleBottomNavTap(3),
        onOpenFullscreenMap: _openFullscreenMap,
      ),
      body: SafeArea(bottom: false, child: content),
      bottomNavigationBar: AuthService.instance.currentUser?.isMerchant == true
          ? MerchantBottomNav(currentIndex: 0, onTap: _handleBottomNavTap)
          : ConsumerBottomNav(currentIndex: 0, onTap: _handleBottomNavTap),
    );
  }
}
