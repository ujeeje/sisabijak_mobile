import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../common/constants/colors.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';

class QrScannerPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool uppercase;
  final MobileScannerController? controller;

  const QrScannerPage({
    super.key,
    this.title = 'Scan QR Claim',
    this.subtitle = "Point the camera at the customer's QR code.",
    this.uppercase = true,
    this.controller,
  });

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  late final bool _ownsController;
  bool _handled = false;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.hasCameraPermission || _handled) {
      return;
    }

    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_controller.start());
      case AppLifecycleState.inactive:
        unawaited(_controller.stop());
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      unawaited(_controller.dispose());
    }
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final trimmed = barcode.rawValue?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        _handled = true;
        unawaited(_controller.stop());
        Navigator.pop(
          context,
          widget.uppercase ? trimmed.toUpperCase() : trimmed,
        );
        return;
      }
    }
  }

  Future<void> _retryCamera() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await _controller.stop();
      await _controller.start();
    } catch (_) {
      // MobileScannerState will surface any failure via errorBuilder.
    } finally {
      if (mounted) {
        setState(() => _retrying = false);
      }
    }
  }

  Future<void> _toggleTorch() async {
    final state = _controller.value;
    if (!state.isInitialized ||
        !state.isRunning ||
        state.error != null ||
        state.torchState == TorchState.unavailable) {
      return;
    }

    try {
      await _controller.toggleTorch();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not toggle flashlight: $e'),
          backgroundColor: AppColors.figmaDangerRed,
        ),
      );
    }
  }

  String _friendlyErrorMessage(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Camera permission was denied. Please enable Camera access for SisaBijak in your phone settings, then tap Try again.';
      case MobileScannerErrorCode.unsupported:
        return 'Camera QR scanning is not supported on this device. Please use Upload QR instead.';
      case MobileScannerErrorCode.controllerInitializing:
        return 'Camera is still initializing. Please wait a moment and tap Try again.';
      case MobileScannerErrorCode.controllerNotAttached:
      case MobileScannerErrorCode.controllerAlreadyInitialized:
      case MobileScannerErrorCode.controllerUninitialized:
      case MobileScannerErrorCode.controllerDisposed:
      case MobileScannerErrorCode.genericError:
        final details = error.errorDetails?.message?.trim();
        if (details != null && details.isNotEmpty) {
          return details;
        }
        return error.errorCode.message;
    }
  }

  Widget _buildErrorView(BuildContext context, MobileScannerException error) {
    final message = _friendlyErrorMessage(error);
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_rounded,
                color: Colors.white,
                size: 40,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to start camera',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD6DCD7),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _retrying ? null : _retryCamera,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.figmaPinePrimary,
                  foregroundColor: Colors.white,
                ),
                icon: _retrying
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: Text(_retrying ? 'Retrying...' : 'Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTorchControls() {
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: _controller,
      builder: (context, state, _) {
        final isCameraReady =
            state.isInitialized && state.isRunning && state.error == null;
        final torchState = state.torchState;
        final isTorchAvailable =
            isCameraReady && torchState != TorchState.unavailable;
        final isTorchOn = torchState == TorchState.on;

        final String statusLabel;
        if (state.error != null) {
          statusLabel = 'Camera unavailable';
        } else if (!isCameraReady) {
          statusLabel = 'Starting camera...';
        } else if (torchState == TorchState.unavailable) {
          statusLabel = 'Flash unavailable';
        } else if (isTorchOn) {
          statusLabel = 'Flash On';
        } else if (torchState == TorchState.auto) {
          statusLabel = 'Flash Auto';
        } else {
          statusLabel = 'Flash Off';
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filled(
              onPressed: isTorchAvailable ? _toggleTorch : null,
              style: IconButton.styleFrom(
                backgroundColor: isTorchOn
                    ? const Color(0xFFF59E0B)
                    : AppColors.figmaPinePrimary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFD0D7D1),
                disabledForegroundColor: const Color(0xFF6B776D),
                fixedSize: const Size(56, 56),
              ),
              icon: Icon(
                isTorchOn
                    ? Icons.flash_on_rounded
                    : torchState == TorchState.auto
                    ? Icons.flash_auto_rounded
                    : Icons.flash_off_rounded,
              ),
              tooltip: isTorchOn ? 'Turn flash off' : 'Turn flash on',
            ),
            const SizedBox(height: 6),
            Text(
              statusLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isTorchOn
                    ? const Color(0xFFB45309)
                    : AppColors.figmaTextMuted,
              ),
            ),
          ],
        );
      },
    );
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
                      tapToFocus: true,
                      placeholderBuilder: (_) => const ColoredBox(
                        color: Colors.black,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: Colors.white),
                              SizedBox(height: 12),
                              Text(
                                'Starting camera...',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      errorBuilder: _buildErrorView,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(child: _buildTorchControls()),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}
