import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Cek apakah perangkat keras mendukung biometrik
  static Future<bool> isHardwareSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException catch (e) {
      debugPrint('BiometricService.isHardwareSupported error: $e');
      return false;
    }
  }

  /// Cek apakah ada biometrik yang sudah didaftarkan (wajah / sidik jari)
  static Future<bool> canCheckBiometrics() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck || isSupported;
    } on PlatformException catch (e) {
      debugPrint('BiometricService.canCheckBiometrics error: $e');
      return false;
    }
  }

  /// Dapatkan daftar jenis biometrik yang tersedia di perangkat
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      debugPrint('BiometricService.getAvailableBiometrics error: $e');
      return [];
    }
  }

  /// Cek apakah perangkat mendukung dan memiliki sensor wajah (Face ID / Face Unlock)
  static Future<bool> hasFaceBiometrics() async {
    try {
      final available = await getAvailableBiometrics();
      return available.contains(BiometricType.face);
    } catch (_) {
      return false;
    }
  }

  /// Dapatkan nama label biometrik yang ramah pengguna
  static Future<String> getBiometricLabel() async {
    try {
      final available = await getAvailableBiometrics();
      if (available.contains(BiometricType.face)) {
        return 'Face ID';
      } else if (available.contains(BiometricType.fingerprint) ||
          available.contains(BiometricType.strong)) {
        return 'Sidik Jari (Biometrik)';
      }
    } catch (_) {}
    return 'Biometrik / Face ID';
  }

  /// Lakukan autentikasi biometrik bawaan OS
  static Future<bool> authenticate({
    String reason = 'Pindai wajah atau sidik jari Anda untuk masuk',
  }) async {
    try {
      final canAuth = await canCheckBiometrics();
      if (!canAuth) return false;

      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('BiometricService.authenticate PlatformException: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('BiometricService.authenticate error: $e');
      return false;
    }
  }

  /// Batalkan proses autentikasi biometrik yang sedang aktif
  static Future<void> cancelAuthentication() async {
    try {
      await _auth.stopAuthentication();
    } catch (_) {}
  }
}

