import 'dart:typed_data';

import 'qr_downloader_result.dart';

Future<QrDownloadStatus> downloadQrBytes(
  Uint8List bytes,
  String filename,
) async {
  return QrDownloadStatus.failed;
}
