import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../config/maps_config.dart';
import '../models/merchant_location.dart';
import '../models/merchant_menu_item.dart';
import '../models/user_area.dart';
import '../services/google_maps_api_service.dart';

/// Widget Peta interaktif berbasis **OpenStreetMap (`flutter_map`)** sesuai
/// desain Figma **Nearby Partner Map**:
/// - Pemilih radius **`1 km` | `3 km` | `5 km`** di kiri atas
/// - Tombol **`Expand`** di kanan atas (atau kontrol peta pada mode fullscreen)
/// - Custom pin diskon bergaya bubble (`-65%`, `-60%`, `-55%`, `-50%`)
/// - Lingkaran radius pencarian sekitar titik hijau user
/// - Floating preview card merchant terpilih di bagian bawah + tombol **`Details`**
class MerchantGoogleMapCard extends StatelessWidget {
  final MapController mapController;
  final UserArea userArea;
  final List<MerchantLocation> merchants;
  final MerchantLocation? selectedMerchant;
  final MerchantMenuItem? selectedMerchantTopDeal;
  final RouteEstimate? selectedMerchantRoute;
  final int Function(String merchantId) discountPercentForMerchant;
  final double selectedRadiusKm;
  final ValueChanged<double> onRadiusChanged;
  final MerchantMapStyle mapStyle;
  final ValueChanged<MerchantMapStyle> onMapStyleChanged;
  final ValueChanged<MerchantLocation> onMerchantTapped;
  final VoidCallback onDetailsTap;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final VoidCallback? onRecenter;
  final VoidCallback? onExpandFullscreen;
  final double height;
  final double borderRadius;
  final double topControlsOffset;
  final bool showFullscreenControls;

  const MerchantGoogleMapCard({
    super.key,
    required this.mapController,
    required this.userArea,
    required this.merchants,
    required this.selectedMerchant,
    required this.selectedMerchantTopDeal,
    required this.selectedMerchantRoute,
    required this.discountPercentForMerchant,
    required this.selectedRadiusKm,
    required this.onRadiusChanged,
    required this.mapStyle,
    required this.onMapStyleChanged,
    required this.onMerchantTapped,
    required this.onDetailsTap,
    this.onZoomIn,
    this.onZoomOut,
    this.onRecenter,
    this.onExpandFullscreen,
    this.height = 258,
    this.borderRadius = 18,
    this.topControlsOffset = 12,
    this.showFullscreenControls = false,
  });

  List<Marker> _buildMarkers() {
    final markers = <Marker>[
      // Titik posisi user (bulatan hijau tua dengan cincin putih)
      Marker(
        point: userArea.latLng,
        width: 34,
        height: 34,
        child: Tooltip(
          message: 'Your location: ${userArea.label}',
          child: Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFF11653E).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: const Color(0xFF11653E),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ];

    final sortedMerchants = [...merchants]
      ..sort((a, b) {
        final aSel = a.id == selectedMerchant?.id ? 1 : 0;
        final bSel = b.id == selectedMerchant?.id ? 1 : 0;
        return aSel.compareTo(bSel);
      });

    for (final merchant in sortedMerchants) {
      final bool isSelected = selectedMerchant?.id == merchant.id;
      final int discount = discountPercentForMerchant(merchant.id);
      final String badgeText = discount > 0 ? '-$discount%' : merchant.name;

      markers.add(
        Marker(
          point: merchant.latLng,
          width: discount > 0 ? 74 : 96,
          height: 38,
          child: GestureDetector(
            onTap: () => onMerchantTapped(merchant),
            child: _DiscountPinBubble(label: badgeText, isSelected: isSelected),
          ),
        ),
      );
    }

    return markers;
  }

  List<CircleMarker> _buildCircles() {
    return [
      CircleMarker(
        point: userArea.latLng,
        radius: selectedRadiusKm * 1000.0,
        useRadiusInMeter: true,
        color: const Color(0xFF11653E).withValues(alpha: 0.07),
        borderColor: const Color(0xFF11653E).withValues(alpha: 0.35),
        borderStrokeWidth: 1.4,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE9F0EC),
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderRadius > 0
            ? Border.all(color: const Color(0xFFE0E8E3))
            : null,
        boxShadow: borderRadius > 0
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      clipBehavior: borderRadius > 0 ? Clip.antiAlias : Clip.none,
      child: Stack(
        children: [
          // === Peta OpenStreetMap Interaktif ===
          Positioned.fill(
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: userArea.latLng,
                initialZoom: MapsConfig.defaultZoom,
                minZoom: MapsConfig.minZoom,
                maxZoom: MapsConfig.maxZoom,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  key: ValueKey(mapStyle),
                  urlTemplate: MapsConfig.tileUrlFor(mapStyle),
                  userAgentPackageName: MapsConfig.userAgentPackageName,
                ),
                CircleLayer(circles: _buildCircles()),
                MarkerLayer(markers: _buildMarkers()),
              ],
            ),
          ),

          // === Kiri Atas: Pemilih Radius 1 km | 3 km | 5 km ===
          Positioned(
            top: topControlsOffset,
            left: 12,
            child: _RadiusSelectorPill(
              selectedRadiusKm: selectedRadiusKm,
              onRadiusChanged: onRadiusChanged,
            ),
          ),

          // === Kanan Atas: Tombol Expand (atau kontrol zoom/satelit di mode fullscreen) ===
          Positioned(
            top: topControlsOffset,
            right: 12,
            child: showFullscreenControls
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _MapStyleSwitchChip(
                        mapStyle: mapStyle,
                        onChanged: onMapStyleChanged,
                      ),
                      const SizedBox(height: 8),
                      if (onZoomIn != null && onZoomOut != null)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MapIconButton(
                                icon: Icons.add_rounded,
                                tooltip: 'Zoom in',
                                onTap: onZoomIn!,
                              ),
                              const SizedBox(
                                width: 22,
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFFE6E9E7),
                                ),
                              ),
                              _MapIconButton(
                                icon: Icons.remove_rounded,
                                tooltip: 'Zoom out',
                                onTap: onZoomOut!,
                              ),
                            ],
                          ),
                        ),
                      if (onRecenter != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: _MapIconButton(
                            icon: Icons.my_location_rounded,
                            iconColor: const Color(0xFF11653E),
                            tooltip: 'Recenter map',
                            onTap: onRecenter!,
                          ),
                        ),
                      ],
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onRecenter != null) ...[
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          elevation: 2,
                          shadowColor: Colors.black.withValues(alpha: 0.12),
                          child: _MapIconButton(
                            icon: Icons.my_location_rounded,
                            iconColor: const Color(0xFF11653E),
                            tooltip: 'Use current GPS location',
                            onTap: onRecenter!,
                          ),
                        ),
                        if (onExpandFullscreen != null)
                          const SizedBox(width: 6),
                      ],
                      if (onExpandFullscreen != null)
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          elevation: 2,
                          shadowColor: Colors.black.withValues(alpha: 0.12),
                          child: InkWell(
                            onTap: onExpandFullscreen,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE4EAE6),
                                ),
                              ),
                              child: const Text(
                                'Expand',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF18201B),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),

          // === Floating Card Merchant Terpilih di Bawah Peta ===
          if (selectedMerchant != null && !showFullscreenControls)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: _SelectedMerchantOverlayCard(
                merchant: selectedMerchant!,
                topDeal: selectedMerchantTopDeal,
                discountPercent: discountPercentForMerchant(
                  selectedMerchant!.id,
                ),
                routeEstimate: selectedMerchantRoute,
                onDetailsTap: onDetailsTap,
              ),
            ),
        ],
      ),
    );
  }
}

/// Pin diskon berbentuk speech-bubble persis seperti desain Figma (`-65%`, `-60%`).
class _DiscountPinBubble extends StatelessWidget {
  final String label;
  final bool isSelected;

  const _DiscountPinBubble({required this.label, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected ? const Color(0xFF11653E) : Colors.white;
    final fgColor = isSelected ? Colors.white : const Color(0xFFD05A2B);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? null
                : Border.all(color: const Color(0xFFE4EAE6), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isSelected ? 0.24 : 0.14),
                blurRadius: isSelected ? 8 : 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: fgColor,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(10, 5),
          painter: _PinPointerPainter(color: bgColor),
        ),
      ],
    );
  }
}

class _PinPointerPainter extends CustomPainter {
  final Color color;
  const _PinPointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PinPointerPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _RadiusSelectorPill extends StatelessWidget {
  final double selectedRadiusKm;
  final ValueChanged<double> onRadiusChanged;

  const _RadiusSelectorPill({
    required this.selectedRadiusKm,
    required this.onRadiusChanged,
  });

  static const _options = [1.0, 3.0, 5.0];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE4EAE6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _options.map((km) {
          final isSelected = (selectedRadiusKm - km).abs() < 0.05;
          return GestureDetector(
            onTap: () => onRadiusChanged(km),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF11653E)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${km.round()} km',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF4F5D55),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MapStyleSwitchChip extends StatelessWidget {
  final MerchantMapStyle mapStyle;
  final ValueChanged<MerchantMapStyle> onChanged;

  const _MapStyleSwitchChip({required this.mapStyle, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isSat = mapStyle == MerchantMapStyle.satellite;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      elevation: 2,
      child: InkWell(
        onTap: () => onChanged(
          isSat ? MerchantMapStyle.standard : MerchantMapStyle.satellite,
        ),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSat ? Icons.map_outlined : Icons.satellite_alt_rounded,
                size: 15,
                color: const Color(0xFF11653E),
              ),
              const SizedBox(width: 5),
              Text(
                isSat ? 'Map' : 'Satellite',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF18201B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = const Color(0xFF3E4A43),
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 19, color: iconColor),
        ),
      ),
    );
  }
}

class _SelectedMerchantOverlayCard extends StatelessWidget {
  final MerchantLocation merchant;
  final MerchantMenuItem? topDeal;
  final int discountPercent;
  final RouteEstimate? routeEstimate;
  final VoidCallback onDetailsTap;

  const _SelectedMerchantOverlayCard({
    required this.merchant,
    required this.topDeal,
    required this.discountPercent,
    required this.routeEstimate,
    required this.onDetailsTap,
  });

  @override
  Widget build(BuildContext context) {
    final distanceLabel =
        routeEstimate?.distanceText ?? merchant.formattedDistance;
    final pickupLabel = topDeal != null
        ? 'Pickup ${topDeal!.formattedPickupWindow}'
        : merchant.openHours;
    final stockLabel = topDeal != null
        ? '${topDeal!.stock} left'
        : '${merchant.activeSurplusCount} left';

    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          merchant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF18201B),
                          ),
                        ),
                      ),
                      if (discountPercent > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '-$discountPercent%',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD05A2B),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$distanceLabel · $pickupLabel · $stockLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF5D6B62),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${merchant.latitude.toStringAsFixed(5)}, '
                    '${merchant.longitude.toStringAsFixed(5)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF839188),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: onDetailsTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF11653E),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 9,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Details',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
