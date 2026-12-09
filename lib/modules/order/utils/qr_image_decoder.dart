import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'picked_file_bytes_stub.dart'
    if (dart.library.io) 'picked_file_bytes_io.dart';

/// Allowed image extensions for QR uploads using [FileType.custom] so Android
/// opens the System File Manager (Downloads / Files / Drive / Photos) instead
/// of the Gallery Photo Picker, and preserves PNG metadata without JPG
/// re-compression.
const List<String> qrUploadExtensions = ['png', 'jpg', 'jpeg', 'webp'];

/// Safely reads bytes from a [PlatformFile], falling back to reading [file.path]
/// on native platforms when Android's document picker omits inline bytes.
Future<Uint8List?> readPickedFileBytes(PlatformFile file) async {
  if (file.bytes != null && file.bytes!.isNotEmpty) {
    return file.bytes;
  }
  if (!kIsWeb) {
    return readFileBytesFromPath(file.path);
  }
  return null;
}

/// Decodes a QR code directly from an image file on Android/iOS using
/// `mobile_scanner` (ML Kit / Vision). Works even for screenshots or JPGs from
/// Gallery whose PNG metadata chunk was stripped.
Future<String?> decodeQrFromImagePath(String? path) async {
  if (kIsWeb || path == null || path.trim().isEmpty) return null;
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.macOS) {
    return null;
  }

  MobileScannerController? controller;
  try {
    controller = MobileScannerController(autoStart: false);
    final capture = await controller.analyzeImage(
      path,
      formats: const [BarcodeFormat.qrCode],
    );
    if (capture == null) return null;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        return value;
      }
    }
  } catch (_) {
    // Gracefully fall back to PNG metadata / server-side decoding.
  } finally {
    try {
      await controller?.dispose();
    } catch (_) {}
  }
  return null;
}
