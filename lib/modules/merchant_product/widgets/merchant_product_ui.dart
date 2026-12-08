import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../catalog/screens/catalog_page.dart';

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
  final endTime = '${_twoDigits(endLocal.hour)}.${_twoDigits(endLocal.minute)}';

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

  const SisaBijakBrandMark({super.key, this.size = 28, this.borderRadius = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.figmaWhite,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/tinysisabijaklogo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.eco,
          size: size * 0.72,
          color: AppColors.figmaForestBrand,
        ),
      ),
    );
  }
}

/// Top navbar barebone yang fleksibel (logo, search bar, tombol aksi kanan).
class MerchantSearchTopBar extends StatelessWidget {
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onLogoTap;
  final VoidCallback? onLogoutTap;
  final VoidCallback? onActionTap;
  final IconData actionIcon;
  final String? actionTooltip;
  final String searchHint;

  const MerchantSearchTopBar({
    super.key,
    this.searchController,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.onLogoTap,
    this.onLogoutTap,
    this.onActionTap,
    this.actionIcon = Icons.logout_rounded,
    this.actionTooltip,
    this.searchHint = 'Search here',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.figmaMintTopBar,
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
                color: AppColors.figmaPinePrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    size: 16,
                    color: AppColors.figmaPlaceholderSearch,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      onSubmitted:
                          onSearchSubmitted ??
                          (onSearchChanged == null
                              ? (query) {
                                  final trimmed = query.trim();
                                  if (trimmed.isEmpty) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CatalogPage(initialQuery: trimmed),
                                    ),
                                  );
                                }
                              : null),
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.figmaWhite,
                      ),
                      cursorColor: AppColors.figmaWhite,
                      decoration: InputDecoration(
                        hintText: searchHint,
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.figmaPlaceholderSearch,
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
          Tooltip(
            message: actionTooltip ?? 'Logout',
            child: Material(
              color: AppColors.figmaPinePrimary,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onActionTap ?? onLogoutTap,
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 38,
                  height: 36,
                  child: Icon(
                    actionIcon,
                    size: 18,
                    color: AppColors.figmaWhite,
                  ),
                ),
              ),
            ),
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
    this.backgroundColor = AppColors.figmaPinePrimary,
    this.textColor = AppColors.figmaLightButtonText,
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
          backgroundColor: AppColors.figmaWhite,
          foregroundColor: AppColors.figmaInkDark,
          side: const BorderSide(color: AppColors.figmaInkDark, width: 1),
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
            color: AppColors.figmaInkDark,
          ),
        ),
      ),
    );
  }
}
