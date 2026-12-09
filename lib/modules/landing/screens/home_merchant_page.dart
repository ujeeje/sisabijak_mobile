import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/user_profile_avatar.dart';
import '../../authentication/models/auth_user.dart';
import '../../authentication/services/auth_service.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_location/config/maps_config.dart';
import '../../merchant_location/controllers/merchant_location_controller.dart';
import '../../merchant_location/models/merchant_location.dart';
import '../../merchant_location/models/user_area.dart';
import '../../merchant_location/screens/merchant_fullscreen_map_page.dart';
import '../../merchant_location/services/device_location_service.dart';
import '../../merchant_location/widgets/location_picker_sheet.dart';
import '../../merchant_location/widgets/merchant_google_map_card.dart';
import '../../merchant_location/widgets/merchant_stats_banner.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../order/screens/merchant_orders_page.dart';
import 'merchant_main_shell.dart';

/// Homepage khusus untuk role **Merchant** (tab `Home` pada `MerchantBottomNav`).
/// Ketika dibuka sebagai halaman root (`embeddedInShell == false`), membungkus
/// keempat tab Merchant dalam [MerchantMainShell] agar top bar dan bottom navbar
/// tetap diam sementara konten tengah bergeser horizontal.
class HomeMerchantPage extends StatelessWidget {
  final MerchantLocationController? controller;
  final int initialIndex;
  final bool embeddedInShell;
  final ValueListenable<String>? externalSearchQuery;
  final ValueChanged<int>? onSwitchTab;

  const HomeMerchantPage({
    super.key,
    this.controller,
    this.initialIndex = 0,
    this.embeddedInShell = false,
    this.externalSearchQuery,
    this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    if (!embeddedInShell) {
      return MerchantMainShell(
        initialIndex: initialIndex,
        mapController: controller,
      );
    }
    return _MerchantHomeBody(
      controller: controller,
      externalSearchQuery: externalSearchQuery,
      onSwitchTab: onSwitchTab,
    );
  }
}

class _MerchantHomeBody extends StatefulWidget {
  final MerchantLocationController? controller;
  final ValueListenable<String>? externalSearchQuery;
  final ValueChanged<int>? onSwitchTab;

  const _MerchantHomeBody({
    this.controller,
    this.externalSearchQuery,
    this.onSwitchTab,
  });

  @override
  State<_MerchantHomeBody> createState() => _MerchantHomeBodyState();
}

class _MerchantHomeBodyState extends State<_MerchantHomeBody> {
  late final MerchantLocationController _controller;
  late final bool _ownsController;

  final ScrollController _scrollController = ScrollController();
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
  void didUpdateWidget(covariant _MerchantHomeBody oldWidget) {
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
    _scrollController.dispose();
    _mapController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  String _displayName(AuthUser? user) {
    if (user == null) return 'Merchant Partner';
    final full = '${user.firstName} ${user.lastName}'.trim();
    if (full.isNotEmpty) return full;
    return user.username.isNotEmpty ? user.username : 'Merchant Partner';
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

    if (widget.onSwitchTab != null) {
      widget.onSwitchTab!(index);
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
        buildBottomTabSlideRoute(page: target, fromIndex: 0, toIndex: index),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthUser?>(
      valueListenable: AuthService.instance.currentUserNotifier,
      builder: (context, currentUser, _) {
        final merchantName = _displayName(currentUser);
        final merchantPhotoUrl = currentUser?.profilePhotoUrl ?? '';

        return ListenableBuilder(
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
                    // Merchant Greeting & Store Area
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _handleBottomTab(3),
                          borderRadius: BorderRadius.circular(24),
                          child: UserProfileAvatar(
                            displayName: merchantName,
                            photoUrl: merchantPhotoUrl,
                            size: 44,
                            darkVariant: true,
                            borderColor: Colors.white,
                            borderWidth: 1.5,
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
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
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
                            onTap: () => _handleBottomTab(2),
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
                      onRecenter: () => _detectCurrentLocation(),
                      onExpandFullscreen: _openFullscreenMap,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
