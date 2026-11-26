import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Model hasil pemindaian/pemilihan foto
class PickedImageResult {
  final Uint8List bytes;
  final String fileName;
  final String mimeType;
  final String dataUri;

  const PickedImageResult({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
    required this.dataUri,
  });
}

Map<String, dynamic> _compressImageTask(Map<String, dynamic> args) {
  final Uint8List inputBytes = args['bytes'] as Uint8List;
  final int maxWidth = args['maxWidth'] as int;
  final int maxHeight = args['maxHeight'] as int;
  final int initialQuality = args['initialQuality'] as int;
  final int maxBytes = args['maxBytes'] as int;
  final String origExt = args['origExt'] as String;

  if (origExt == 'svg') {
    return {'bytes': inputBytes, 'ext': origExt};
  }

  // Gambar yang sudah ringkas (<= 1.2 MB) tetap aman dipakai bila sudah JPEG/WebP/PNG wajar
  if (inputBytes.length <= 1200 * 1024) {
    return {'bytes': inputBytes, 'ext': origExt};
  }

  final img.Image? decodedRaw = img.decodeImage(inputBytes);
  if (decodedRaw == null) {
    return {'bytes': inputBytes, 'ext': origExt};
  }

  final img.Image oriented = img.bakeOrientation(decodedRaw);
  int currMaxW = math.max(320, maxWidth);
  int currMaxH = math.max(320, maxHeight);
  Uint8List? bestBytes;

  for (int dimStep = 0; dimStep < 5; dimStep++) {
    img.Image resized = oriented;
    if (oriented.width > currMaxW || oriented.height > currMaxH) {
      final double scale = math.min(
        currMaxW / math.max(1, oriented.width),
        currMaxH / math.max(1, oriented.height),
      );
      final int targetW = math.max(1, (oriented.width * scale).round());
      final int targetH = math.max(1, (oriented.height * scale).round());
      resized = img.copyResize(
        oriented,
        width: targetW,
        height: targetH,
        interpolation: img.Interpolation.linear,
      );
    }

    final List<int> qualities =
        dimStep == 0
            ? [initialQuality.clamp(40, 92), 72, 58, 44]
            : [68, 52, 38];

    for (final q in qualities) {
      final Uint8List encoded = Uint8List.fromList(
        img.encodeJpg(resized, quality: q),
      );
      if (bestBytes == null || encoded.length < bestBytes.length) {
        bestBytes = encoded;
      }
      if (encoded.length <= maxBytes) {
        return {'bytes': encoded, 'ext': 'jpg'};
      }
    }

    currMaxW = math.max(240, (currMaxW * 0.72).round());
    currMaxH = math.max(240, (currMaxH * 0.72).round());
  }

  if (bestBytes != null &&
      (bestBytes.length < inputBytes.length || bestBytes.length <= maxBytes)) {
    return {'bytes': bestBytes, 'ext': 'jpg'};
  }

  return {'bytes': inputBytes, 'ext': origExt};
}

/// Helper universal untuk memilih foto dari Kamera atau Galeri dengan auto-kompresi <= 5 MB.
/// Mendukung Flutter Web (Desktop & Mobile Browser) dan Flutter Native (Android/iOS).
class ImagePickerHelper {
  static const int defaultMaxBytes = 5 * 1024 * 1024; // 5 MB
  static final ImagePicker _imagePicker = ImagePicker();

  static Future<PickedImageResult> _finalizeResult({
    required Uint8List bytes,
    required String fileName,
    required double maxWidth,
    required double maxHeight,
    required int imageQuality,
    required int maxBytes,
  }) async {
    final ext = _extractExtension(fileName);
    final result = await compute<Map<String, dynamic>, Map<String, dynamic>>(
      _compressImageTask,
      {
        'bytes': bytes,
        'maxWidth': maxWidth.round(),
        'maxHeight': maxHeight.round(),
        'initialQuality': imageQuality,
        'maxBytes': maxBytes,
        'origExt': ext,
      },
    );

    final finalBytes = result['bytes'] as Uint8List;
    final finalExt = result['ext'] as String;
    final mime = _mimeFromExt(finalExt);
    final baseName =
        fileName.contains('.')
            ? fileName.substring(0, fileName.lastIndexOf('.'))
            : fileName;
    final finalName = '$baseName.$finalExt';

    return PickedImageResult(
      bytes: finalBytes,
      fileName: finalName,
      mimeType: mime,
      dataUri: 'data:$mime;base64,${base64Encode(finalBytes)}',
    );
  }

  static Future<PickedImageResult?> _pickWithFilePicker({
    required double maxWidth,
    required double maxHeight,
    required int imageQuality,
    required int maxBytes,
  }) async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return null;

    final file = files.first;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;

    return _finalizeResult(
      bytes: bytes,
      fileName: file.name,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
      maxBytes: maxBytes,
    );
  }

  /// Memilih foto dari Galeri atau Kamera dengan fallback & auto-kompresi maks 5 MB.
  static Future<PickedImageResult?> pickImage({
    required bool fromCamera,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int maxBytes = defaultMaxBytes,
  }) async {
    final double effectiveMaxW = maxWidth ?? 1600;
    final double effectiveMaxH = maxHeight ?? 1600;
    final int effectiveQ = imageQuality ?? 82;

    // 1. JIKA DARI KAMERA
    if (fromCamera) {
      try {
        final XFile? file = await _imagePicker.pickImage(
          source: ImageSource.camera,
          maxWidth: effectiveMaxW,
          maxHeight: effectiveMaxH,
          imageQuality: effectiveQ,
        );

        if (file != null) {
          final bytes = await file.readAsBytes();
          final name =
              file.name.isNotEmpty
                  ? file.name
                  : 'kamera_${DateTime.now().millisecondsSinceEpoch}.jpg';
          return await _finalizeResult(
            bytes: bytes,
            fileName: name,
            maxWidth: effectiveMaxW,
            maxHeight: effectiveMaxH,
            imageQuality: effectiveQ,
            maxBytes: maxBytes,
          );
        }
      } catch (e) {
        debugPrint(
          'ImagePickerHelper: Kamera image_picker error/dibatalkan: $e. Mencoba fallback ke file_picker...',
        );
      }

      // Fallback untuk Web jika browser membatasi direct capture kamera (misal HTTP biasa)
      try {
        final picked = await _pickWithFilePicker(
          maxWidth: effectiveMaxW,
          maxHeight: effectiveMaxH,
          imageQuality: effectiveQ,
          maxBytes: maxBytes,
        );
        if (picked != null) return picked;
      } catch (e) {
        debugPrint('ImagePickerHelper: Fallback FilePicker juga gagal: $e');
      }
      return null;
    }

    // 2. JIKA DARI GALERI / FILE STORAGE
    // Di Web mobile (Chrome/Safari), FilePicker terbukti paling handal membuka dialog native OS.
    if (kIsWeb) {
      try {
        final picked = await _pickWithFilePicker(
          maxWidth: effectiveMaxW,
          maxHeight: effectiveMaxH,
          imageQuality: effectiveQ,
          maxBytes: maxBytes,
        );
        if (picked != null) return picked;
      } catch (e) {
        debugPrint(
          'ImagePickerHelper: Web FilePicker error: $e, mencoba fallback ImagePicker...',
        );
      }
    }

    // Fallback ImagePicker untuk Galeri
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: effectiveMaxW,
        maxHeight: effectiveMaxH,
        imageQuality: effectiveQ,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        final name =
            file.name.isNotEmpty
                ? file.name
                : 'galeri_${DateTime.now().millisecondsSinceEpoch}.jpg';
        return await _finalizeResult(
          bytes: bytes,
          fileName: name,
          maxWidth: effectiveMaxW,
          maxHeight: effectiveMaxH,
          imageQuality: effectiveQ,
          maxBytes: maxBytes,
        );
      }
    } catch (e) {
      debugPrint('ImagePickerHelper: Galeri image_picker error: $e');
    }

    return null;
  }

  static String _extractExtension(String filename) {
    if (filename.contains('.')) {
      return filename.split('.').last.toLowerCase();
    }
    return 'jpg';
  }

  static String _mimeFromExt(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'svg':
        return 'image/svg+xml';
      case 'jpeg':
      case 'jpg':
      default:
        return 'image/jpeg';
    }
  }
}
