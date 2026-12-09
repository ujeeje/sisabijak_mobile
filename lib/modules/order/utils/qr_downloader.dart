export 'qr_downloader_result.dart';
export 'qr_downloader_stub.dart'
    if (dart.library.html) 'qr_downloader_web.dart'
    if (dart.library.io) 'qr_downloader_io.dart';
