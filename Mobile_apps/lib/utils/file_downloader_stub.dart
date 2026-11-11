import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

const MethodChannel _deviceChannel = MethodChannel(
  'com.koperasi.indramayu/device_accounts',
);

Future<bool> triggerBrowserDownloadBytes(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  if (bytes.isEmpty) return false;

  final cleanFileName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  bool savedSuccessfully = false;

  // 1. Utamakan penyimpanan Native Android (MediaStore.Downloads & MediaStore.Images Galeri)
  if (!kIsWeb && Platform.isAndroid) {
    try {
      final savedPath = await _deviceChannel.invokeMethod<String>(
        'saveFileToDownloads',
        {
          'bytes': bytes,
          'fileName': cleanFileName,
          'mimeType': mimeType,
        },
      );
      if (savedPath != null && savedPath.isNotEmpty) {
        savedSuccessfully = true;
      }
    } on MissingPluginException {
      // Terjadi jika pengguna melakukan Hot-Reload tanpa rebuild MainActivity.kt;
      // Lanjut ke penyimpanan langsung dart:io & jembatan perangkat di bawah.
    } catch (e) {
      debugPrint('saveFileToDownloads MethodChannel error: $e');
    }

    // 2. Fallback langsung via dart:io ke folder publik /storage/emulated/0/Download
    if (!savedSuccessfully) {
      final candidateDirs = [
        '/storage/emulated/0/Download',
        '/sdcard/Download',
        '/storage/emulated/0/Pictures/MigrantCare',
        '/storage/emulated/0/Pictures',
      ];

      for (final dirPath in candidateDirs) {
        try {
          final dir = Directory(dirPath);
          if (!await dir.exists()) {
            await dir.create(recursive: true);
          }
          File targetFile = File('$dirPath/$cleanFileName');
          try {
            await targetFile.writeAsBytes(bytes, flush: true);
            savedSuccessfully = true;
          } catch (_) {
            // Pada Android 10+ Scoped Storage, menimpa file lama milik sesi sebelumnya
            // dapat ditolak; gunakan nama file unik dengan akhiran waktu.
            final dotIdx = cleanFileName.lastIndexOf('.');
            final base =
                dotIdx != -1 ? cleanFileName.substring(0, dotIdx) : cleanFileName;
            final ext = dotIdx != -1 ? cleanFileName.substring(dotIdx) : '.png';
            final stamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
            targetFile = File('$dirPath/${base}_$stamp$ext');
            await targetFile.writeAsBytes(bytes, flush: true);
            savedSuccessfully = true;
          }
        } catch (_) {
          // Lanjut coba direktori kandidat berikutnya
        }
      }
    }

    // 3. Sinkronisasi MediaScanner & Galeri via jembatan lokal (agar langsung muncul di Galeri saat Hot-Reload)
    try {
      final apiBase = ApiService().baseUrl;
      final res = await http
          .post(
            Uri.parse('$apiBase/auth/device-helper'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'action': 'save_file',
              'file_name': cleanFileName,
              'bytes_base64': base64Encode(bytes),
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        savedSuccessfully = true;
      }
    } catch (_) {
      // Abaikan jika tidak terhubung ke jembatan lokal
    }

    return savedSuccessfully;
  }

  // Fallback untuk Desktop (Windows / macOS / Linux) atau iOS
  try {
    final home =
        Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      final dlDir = Directory('$home${Platform.pathSeparator}Downloads');
      if (await dlDir.exists()) {
        final outFile = File(
          '${dlDir.path}${Platform.pathSeparator}$cleanFileName',
        );
        await outFile.writeAsBytes(bytes, flush: true);
        return true;
      }
    }
    final localFile = File(cleanFileName);
    await localFile.writeAsBytes(bytes, flush: true);
    return true;
  } catch (e) {
    debugPrint('Desktop file save error: $e');
    return false;
  }
}

Future<bool> openExternalUrlLink(String url) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;

  if (!kIsWeb && Platform.isAndroid) {
    // 1. Utamakan Intent Native Android (langsung membuka aplikasi WhatsApp / Browser)
    try {
      final opened = await _deviceChannel.invokeMethod<bool>(
        'openExternalUrl',
        {'url': trimmed},
      );
      if (opened == true) {
        return true;
      }
    } on MissingPluginException {
      // Terjadi saat Hot-Reload sebelum rebuild APK; lanjut gunakan jembatan di bawah
    } catch (e) {
      debugPrint('openExternalUrl MethodChannel error: $e');
    }

    // 2. Fallback instan untuk sesi Hot-Reload USB
    try {
      final apiBase = ApiService().baseUrl;
      final res = await http
          .post(
            Uri.parse('$apiBase/auth/device-helper'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'action': 'open_url',
              'url': trimmed,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final body = jsonDecode(res.body);
        if (body is Map && body['success'] == true) {
          return true;
        }
      }
    } catch (e) {
      debugPrint('openExternalUrl fallback error: $e');
    }
    return false;
  }

  // Fallback untuk Desktop (Windows / macOS / Linux)
  try {
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', trimmed]);
      return true;
    } else if (Platform.isMacOS) {
      await Process.run('open', [trimmed]);
      return true;
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [trimmed]);
      return true;
    }
  } catch (e) {
    debugPrint('Desktop openUrl error: $e');
  }
  return false;
}
