import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import 'merchant_product_ui.dart';

/// Menampilkan dialog konfirmasi hapus produk sesuai desain Figma `Delete Products`.
/// Mengembalikan `true` jika user menekan `Delete product`, atau `false` jika batal.
Future<bool> showDeleteProductDialog(
  BuildContext context, {
  required String productName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    builder: (context) => DeleteProductDialog(productName: productName),
  );
  return result ?? false;
}

class DeleteProductDialog extends StatelessWidget {
  final String productName;

  const DeleteProductDialog({super.key, required this.productName});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.figmaWhite,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Delete product?',
              style: TextStyle(
                fontSize: 20,
                height: 24 / 20,
                fontWeight: FontWeight.w700,
                color: AppColors.figmaForestBrand,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Are you sure you want to delete\n“$productName”?\nThis action cannot be undone.',
              style: const TextStyle(
                fontSize: 14,
                height: 21 / 14,
                fontWeight: FontWeight.w400,
                color: AppColors.figmaDialogBodyText,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: MerchantSecondaryButton(
                    label: 'Cancel',
                    height: 44,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MerchantPrimaryButton(
                    label: 'Delete product',
                    height: 44,
                    backgroundColor: AppColors.figmaDangerDialogButton,
                    textColor: AppColors.figmaWhite,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
