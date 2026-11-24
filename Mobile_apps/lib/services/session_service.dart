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

  static Future<bool> hasSeenSplash() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyHasSeenSplash) ?? false;
    } catch (_) {
      return false;
    }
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

  /// Menyimpan & membaca PIN Keamanan 6-Digit spesifik per akun user (userKey)
  static String _pinCodeKey(String userKey) =>
      'security_pin_code_${userKey.isEmpty ? "default" : userKey}';
  static String _pinEnabledKey(String userKey) =>
      'security_pin_enabled_${userKey.isEmpty ? "default" : userKey}';
  static String _bioEnabledKey(String userKey) =>
      'biometric_auth_enabled_${userKey.isEmpty ? "default" : userKey}';
  static String _bioPromptedKey(String userKey) =>
      'biometric_auth_prompted_${userKey.isEmpty ? "default" : userKey}';

  static Future<void> saveSecurityPin({
    required String pinCode,
    required bool isEnabled,
    String userKey = 'default',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pinCodeKey(userKey), pinCode);
      await prefs.setBool(_pinEnabledKey(userKey), isEnabled);
    } catch (e) {
      debugPrint('SessionService.saveSecurityPin error: $e');
    }
  }

  static Future<void> setPinEnabled(
    bool isEnabled, {
    String userKey = 'default',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_pinEnabledKey(userKey), isEnabled);
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> loadSecurityPin({
    String userKey = 'default',
  }) async {
    try {
      if (userKey.isEmpty || userKey == 'default') {
        return {'pinCode': null, 'isEnabled': false};
      }
      final prefs = await SharedPreferences.getInstance();
      final pin = prefs.getString(_pinCodeKey(userKey));
      final enabled = prefs.getBool(_pinEnabledKey(userKey)) ?? false;
      return {
        'pinCode': pin,
        'isEnabled': enabled && pin != null && pin.length == 6,
      };
    } catch (e) {
      return {'pinCode': null, 'isEnabled': false};
    }
  }

  /// Simpan status aktifasi Biometrik / Face ID per akun user
  static Future<void> setBiometricEnabled(
    bool isEnabled, {
    String userKey = 'default',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_bioEnabledKey(userKey), isEnabled);
    } catch (_) {}
  }

  /// Cek apakah Biometrik / Face ID diaktifkan oleh akun pengguna ini
  static Future<bool> isBiometricEnabled({
    String userKey = 'default',
  }) async {
    try {
      if (userKey.isEmpty || userKey == 'default') return false;
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_bioEnabledKey(userKey)) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Simpan apakah dialog penawaran Face ID sudah pernah ditampilkan untuk akun ini
  static Future<void> setBiometricPrompted(
    bool value, {
    String userKey = 'default',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_bioPromptedKey(userKey), value);
    } catch (_) {}
  }

  static Future<bool> hasBiometricPrompted({
    String userKey = 'default',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_bioPromptedKey(userKey)) ?? false;
    } catch (_) {
      return false;
    }
  }

  // =========================================================================
  // PENAUTAN AKUN SOSIAL (GOOGLE, APPLE ID, FACEBOOK) & REGISTRY LOGIN CEPAT
  // =========================================================================
  static const String _keySocialRegistry = 'koperasi_social_login_registry_v1';
  static String _socialUserLinksKey(String userKey) =>
      'koperasi_social_links_${userKey.isEmpty ? "default" : userKey}';
  static String _savedCredsKey(String userKey) =>
      'koperasi_saved_creds_${userKey.isEmpty ? "default" : userKey}';

  /// Menyimpan kredensial login terakhir per-userKey agar ketika akun sosial
  /// ditautkan, login sosial ke depannya dapat mengautentikasi ke server secara otomatis
  static Future<void> saveUserCredentials({
    required String userKey,
    required String identifier,
    required String password,
    String? token,
    Map<String, dynamic>? userData,
  }) async {
    try {
      if (userKey.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'identifier': identifier,
        'password': password,
        if (token != null) 'token': token,
        if (userData != null) 'userData': userData,
      };
      await prefs.setString(_savedCredsKey(userKey), jsonEncode(payload));
    } catch (e) {
      debugPrint('SessionService.saveUserCredentials error: $e');
    }
  }

  static Future<Map<String, dynamic>?> loadUserCredentials(String userKey) async {
    try {
      if (userKey.isEmpty) return null;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_savedCredsKey(userKey));
      if (raw != null && raw.isNotEmpty) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  /// Membaca daftar akun sosial yang tertaut pada akun koperasi tertentu (userKey)
  /// Mengembalikan Map: { 'google': { 'provider': 'google', 'email': '...', 'linkedAt': '...' }, ... }
  static Future<Map<String, Map<String, dynamic>>> loadLinkedSocialAccounts({
    required String userKey,
  }) async {
    try {
      if (userKey.isEmpty) return {};
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_socialUserLinksKey(userKey));
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final result = <String, Map<String, dynamic>>{};
        decoded.forEach((key, value) {
          if (value is Map) {
            result[key] = Map<String, dynamic>.from(value);
          }
        });
        return result;
      }
    } catch (e) {
      debugPrint('SessionService.loadLinkedSocialAccounts error: $e');
    }
    return {};
  }

  /// Menautkan akun sosial (Google / Apple / Facebook) ke akun koperasi yang sedang aktif
  static Future<void> linkSocialAccount({
    required String userKey,
    required String provider,
    required String socialEmail,
    required String socialDisplayName,
    required String memberFullName,
    required String userRole,
    required String loginIdentifier,
    String? loginPassword,
    String? currentToken,
    Map<String, dynamic>? currentUserData,
    String? avatarUrl,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cleanProvider = provider.trim().toLowerCase();
      final cleanEmail = socialEmail.trim().toLowerCase();
      final now = DateTime.now();
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
      ];
      final linkedAtStr =
          '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}, '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      // Ambil kredensial yang pernah disimpan untuk userKey ini jika loginPassword kosong
      final savedCreds = await loadUserCredentials(userKey);
      final effectiveIdentifier = loginIdentifier.isNotEmpty
          ? loginIdentifier
          : (savedCreds?['identifier']?.toString() ?? '');
      final effectivePassword = (loginPassword != null && loginPassword.isNotEmpty)
          ? loginPassword
          : (savedCreds?['password']?.toString() ?? 'password123');

      final entry = <String, dynamic>{
        'provider': cleanProvider,
        'email': cleanEmail,
        'displayName': socialDisplayName,
        'linkedAt': linkedAtStr,
        'userKey': userKey,
        'memberFullName': memberFullName,
        'role': userRole,
        'identifier': effectiveIdentifier,
        'password': effectivePassword,
        if (currentToken != null) 'token': currentToken,
        if (currentUserData != null) 'userData': currentUserData,
        if (avatarUrl != null) 'avatarUrl': avatarUrl,
      };

      // 1. Simpan ke daftar tautan milik userKey ini
      final currentLinks = await loadLinkedSocialAccounts(userKey: userKey);
      currentLinks[cleanProvider] = entry;
      await prefs.setString(
        _socialUserLinksKey(userKey),
        jsonEncode(currentLinks),
      );

      // 2. Simpan ke Global Social Login Registry agar bisa dipakai login dari LoginScreen
      final registry = await _loadGlobalSocialRegistry();
      // Hapus entri lama dengan provider + userKey yang sama atau provider + email yang sama
      registry.removeWhere((item) =>
          (item['provider'] == cleanProvider && item['userKey'] == userKey) ||
          (item['provider'] == cleanProvider &&
              item['email']?.toString().toLowerCase() == cleanEmail));
      registry.insert(0, entry);
      await prefs.setString(_keySocialRegistry, jsonEncode(registry));
    } catch (e) {
      debugPrint('SessionService.linkSocialAccount error: $e');
    }
  }

  /// Memutuskan tautan akun sosial dari akun koperasi (userKey)
  static Future<void> unlinkSocialAccount({
    required String userKey,
    required String provider,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cleanProvider = provider.trim().toLowerCase();

      // 1. Hapus dari daftar tautan milik userKey
      final currentLinks = await loadLinkedSocialAccounts(userKey: userKey);
      currentLinks.remove(cleanProvider);
      await prefs.setString(
        _socialUserLinksKey(userKey),
        jsonEncode(currentLinks),
      );

      // 2. Hapus dari Global Social Login Registry
      final registry = await _loadGlobalSocialRegistry();
      registry.removeWhere(
        (item) => item['provider'] == cleanProvider && item['userKey'] == userKey,
      );
      await prefs.setString(_keySocialRegistry, jsonEncode(registry));
    } catch (e) {
      debugPrint('SessionService.unlinkSocialAccount error: $e');
    }
  }

  /// Mengambil semua akun yang sudah pernah ditautkan untuk provider tertentu (misal 'google' atau 'apple')
  static Future<List<Map<String, dynamic>>> getRegisteredAccountsForProvider(
    String provider,
  ) async {
    final cleanProvider = provider.trim().toLowerCase();
    final registry = await _loadGlobalSocialRegistry();
    return registry
        .where((item) => item['provider'] == cleanProvider)
        .toList();
  }

  /// Mencari target akun koperasi berdasarkan provider & email sosial saat login di LoginScreen
  static Future<Map<String, dynamic>?> findSocialLoginAccount({
    required String provider,
    required String socialEmail,
  }) async {
    final cleanProvider = provider.trim().toLowerCase();
    final cleanEmail = socialEmail.trim().toLowerCase();
    final registry = await _loadGlobalSocialRegistry();
    for (final item in registry) {
      if (item['provider'] == cleanProvider &&
          item['email']?.toString().toLowerCase() == cleanEmail) {
        return item;
      }
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> _loadGlobalSocialRegistry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keySocialRegistry);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('SessionService._loadGlobalSocialRegistry error: $e');
    }
    return [];
  }
}
