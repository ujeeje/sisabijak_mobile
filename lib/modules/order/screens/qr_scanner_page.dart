import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../common/constants/colors.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';

class QrScannerPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool uppercase;

  const QrScannerPage({
    super.key,
    this.title = 'Scan QR Claim',
    this.subtitle = "Point the camera at the customer's QR code.",
    this.uppercase = true,
  });

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final trimmed = barcode.rawValue?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        _handled = true;
        Navigator.pop(
          context,
          widget.uppercase ? trimmed.toUpperCase() : trimmed,
        );
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: double.infinity,
              color: AppColors.figmaMintTopBar,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                      child: Text(
                        '← Back',
                        style: TextStyle(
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
                      SisaBijakBrandMark(size: 30, borderRadius: 8),
                      SizedBox(width: 8),
                      Text(
                        'SisaBijak',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.figmaForestBrand,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.figmaForestBrand,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                widget.subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.figmaTextMuted,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.figmaPinePrimary,
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: MobileScanner(
                      controller: _controller,
                      onDetect: _onDetect,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: IconButton.filled(
                onPressed: _controller.toggleTorch,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.figmaPinePrimary,
                  foregroundColor: Colors.white,
                  fixedSize: const Size(56, 56),
                ),
                icon: const Icon(Icons.flash_on_rounded),
                tooltip: 'Toggle flash',
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
