import 'package:flutter/material.dart';

/// Palet warna modul Merchant Product sesuai desain Figma.
class MerchantProductColors {
  MerchantProductColors._();

  static const Color white = Color(0xFFFFFFFF);
  static const Color mintTopBar = Color(0xFFEFF8EB);
  static const Color mintTopBarTranslucent = Color(0x80EFF8EB);
  static const Color pinePrimary = Color(0xFF385938);
  static const Color forestBrand = Color(0xFF1F4D2B);
  static const Color sageCardHeader = Color(0xFF9DB797);
  static const Color creamSurface = Color(0xFFF3F0ED);
  static const Color borderDark = Color(0xFF1E1E1E);
  static const Color borderMuted = Color(0xFFA8ADAC);
  static const Color inkDark = Color(0xFF090D09);
  static const Color textMuted = Color(0xFF7D827F);
  static const Color dialogBodyText = Color(0xFF505650);
  static const Color placeholderSearch = Color(0xFFD9D9D9);
  static const Color availableBorder = Color(0xFF6AA94D);
  static const Color dangerRed = Color(0xFFC0392B);
  static const Color dangerDialogButton = Color(0xFFBE3024);
  static const Color bottomNavActivePill = Color(0xFFE6F4E7);
  static const Color bottomNavDivider = Color(0xFFDADFDB);
  static const Color lightButtonText = Color(0xFFEEEEEE);
}

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Memformat angka menjadi format Rupiah bertitik, misal `Rp. 16.000`.
String formatMerchantRupiah(num amount) {
  final rounded = amount.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}Rp. ${buffer.toString()}';
}

/// Memformat angka ribuan tanpa prefix `Rp.`, misal `25.000`.
String formatPlainThousands(num amount) {
  final formatted = formatMerchantRupiah(amount);
  return formatted.replaceFirst('Rp. ', '');
}

/// Memformat rentang jadwal pickup seperti `29 Oct 2026, 17.00 – 21.00`.
String formatPickupWindow(DateTime start, DateTime end) {
  final startLocal = start.toLocal();
  final endLocal = end.toLocal();
  final sameDate =
      startLocal.year == endLocal.year &&
      startLocal.month == endLocal.month &&
      startLocal.day == endLocal.day;

  final startDate =
      '${startLocal.day} ${_shortMonths[startLocal.month - 1]} ${startLocal.year}';
  final startTime =
      '${_twoDigits(startLocal.hour)}.${_twoDigits(startLocal.minute)}';
  final endTime =
      '${_twoDigits(endLocal.hour)}.${_twoDigits(endLocal.minute)}';

  if (sameDate) {
    return '$startDate, $startTime – $endTime';
  }
  final endDate =
      '${endLocal.day} ${_shortMonths[endLocal.month - 1]} ${endLocal.year}';
  return '$startDate, $startTime – $endDate, $endTime';
}

/// Memformat tanggal & jam input form menjadi `dd/MM/yyyy HH:mm`.
String formatPickupInputDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year} '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

class SisaBijakBrandMark extends StatelessWidget {
  final double size;
  final double borderRadius;

  const SisaBijakBrandMark({
    super.key,
    this.size = 28,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: MerchantProductColors.white,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/tinysisabijaklogo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.eco,
          size: size * 0.72,
          color: MerchantProductColors.forestBrand,
        ),
      ),
    );
  }
}

/// Top navbar pada halaman list produk merchant (logo, search bar, tombol logout).
class MerchantSearchTopBar extends StatelessWidget {
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onLogoTap;
  final VoidCallback? onLogoutTap;
  final String searchHint;

  const MerchantSearchTopBar({
    super.key,
    this.searchController,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.onLogoTap,
    this.onLogoutTap,
    this.searchHint = 'Search here',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: MerchantProductColors.mintTopBar,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: onLogoTap,
            child: const SisaBijakBrandMark(size: 34, borderRadius: 8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: MerchantProductColors.pinePrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    size: 16,
                    color: MerchantProductColors.placeholderSearch,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      onSubmitted: onSearchSubmitted,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(
                        fontSize: 13,
                        color: MerchantProductColors.white,
                      ),
                      cursorColor: MerchantProductColors.white,
                      decoration: InputDecoration(
                        hintText: searchHint,
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: MerchantProductColors.placeholderSearch,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: MerchantProductColors.pinePrimary,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onLogoutTap,
              borderRadius: BorderRadius.circular(12),
              child: const SizedBox(
                width: 38,
                height: 36,
                child: Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: MerchantProductColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Top bar pada halaman form Add / Edit Product (`← Back` + brand SisaBijak).
class MerchantFormTopBar extends StatelessWidget {
  final VoidCallback? onBackPressed;
  final String backLabel;

  const MerchantFormTopBar({
    super.key,
    this.onBackPressed,
    this.backLabel = '← Back',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 58,
      color: MerchantProductColors.mintTopBarTranslucent,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: onBackPressed ?? () => Navigator.maybePop(context),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Text(
                backLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
            ),
          ),
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SisaBijakBrandMark(size: 28, borderRadius: 6),
              SizedBox(width: 8),
              Text(
                'SisaBijak',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MerchantProductColors.forestBrand,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MerchantPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color backgroundColor;
  final Color textColor;
  final double height;

  const MerchantPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor = MerchantProductColors.pinePrimary,
    this.textColor = MerchantProductColors.lightButtonText,
    this.height = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          disabledBackgroundColor: backgroundColor.withValues(alpha: 0.6),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: textColor,
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
      ),
    );
  }
}

class MerchantSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double height;

  const MerchantSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: MerchantProductColors.white,
          foregroundColor: MerchantProductColors.inkDark,
          side: const BorderSide(
            color: MerchantProductColors.inkDark,
            width: 1,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: MerchantProductColors.inkDark,
          ),
        ),
      ),
    );
  }
}

/// Bottom navigation bar 4-tab untuk role Merchant sesuai Figma
/// (`Home`, `Products`, `Orders`, `Profile`).
class MerchantFigmaBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const MerchantFigmaBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
      (
        icon: Icons.inventory_2_outlined,
        activeIcon: Icons.inventory_2,
        label: 'Products',
      ),
      (icon: Icons.inbox_outlined, activeIcon: Icons.inbox, label: 'Orders'),
      (
        icon: Icons.person_outline,
        activeIcon: Icons.person,
        label: 'Profile',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: MerchantProductColors.white,
        border: Border(
          top: BorderSide(
            color: MerchantProductColors.bottomNavDivider,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? MerchantProductColors.bottomNavActivePill
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 22,
                            color: isSelected
                                ? MerchantProductColors.pinePrimary
                                : MerchantProductColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 14 / 11,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? MerchantProductColors.pinePrimary
                                : MerchantProductColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
