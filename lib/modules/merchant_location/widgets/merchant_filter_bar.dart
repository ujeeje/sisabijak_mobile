import 'package:flutter/material.dart';

/// Bar pencarian cepat & chip filter untuk menyaring merchant pada peta
/// dan daftar menu secara bersamaan (peningkatan UX).
class MerchantFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  const MerchantFilterBar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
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
              hintText: 'Search merchants, coffee, croissants, or addresses...',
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
      ],
    );
  }
}
