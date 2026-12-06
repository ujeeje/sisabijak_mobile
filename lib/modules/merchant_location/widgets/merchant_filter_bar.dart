import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../controllers/merchant_location_controller.dart';

/// Bar pencarian cepat & chip filter untuk menyaring merchant pada peta
/// dan daftar menu secara bersamaan (peningkatan UX).
class MerchantFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final MerchantQuickFilter activeFilter;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<MerchantQuickFilter> onFilterSelected;

  const MerchantFilterBar({
    super.key,
    required this.searchController,
    required this.activeFilter,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kolom cari merchant / menu
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F8F6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE3EAE5)),
          ),
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 13.5, color: Color(0xFF1B241E)),
            decoration: InputDecoration(
              hintText: 'Cari merchant, kopi, croissant, atau alamat...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: Color(0xFF839188),
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: Color(0xFF5D6B62),
              ),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFF5D6B62),
                      ),
                      onPressed: onClearSearch,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Chip filter horizontal
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: MerchantQuickFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = MerchantQuickFilter.values[index];
              final isSelected = filter == activeFilter;

              return GestureDetector(
                onTap: () => onFilterSelected(filter),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : const Color(0xFFF3F6F4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFFE0E7E2),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    filter.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF47544C),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
