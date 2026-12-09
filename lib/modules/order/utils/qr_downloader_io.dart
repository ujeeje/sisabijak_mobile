import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'qr_downloader_result.dart';

String _sanitizeFilename(String filename) {
  final cleaned = filename.trim().replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
  if (cleaned.isEmpty) return 'sisabijak_qr.png';
  return cleaned.toLowerCase().endsWith('.png') ? cleaned : '$cleaned.png';
}

Future<QrDownloadStatus> downloadQrBytes(
  Uint8List bytes,
  String filename,
) async {
  if (bytes.isEmpty) return QrDownloadStatus.failed;
  final safeName = _sanitizeFilename(filename);

  try {
    if (Platform.isAndroid || Platform.isIOS) {
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save QR Code',
        fileName: safeName,
        type: FileType.image,
        bytes: bytes,
      );
      if (savedPath == null || savedPath.trim().isEmpty) {
        return QrDownloadStatus.cancelled;
      }
      return QrDownloadStatus.saved;
    }

    final outputPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save QR Code',
      fileName: safeName,
      type: FileType.custom,
      allowedExtensions: const ['png'],
    );
    if (outputPath == null || outputPath.trim().isEmpty) {
      return QrDownloadStatus.cancelled;
    }
    await File(outputPath).writeAsBytes(bytes, flush: true);
    return QrDownloadStatus.saved;
  } catch (_) {
    return QrDownloadStatus.failed;
  }
}
