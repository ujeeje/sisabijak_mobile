import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> readFileBytesFromPath(String? path) async {
  if (path == null || path.trim().isEmpty) return null;
  try {
    final file = File(path);
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  } catch (_) {}
  return null;
}
