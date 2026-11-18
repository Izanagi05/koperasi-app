import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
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

/// Helper universal untuk memilih foto dari Kamera atau Galeri
/// Mendukung Flutter Web (Desktop & Mobile Browser) dan Flutter Native (Android/iOS)
class ImagePickerHelper {
  static final ImagePicker _imagePicker = ImagePicker();

  /// Memilih foto dari Galeri atau Kamera dengan fallback otomatis
  static Future<PickedImageResult?> pickImage({
    required bool fromCamera,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    // 1. JIKA DARI KAMERA
    if (fromCamera) {
      try {
        final XFile? file = await _imagePicker.pickImage(
          source: ImageSource.camera,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
          imageQuality: imageQuality ?? 85,
        );

        if (file != null) {
          final bytes = await file.readAsBytes();
          final ext = _extractExtension(file.name);
          final mime = _mimeFromExt(ext);
          final name = file.name.isNotEmpty ? file.name : 'kamera_${DateTime.now().millisecondsSinceEpoch}.jpg';
          return PickedImageResult(
            bytes: bytes,
            fileName: name,
            mimeType: mime,
            dataUri: 'data:$mime;base64,${base64Encode(bytes)}',
          );
        }
      } catch (e) {
        debugPrint('ImagePickerHelper: Kamera image_picker error/dibatalkan: $e. Mencoba fallback ke file_picker...');
      }

      // Fallback untuk Web jika browser membatasi direct capture kamera (misal HTTP biasa)
      try {
        final result = await FilePicker.pickFiles(
          type: FileType.image,
          allowMultiple: false,
          withData: true,
        );

        if (result != null && result.files.isNotEmpty) {
          final file = result.files.first;
          final bytes = file.bytes;
          if (bytes != null && bytes.isNotEmpty) {
            final ext = (file.extension ?? 'jpg').toLowerCase();
            final mime = _mimeFromExt(ext);
            return PickedImageResult(
              bytes: bytes,
              fileName: file.name,
              mimeType: mime,
              dataUri: 'data:$mime;base64,${base64Encode(bytes)}',
            );
          }
        }
      } catch (e) {
        debugPrint('ImagePickerHelper: Fallback FilePicker juga gagal: $e');
      }
      return null;
    }

    // 2. JIKA DARI GALERI / FILE STORAGE
    // Di Web mobile (Chrome/Safari), FilePicker terbukti paling handal membuka dialog native OS.
    if (kIsWeb) {
      try {
        final result = await FilePicker.pickFiles(
          type: FileType.image,
          allowMultiple: false,
          withData: true,
        );

        if (result != null && result.files.isNotEmpty) {
          final file = result.files.first;
          final bytes = file.bytes;
          if (bytes != null && bytes.isNotEmpty) {
            final ext = (file.extension ?? 'jpg').toLowerCase();
            final mime = _mimeFromExt(ext);
            return PickedImageResult(
              bytes: bytes,
              fileName: file.name,
              mimeType: mime,
              dataUri: 'data:$mime;base64,${base64Encode(bytes)}',
            );
          }
        }
      } catch (e) {
        debugPrint('ImagePickerHelper: Web FilePicker error: $e, mencoba fallback ImagePicker...');
      }
    }

    // Fallback ImagePicker untuk Galeri
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality ?? 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        final ext = _extractExtension(file.name);
        final mime = _mimeFromExt(ext);
        final name = file.name.isNotEmpty ? file.name : 'galeri_${DateTime.now().millisecondsSinceEpoch}.jpg';
        return PickedImageResult(
          bytes: bytes,
          fileName: name,
          mimeType: mime,
          dataUri: 'data:$mime;base64,${base64Encode(bytes)}',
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
      case 'jpeg':
      case 'jpg':
      default:
        return 'image/jpeg';
    }
  }
}
