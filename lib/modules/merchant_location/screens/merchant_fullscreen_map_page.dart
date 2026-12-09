import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../common/constants/colors.dart';
import '../config/maps_config.dart';
import '../controllers/merchant_location_controller.dart';
import '../models/merchant_location.dart';
import '../services/device_location_service.dart';
import '../widgets/merchant_google_map_card.dart';

/// Halaman Peta Layar Penuh berbasis OpenStreetMap agar user dapat menjelajahi
/// seluruh titik merchant secara leluasa dengan carousel kartu merchant di bawah.
class MerchantFullscreenMapPage extends StatefulWidget {
  final MerchantLocationController controller;

  const MerchantFullscreenMapPage({super.key, required this.controller});

  @override
  State<MerchantFullscreenMapPage> createState() =>
      _MerchantFullscreenMapPageState();
}

class _MerchantFullscreenMapPageState extends State<MerchantFullscreenMapPage> {
  final MapController _mapController = MapController();
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    final merchants = widget.controller.filteredMerchants;
    final selectedId = widget.controller.selectedMerchant?.id;
    final initialIndex = selectedId == null
        ? 0
        : merchants
              .indexWhere((m) => m.id == selectedId)
              .clamp(0, merchants.isEmpty ? 0 : merchants.length - 1);
    _pageController = PageController(
      initialPage: initialIndex,
      viewportFraction: 0.86,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = widget.controller.selectedMerchant;
      if (selected != null) {
        _moveCamera(selected.latLng, zoom: MapsConfig.focusedMerchantZoom);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _moveCamera(LatLng target, {double? zoom}) {
    try {
      _mapController.move(target, zoom ?? MapsConfig.focusedMerchantZoom);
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

  double _zoomForRadius(double radiusKm) {
    if (radiusKm <= 1.0) return 15.2;
    if (radiusKm <= 3.0) return 13.8;
    return 12.8;
  }

  void _onMarkerTapped(MerchantLocation merchant) {
    widget.controller.selectMerchant(merchant);
    _moveCamera(merchant.latLng);

    final index = widget.controller.filteredMerchants.indexWhere(
      (m) => m.id == merchant.id,
    );
    if (index >= 0 && _pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final merchants = widget.controller.filteredMerchants;
          final selected = widget.controller.selectedMerchant;

          return Stack(
            fit: StackFit.expand,
            children: [
              // Peta OpenStreetMap layar penuh
              Positioned.fill(
                child: MerchantGoogleMapCard(
                  mapController: _mapController,
                  height: double.infinity,
                  borderRadius: 0,
                  topControlsOffset: MediaQuery.of(context).padding.top + 68,
                  showFullscreenControls: true,
                  userArea: widget.controller.selectedArea,
                  merchants: merchants,
                  selectedMerchant: selected,
                  selectedMerchantTopDeal: selected == null
                      ? null
                      : widget.controller.topDealForMerchant(selected.id),
                  selectedMerchantRoute:
                      widget.controller.selectedMerchantRoute,
                  discountPercentForMerchant:
                      widget.controller.topDiscountForMerchant,
                  selectedRadiusKm: widget.controller.selectedRadiusKm,
                  onRadiusChanged: (km) {
                    widget.controller.setRadiusKm(km);
                    _moveCamera(
                      widget.controller.selectedArea.latLng,
                      zoom: _zoomForRadius(km),
                    );
                  },
                  mapStyle: widget.controller.mapStyle,
                  onMapStyleChanged: widget.controller.setMapStyle,
                  onMerchantTapped: _onMarkerTapped,
                  onDetailsTap: () {},
                  onZoomIn: () => _zoomBy(1.0),
                  onZoomOut: () => _zoomBy(-1.0),
                  onRecenter: () async {
                    final result = await widget.controller.useCurrentLocation();
                    if (!context.mounted) return;
                    if (result.isSuccess) {
                      _moveCamera(
                        widget.controller.selectedArea.latLng,
                        zoom: _zoomForRadius(
                          widget.controller.selectedRadiusKm,
                        ),
                      );
                    } else {
                      _moveCamera(
                        widget.controller.selectedArea.latLng,
                        zoom: _zoomForRadius(
                          widget.controller.selectedRadiusKm,
                        ),
                      );
                      if (result.message != null) {
                        final canOpenSettings =
                            result.status ==
                                DeviceLocationStatus.serviceDisabled ||
                            result.status ==
                                DeviceLocationStatus.permissionDeniedForever;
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
                                      if (result.status ==
                                          DeviceLocationStatus
                                              .serviceDisabled) {
                                        widget.controller
                                            .openLocationSettings();
                                      } else {
                                        widget.controller.openAppSettings();
                                      }
                                    },
                                  )
                                : null,
                          ),
                        );
                      }
                    }
                  },
                ),
              ),

              // Tombol Kembali & Info Area melayang di atas
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Row(
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 3,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: const Color(0xFF18201B),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Material(
                            color: Colors.white.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(14),
                            elevation: 3,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${widget.controller.selectedArea.label} '
                                      '(${merchants.length} outlets)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF18201B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Carousel Kartu Merchant di bagian bawah peta
              if (merchants.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 22,
                  height: 156,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: merchants.length,
                    onPageChanged: (index) {
                      final merchant = merchants[index];
                      widget.controller.selectMerchant(merchant);
                      _moveCamera(merchant.latLng);
                    },
                    itemBuilder: (context, index) {
                      final merchant = merchants[index];
                      final isSelected = selected?.id == merchant.id;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: _FullscreenMerchantCard(
                          merchant: merchant,
                          isSelected: isSelected,
                          onSelectMenu: () {
                            widget.controller.selectMerchant(
                              merchant,
                              filterMenus: true,
                            );
                            Navigator.of(context).pop(merchant);
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FullscreenMerchantCard extends StatelessWidget {
  final MerchantLocation merchant;
  final bool isSelected;
  final VoidCallback onSelectMenu;

  const _FullscreenMerchantCard({
    required this.merchant,
    required this.isSelected,
    required this.onSelectMenu,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? const Color(0xFF11653E) : const Color(0xFFE3EAE5),
          width: isSelected ? 1.8 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  merchant.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF18201B),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: merchant.isOpen
                      ? const Color(0xFFE6F4EA)
                      : const Color(0xFFFCE8E6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  merchant.isOpen ? 'Open' : 'Closed',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: merchant.isOpen
                        ? const Color(0xFF11653E)
                        : const Color(0xFFC62828),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${merchant.latitude.toStringAsFixed(5)}, '
            '${merchant.longitude.toStringAsFixed(5)} · ${merchant.address}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7770)),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.near_me_outlined,
                size: 14,
                color: Color(0xFF11653E),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${merchant.formattedDistance} (${merchant.estimatedMinutes} min)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3E4A43),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.star_rounded,
                size: 15,
                color: Color(0xFFF5A623),
              ),
              Text(
                ' ${merchant.rating.toStringAsFixed(1)} (${merchant.reviewCount})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF3E4A43),
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Flexible(
                child: Text(
                  'Hours: ${merchant.openHours}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF7B8780),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: onSelectMenu,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF11653E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Details',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
