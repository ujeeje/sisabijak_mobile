import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../common/constants/colors.dart';
import '../config/maps_config.dart';
import '../models/merchant_location.dart';
import '../models/user_area.dart';
import '../services/google_maps_api_service.dart';

/// Widget Peta interaktif berbasis **OpenStreetMap (`flutter_map`)**
/// — 100% gratis tanpa API Key & tanpa Billing, bekerja mulus di Web & Mobile:
/// - Toggle "Map | Satellite" di kiri atas (CARTO/OSM & Esri World Imagery)
/// - Tombol Zoom (+) / (-) & Recenter di kanan atas
/// - Custom Flutter widget markers per merchant + lingkaran radius pencarian
/// - Floating preview card merchant saat pin diklik
class MerchantGoogleMapCard extends StatelessWidget {
  final MapController mapController;
  final UserArea userArea;
  final List<MerchantLocation> merchants;
  final MerchantLocation? selectedMerchant;
  final RouteEstimate? selectedMerchantRoute;
  final bool isFilteringByMerchant;
  final MerchantMapStyle mapStyle;
  final double height;
  final double borderRadius;
  final double topControlsOffset;
  final ValueChanged<MerchantMapStyle> onMapStyleChanged;
  final ValueChanged<MerchantLocation> onMerchantTapped;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onRecenter;
  final VoidCallback onToggleFilterByMerchant;
  final VoidCallback onClearSelectedMerchant;
  final VoidCallback? onExpandFullscreen;

  const MerchantGoogleMapCard({
    super.key,
    required this.mapController,
    required this.userArea,
    required this.merchants,
    required this.selectedMerchant,
    required this.selectedMerchantRoute,
    required this.isFilteringByMerchant,
    required this.mapStyle,
    required this.onMapStyleChanged,
    required this.onMerchantTapped,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onRecenter,
    required this.onToggleFilterByMerchant,
    required this.onClearSelectedMerchant,
    this.onExpandFullscreen,
    this.height = 248,
    this.borderRadius = 18,
    this.topControlsOffset = 12,
  });

  List<Marker> _buildMarkers() {
    final markers = <Marker>[
      // Pin posisi area user (titik biru dengan cincin putih)
      Marker(
        point: userArea.latLng,
        width: 34,
        height: 34,
        child: Tooltip(
          message: 'Lokasimu: ${userArea.label}',
          child: Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8).withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A73E8),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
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

    // Render pin yang tidak dipilih dulu, lalu pin terpilih di paling atas (z-order)
    final sortedMerchants = [...merchants]
      ..sort((a, b) {
        final aSel = a.id == selectedMerchant?.id ? 1 : 0;
        final bSel = b.id == selectedMerchant?.id ? 1 : 0;
        return aSel.compareTo(bSel);
      });

    for (final merchant in sortedMerchants) {
      final bool isSelected = selectedMerchant?.id == merchant.id;
      markers.add(
        Marker(
          point: merchant.latLng,
          width: isSelected ? 148 : 44,
          height: isSelected ? 64 : 44,
          child: GestureDetector(
            onTap: () => onMerchantTapped(merchant),
            child: _MerchantPinWidget(
              merchant: merchant,
              isSelected: isSelected,
            ),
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
        radius: MapsConfig.defaultSearchRadiusMeters,
        useRadiusInMeter: true,
        color: AppColors.primary.withValues(alpha: 0.08),
        borderColor: AppColors.primary.withValues(alpha: 0.35),
        borderStrokeWidth: 1.5,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFEA),
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderRadius > 0
            ? Border.all(color: const Color(0xFFE2E8E4))
            : null,
        boxShadow: borderRadius > 0
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      clipBehavior: borderRadius > 0 ? Clip.antiAlias : Clip.none,
      child: Stack(
        children: [
          // === Peta OpenStreetMap Interaktif (flutter_map) ===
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

          // === Toggle "Map | Satellite" kiri atas (persis desain Figma) ===
          Positioned(
            top: topControlsOffset,
            left: 12,
            child: _MapStyleTogglePill(
              mapStyle: mapStyle,
              onChanged: onMapStyleChanged,
            ),
          ),

          // === Stack kontrol kanan atas: (+), (-), Recenter, & Fullscreen ===
          Positioned(
            top: topControlsOffset,
            right: 12,
            child: Column(
              children: [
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
                      _MapControlButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Perbesar peta',
                        onTap: onZoomIn,
                      ),
                      const SizedBox(
                        width: 24,
                        child: Divider(height: 1, color: Color(0xFFE6E9E7)),
                      ),
                      _MapControlButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Perkecil peta',
                        onTap: onZoomOut,
                      ),
                    ],
                  ),
                ),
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
                  child: _MapControlButton(
                    icon: Icons.my_location_rounded,
                    iconColor: AppColors.secondary,
                    tooltip: 'Pusatkan ke lokasimu',
                    onTap: onRecenter,
                  ),
                ),
                if (onExpandFullscreen != null) ...[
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
                    child: _MapControlButton(
                      icon: Icons.open_in_full_rounded,
                      iconColor: AppColors.primary,
                      tooltip: 'Buka peta layar penuh',
                      onTap: onExpandFullscreen!,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // === Atribusi OpenStreetMap / Esri di kiri bawah ===
          if (selectedMerchant == null)
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  MapsConfig.attributionFor(mapStyle),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4B5750),
                  ),
                ),
              ),
            ),

          // === Floating Card Merchant Terpilih saat pin ditekan ===
          if (selectedMerchant != null)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: _SelectedMerchantOverlayCard(
                merchant: selectedMerchant!,
                routeEstimate: selectedMerchantRoute,
                isFiltering: isFilteringByMerchant,
                onToggleFilter: onToggleFilterByMerchant,
                onClose: onClearSelectedMerchant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Pin kustom Flutter untuk setiap merchant pada peta OpenStreetMap.
class _MerchantPinWidget extends StatelessWidget {
  final MerchantLocation merchant;
  final bool isSelected;

  const _MerchantPinWidget({required this.merchant, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final Color pinColor = isSelected
        ? AppColors.secondary
        : merchant.isOpen
        ? AppColors.primary
        : const Color(0xFFC62828);

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isSelected)
          Container(
            margin: const EdgeInsets.only(bottom: 3),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF18201B).withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              merchant.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: isSelected ? 36 : 30,
          height: isSelected ? 36 : 30,
          decoration: BoxDecoration(
            color: pinColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.storefront_rounded,
            color: Colors.white,
            size: isSelected ? 18 : 15,
          ),
        ),
      ],
    );
  }
}

class _MapStyleTogglePill extends StatelessWidget {
  final MerchantMapStyle mapStyle;
  final ValueChanged<MerchantMapStyle> onChanged;

  const _MapStyleTogglePill({required this.mapStyle, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final bool isStandard = mapStyle == MerchantMapStyle.standard;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSegment(
            label: 'Map',
            active: isStandard,
            onTap: () => onChanged(MerchantMapStyle.standard),
            isLeft: true,
          ),
          Container(width: 1, height: 20, color: const Color(0xFFE5E9E6)),
          _buildSegment(
            label: 'Satellite',
            active: !isStandard,
            onTap: () => onChanged(MerchantMapStyle.satellite),
            isLeft: false,
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required String label,
    required bool active,
    required VoidCallback onTap,
    required bool isLeft,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.horizontal(
        left: isLeft ? const Radius.circular(8) : Radius.zero,
        right: !isLeft ? const Radius.circular(8) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? const Color(0xFF18201B) : const Color(0xFF7B8780),
          ),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _MapControlButton({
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
  final RouteEstimate? routeEstimate;
  final bool isFiltering;
  final VoidCallback onToggleFilter;
  final VoidCallback onClose;

  const _SelectedMerchantOverlayCard({
    required this.merchant,
    required this.routeEstimate,
    required this.isFiltering,
    required this.onToggleFilter,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final distanceLabel =
        routeEstimate?.distanceText ?? merchant.formattedDistance;
    final etaLabel =
        routeEstimate?.durationText ?? '${merchant.estimatedMinutes} mnt';

    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    merchant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF18201B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$distanceLabel · $etaLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF5D6B62),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: Color(0xFFF5A623),
                      ),
                      Text(
                        ' ${merchant.rating.toStringAsFixed(1)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3E4A43),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${merchant.latitude.toStringAsFixed(5)}, '
                    '${merchant.longitude.toStringAsFixed(5)}'
                    '${merchant.address.isNotEmpty ? ' · ${merchant.address}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF7B8780),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onToggleFilter,
              style: TextButton.styleFrom(
                backgroundColor: isFiltering
                    ? AppColors.primary
                    : const Color(0xFFEAF3EC),
                foregroundColor: isFiltering ? Colors.white : AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                isFiltering ? 'Semua' : 'Lihat Menu',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 2),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 17),
              color: const Color(0xFF6B7770),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
