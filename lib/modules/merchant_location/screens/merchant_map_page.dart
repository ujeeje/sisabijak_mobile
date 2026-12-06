import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../common/constants/colors.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../order/screens/cart_checkout_page.dart';
import '../../order/screens/my_orders_page.dart';
import '../config/maps_config.dart';
import '../controllers/merchant_location_controller.dart';
import '../models/merchant_location.dart';
import '../models/merchant_menu_item.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/merchant_bottom_nav.dart';
import '../widgets/merchant_filter_bar.dart';
import '../widgets/merchant_google_map_card.dart';
import '../widgets/merchant_location_header.dart';
import '../widgets/merchant_menu_carousel.dart';
import '../widgets/merchant_menu_detail_sheet.dart';
import '../widgets/merchant_stats_banner.dart';
import '../widgets/nearby_merchants_carousel.dart';
import 'merchant_fullscreen_map_page.dart';

/// Halaman utama fitur **Merchant Location** sesuai desain Figma:
/// 1. Header profil user, dropdown lokasi ("Depok, Jawa Barat"), & tombol keranjang
/// 2. Banner statistik "Merchant Bergabung" & "Karbon Dicegah (kg CO₂e)"
/// 3. Section "Peta Merchant" berbasis OpenStreetMap (`flutter_map`) + search & filter
/// 4. Carousel "Diskon 12.12" (Surplus hari ini)
/// 5. Carousel "Mitra Merchant Terdekat" (terhubung langsung ke pin peta)
/// 6. Bottom Sheet detail menu saat kartu menu dipilih
/// 7. Bottom Navigation Bar bergaya pill hijau (Home, Catalog, Orders, Profile)
class MerchantMapPage extends StatefulWidget {
  final MerchantLocationController? controller;

  const MerchantMapPage({super.key, this.controller});

  @override
  State<MerchantMapPage> createState() => _MerchantMapPageState();
}

class _MerchantMapPageState extends State<MerchantMapPage> {
  late final MerchantLocationController _controller;
  late final bool _ownsController;

  final ScrollController _pageScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? MerchantLocationController();
    _controller.initialize();
  }

  @override
  void dispose() {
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

  void _zoomBy(double delta) {
    try {
      final camera = _mapController.camera;
      final nextZoom = (camera.zoom + delta).clamp(
        MapsConfig.minZoom,
        MapsConfig.maxZoom,
      );
      _mapController.move(camera.center, nextZoom);
    } catch (_) {}
  }

  Future<void> _openLocationPicker() async {
    final picked = await LocationPickerSheet.show(
      context,
      currentArea: _controller.selectedArea,
      presetAreas: _controller.presetAreas,
      onSearchAreas: _controller.searchAreas,
    );

    if (picked == null) return;
    await _controller.selectArea(picked);
    _moveCamera(picked.latLng, zoom: MapsConfig.defaultZoom);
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
        150,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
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
      MaterialPageRoute(builder: (_) => const CartCheckoutPage()),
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

    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CatalogPage()),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyOrdersPage()),
      );
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ConsumerProfilePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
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
                      'Memuat peta & merchant terdekat...',
                      style: TextStyle(fontSize: 13, color: Color(0xFF6B7770)),
                    ),
                  ],
                ),
              );
            }

            final merchants = _controller.filteredMerchants;
            final discountMenus = _controller.discountMenus;
            final selectedMerchant = _controller.selectedMerchant;

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _controller.refresh,
              child: SingleChildScrollView(
                controller: _pageScrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Header User + Dropdown Lokasi + Keranjang
                    MerchantLocationHeader(
                      locationLabel: _controller.selectedArea.label,
                      onLocationTap: _openLocationPicker,
                      onCartTap: _openCart,
                      onAvatarTap: () => _handleBottomNavTap(3),
                    ),
                    const SizedBox(height: 16),

                    // 2. Banner Statistik Dampak (Merchant Bergabung & Karbon Dicegah)
                    MerchantStatsBanner(
                      stats: _controller.stats,
                      nearbyCount: merchants.length,
                    ),
                    const SizedBox(height: 22),

                    // 3. Header Section Peta Merchant
                    Row(
                      children: [
                        const Text(
                          'Peta Merchant',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF18201B),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF3EC),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${merchants.length} lokasi',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _openFullscreenMap,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(
                            Icons.open_in_full_rounded,
                            size: 14,
                          ),
                          label: const Text(
                            'Perbesar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Pencarian cepat & filter chip (peningkatan UX)
                    MerchantFilterBar(
                      searchController: _searchController,
                      activeFilter: _controller.activeFilter,
                      onSearchChanged: _controller.setSearchQuery,
                      onClearSearch: () {
                        _searchController.clear();
                        _controller.setSearchQuery('');
                      },
                      onFilterSelected: _controller.setFilter,
                    ),
                    const SizedBox(height: 12),

                    // 4. Widget Peta OpenStreetMap Interaktif (flutter_map)
                    MerchantGoogleMapCard(
                      mapController: _mapController,
                      userArea: _controller.selectedArea,
                      merchants: merchants,
                      selectedMerchant: selectedMerchant,
                      selectedMerchantRoute: _controller.selectedMerchantRoute,
                      isFilteringByMerchant:
                          _controller.filterMenusBySelectedMerchant,
                      mapStyle: _controller.mapStyle,
                      onMapStyleChanged: _controller.setMapStyle,
                      onMerchantTapped: _handleMerchantPinTapped,
                      onZoomIn: () => _zoomBy(1.0),
                      onZoomOut: () => _zoomBy(-1.0),
                      onRecenter: () => _moveCamera(
                        _controller.selectedArea.latLng,
                        zoom: MapsConfig.defaultZoom,
                      ),
                      onToggleFilterByMerchant:
                          _controller.toggleFilterMenusBySelectedMerchant,
                      onClearSelectedMerchant:
                          _controller.clearSelectedMerchant,
                      onExpandFullscreen: _openFullscreenMap,
                    ),

                    // Banner info jika menu sedang difilter ke satu merchant tertentu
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
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Menampilkan menu dari ${selectedMerchant.name}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F6E43),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _controller
                                  .toggleFilterMenusBySelectedMerchant,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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

                    // 5. Carousel Diskon 12.12 (Surplus Hari Ini)
                    MerchantMenuCarousel(
                      title: 'Diskon 12.12',
                      subtitle:
                          'Surplus hari ini · Hemat hingga ${_controller.maxDiscountPercent}%',
                      items: discountMenus,
                      onItemTap: _openMenuDetail,
                    ),
                    const SizedBox(height: 24),

                    // 6. Carousel Mitra Merchant Terdekat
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
            );
          },
        ),
      ),
      bottomNavigationBar: MerchantLocationBottomNav(
        currentIndex: 0,
        onTap: _handleBottomNavTap,
      ),
    );
  }
}
