import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../models/user_area.dart';

/// Bottom sheet pemilih area lokasi user ketika dropdown
/// "Depok, Jawa Barat v" pada header diklik.
/// Mendukung pencarian alamat via OpenStreetMap Nominatim serta area preset.
class LocationPickerSheet extends StatefulWidget {
  final UserArea currentArea;
  final List<UserArea> presetAreas;
  final Future<List<UserArea>> Function(String query) onSearchAreas;
  final Future<UserArea?> Function()? onUseCurrentLocation;

  const LocationPickerSheet({
    super.key,
    required this.currentArea,
    required this.presetAreas,
    required this.onSearchAreas,
    this.onUseCurrentLocation,
  });

  static Future<UserArea?> show(
    BuildContext context, {
    required UserArea currentArea,
    required List<UserArea> presetAreas,
    required Future<List<UserArea>> Function(String query) onSearchAreas,
    Future<UserArea?> Function()? onUseCurrentLocation,
  }) {
    return showModalBottomSheet<UserArea>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LocationPickerSheet(
        currentArea: currentArea,
        presetAreas: presetAreas,
        onSearchAreas: onSearchAreas,
        onUseCurrentLocation: onUseCurrentLocation,
      ),
    );
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<UserArea> _results;
  bool _isSearching = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _results = widget.presetAreas;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isSearching = true);
    final found = await widget.onSearchAreas(query);
    if (!mounted) return;
    setState(() {
      _results = found;
      _isSearching = false;
    });
  }

  Future<void> _handleUseCurrentLocation() async {
    if (widget.onUseCurrentLocation == null || _isLocating) return;
    setState(() => _isLocating = true);
    try {
      final detected = await widget.onUseCurrentLocation!();
      if (!mounted) return;
      if (detected != null) {
        Navigator.of(context).pop(detected);
        return;
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9E0DB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'Select Search Location',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.figmaForestBrand,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Merchant distances and map focus will adjust to your selected area.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7770)),
              ),
              if (widget.onUseCurrentLocation != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isLocating ? null : _handleUseCurrentLocation,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.figmaForestBrand,
                      backgroundColor: const Color(0xFFEAF4ED),
                      side: const BorderSide(color: Color(0xFFBBD7C4)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isLocating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.figmaForestBrand,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, size: 18),
                    label: Text(
                      _isLocating
                          ? 'Detecting your GPS location...'
                          : 'Use my current location',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Input cari alamat (terhubung OpenStreetMap Nominatim)
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _performSearch,
                onChanged: (value) {
                  if (value.trim().isEmpty) {
                    setState(() => _results = widget.presetAreas);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Search district, street, or campus...',
                  hintStyle: const TextStyle(fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: 'Search address',
                    icon: _isSearching
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.primary,
                          ),
                    onPressed: () => _performSearch(_searchController.text),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF4F7F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE1E8E3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE1E8E3)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: _results.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'Area not found. Try another keyword.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7770),
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _results.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: Color(0xFFF0F3F1)),
                        itemBuilder: (context, index) {
                          final area = _results[index];
                          final isCurrent = area.id == widget.currentArea.id;

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? AppColors.primary.withValues(alpha: 0.14)
                                    : const Color(0xFFF2F6F3),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.location_on_rounded,
                                color: isCurrent
                                    ? AppColors.primary
                                    : const Color(0xFF6B7770),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              area.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isCurrent
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: const Color(0xFF18201B),
                              ),
                            ),
                            subtitle: Text(
                              area.sublabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7770),
                              ),
                            ),
                            trailing: isCurrent
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(area),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
