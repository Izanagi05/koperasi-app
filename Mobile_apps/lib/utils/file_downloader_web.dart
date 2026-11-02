import 'dart:convert';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<bool> triggerBrowserDownloadBytes(Uint8List bytes, String fileName, String mimeType) async {
  try {
    final base64Data = base64Encode(bytes);
    final dataUrl = 'data:$mimeType;base64,$base64Data';
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
    anchor.href = dataUrl;
    anchor.download = fileName;
    anchor.style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    return true;
  } catch (e) {
    return false;
  }
}

Future<bool> openExternalUrlLink(String url) async {
  try {
    web.window.open(url, '_blank');
    return true;
  } catch (e) {
    return false;
  }
}

