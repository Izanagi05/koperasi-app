import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String _keyToken = 'auth_token';
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserData = 'auth_user_data';
  static const String _keyHasSeenSplash = 'has_seen_splash';
  static const String _keyHasSeenOnboarding = 'has_seen_onboarding';

  /// Menyimpan sesi login ke penyimpanan lokal perangkat (persistent)
  static Future<void> saveSession({
    required String token,
    Map<String, dynamic>? userData,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyToken, token);
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setBool(_keyHasSeenSplash, true);
      await prefs.setBool(_keyHasSeenOnboarding, true);
      if (userData != null) {
        await prefs.setString(_keyUserData, jsonEncode(userData));
      }
    } catch (e) {
      debugPrint('SessionService.saveSession error: $e');
    }
  }

  /// Membaca sesi login yang tersimpan di perangkat saat aplikasi dibuka
  static Future<Map<String, dynamic>?> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      final token = prefs.getString(_keyToken);

      if (isLoggedIn && token != null && token.isNotEmpty) {
        Map<String, dynamic>? userData;
        final rawUser = prefs.getString(_keyUserData);
        if (rawUser != null && rawUser.isNotEmpty) {
          try {
            userData = jsonDecode(rawUser) as Map<String, dynamic>?;
          } catch (_) {}
        }
        return {
          'token': token,
          'user': userData,
          'hasSeenSplash': prefs.getBool(_keyHasSeenSplash) ?? true,
          'hasSeenOnboarding': prefs.getBool(_keyHasSeenOnboarding) ?? true,
        };
      }
    } catch (e) {
      debugPrint('SessionService.loadSession error: $e');
    }
    return null;
  }

  /// Menghapus sesi login saat pengguna menekan tombol Keluar (Logout)
  static Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyToken);
      await prefs.setBool(_keyIsLoggedIn, false);
      await prefs.remove(_keyUserData);
    } catch (e) {
      debugPrint('SessionService.clearSession error: $e');
    }
  }

  /// Menyimpan flag apakah splash/onboarding sudah pernah dilihat
  static Future<void> setHasSeenSplash(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHasSeenSplash, value);
    } catch (_) {}
  }

  static Future<void> setHasSeenOnboarding(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHasSeenOnboarding, value);
    } catch (_) {}
  }

  static Future<bool> hasSeenOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyHasSeenOnboarding) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Menyimpan & membaca preferensi pengaturan aplikasi (Notifikasi, Privasi, AI)
  static Future<void> saveAppPreferences(Map<String, dynamic> settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_user_preferences', jsonEncode(settings));
    } catch (e) {
      debugPrint('SessionService.saveAppPreferences error: $e');
    }
  }

  static Future<Map<String, dynamic>> loadAppPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('app_user_preferences');
      if (raw != null && raw.isNotEmpty) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('SessionService.loadAppPreferences error: $e');
    }
    return {};
  }

  /// Menyimpan & membaca PIN Keamanan 6-Digit
  static Future<void> saveSecurityPin({
    required String pinCode,
    required bool isEnabled,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('security_pin_code', pinCode);
      await prefs.setBool('security_pin_enabled', isEnabled);
    } catch (e) {
      debugPrint('SessionService.saveSecurityPin error: $e');
    }
  }

  static Future<void> setPinEnabled(bool isEnabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('security_pin_enabled', isEnabled);
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> loadSecurityPin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pin = prefs.getString('security_pin_code');
      final enabled = prefs.getBool('security_pin_enabled') ?? false;
      return {
        'pinCode': pin,
        'isEnabled': enabled && pin != null && pin.length == 6,
      };
    } catch (e) {
      return {'pinCode': null, 'isEnabled': false};
    }
  }
}

