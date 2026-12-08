import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../authentication/services/auth_service.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_location/config/maps_config.dart';
import '../../merchant_location/controllers/merchant_location_controller.dart';
import '../../merchant_location/models/merchant_location.dart';
import '../../merchant_location/screens/merchant_fullscreen_map_page.dart';
import '../../merchant_location/widgets/location_picker_sheet.dart';
import '../../merchant_location/widgets/merchant_google_map_card.dart';
import '../../merchant_location/widgets/merchant_stats_banner.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../order/screens/merchant_orders_page.dart';
import '../../order/screens/qr_validator_page.dart';

/// Homepage khusus untuk role **Merchant** (tab `Home` pada `MerchantBottomNav`).
/// Menampilkan ringkasan mitra, akses cepat ke Products / Incoming Orders /
/// Claim QR Validator, serta peta lokasi gerai mitra secara interaktif.
class HomeMerchantPage extends StatefulWidget {
  final MerchantLocationController? controller;

  const HomeMerchantPage({super.key, this.controller});

  @override
  State<HomeMerchantPage> createState() => _HomeMerchantPageState();
}

class _HomeMerchantPageState extends State<HomeMerchantPage> {
  late final MerchantLocationController _controller;
  late final bool _ownsController;

  final ScrollController _scrollController = ScrollController();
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
    _scrollController.dispose();
    _searchController.dispose();
    _mapController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  String _displayName() {
    final user = AuthService.instance.currentUser;
    if (user == null) return 'Merchant Partner';
    final full = '${user.firstName} ${user.lastName}'.trim();
    if (full.isNotEmpty) return full;
    return user.username.isNotEmpty ? user.username : 'Merchant Partner';
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MP';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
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

  Future<void> _openLocationPicker() async {
    final picked = await LocationPickerSheet.show(
      context,
      currentArea: _controller.selectedArea,
      presetAreas: _controller.presetAreas,
      onSearchAreas: _controller.searchAreas,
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
    final selected = await Navigator.push<MerchantLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => MerchantFullscreenMapPage(controller: _controller),
      ),
    );
    if (selected != null) {
      _moveCamera(selected.latLng, zoom: MapsConfig.focusedMerchantZoom);
    }
  }

  void _handleBottomTab(int index) {
    if (index == 0) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    final Widget? target = switch (index) {
      1 => const MyProductsPage(),
      2 => const MerchantOrdersPage(),
      3 => const ConsumerProfilePage(isMerchant: true),
      _ => null,
    };

    if (target != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => target),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final merchantName = _displayName();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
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
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Bar: Search + Validate QR Shortcut
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F6F4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE6ECE8),
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _controller.setSearchQuery,
                              textInputAction: TextInputAction.search,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF18201B),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search partner outlets or surplus deals...',
                                hintStyle: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF8C9991),
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 19,
                                  color: Color(0xFF6B7770),
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 17,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          _controller.setSearchQuery('');
                                        },
                                      )
                                    : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Tooltip(
                          message: 'Validate Claim QR',
                          child: Material(
                            color: const Color(0xFF11653E),
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const QrValidatorPage(),
                                ),
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  Icons.qr_code_scanner_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFEDF1EE)),
                    const SizedBox(height: 12),

                    // Merchant Greeting & Store Area
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _handleBottomTab(3),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF11653E), Color(0xFF2E8555)],
                              ),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _initials(merchantName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hi, $merchantName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B7770),
                                ),
                              ),
                              const SizedBox(height: 2),
                              InkWell(
                                onTap: _openLocationPicker,
                                borderRadius: BorderRadius.circular(8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.storefront_outlined,
                                      size: 15,
                                      color: Color(0xFF11653E),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        _controller.selectedArea.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF18201B),
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 17,
                                      color: Color(0xFF5D6B62),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Platform Stats Overview
                    MerchantStatsBanner(
                      stats: _controller.stats,
                      nearbyCount: merchants.length,
                      radiusKm: _controller.selectedRadiusKm,
                      availableDealsCount: discountMenus.length,
                      maxDiscountPercent: _controller.maxDiscountPercent,
                    ),
                    const SizedBox(height: 20),

                    // Quick Management Actions
                    const Text(
                      'Merchant Workspace',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF18201B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MerchantQuickCard(
                            icon: Icons.inventory_2_outlined,
                            title: 'My Products',
                            subtitle: 'Manage daily surplus stock',
                            onTap: () => _handleBottomTab(1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MerchantQuickCard(
                            icon: Icons.receipt_long_outlined,
                            title: 'Incoming Orders',
                            subtitle: 'Track pickup & payouts',
                            onTap: () => _handleBottomTab(2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MerchantQuickCard(
                            icon: Icons.qr_code_scanner_rounded,
                            title: 'Validate QR',
                            subtitle: 'Verify consumer claims',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const QrValidatorPage(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MerchantQuickCard(
                            icon: Icons.map_outlined,
                            title: 'Full Partner Map',
                            subtitle: 'Inspect store coordinates',
                            onTap: _openFullscreenMap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Nearby Partner Map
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
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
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
                    MerchantGoogleMapCard(
                      mapController: _mapController,
                      userArea: _controller.selectedArea,
                      merchants: merchants,
                      selectedMerchant: selectedMerchant,
                      selectedMerchantTopDeal: selectedTopDeal,
                      selectedMerchantRoute: _controller.selectedMerchantRoute,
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
                      onMerchantTapped: (merchant) {
                        _controller.selectMerchant(merchant);
                        _moveCamera(
                          merchant.latLng,
                          zoom: MapsConfig.focusedMerchantZoom,
                        );
                      },
                      onDetailsTap: _openFullscreenMap,
                      onExpandFullscreen: _openFullscreenMap,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: MerchantBottomNav(
        currentIndex: 0,
        onTap: _handleBottomTab,
      ),
    );
  }
}

class _MerchantQuickCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MerchantQuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF6F9F7),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4ECE7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F2E8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: const Color(0xFF11653E), size: 19),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF18201B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFF6B7770)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
