import 'dart:typed_data';
import 'file_downloader_stub.dart'
    if (dart.library.js_interop) 'file_downloader_web.dart';

class FileDownloader {
  static Future<bool> downloadBytes({
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/png',
  }) {
    return triggerBrowserDownloadBytes(bytes, fileName, mimeType);
  }

  static Future<bool> openUrl(String url) {
    return openExternalUrlLink(url);
  }
}

