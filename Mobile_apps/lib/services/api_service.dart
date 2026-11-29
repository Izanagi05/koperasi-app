import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/cms_model.dart';
import '../models/savings_model.dart';
import '../models/loan_model.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _token;
  String? _customBaseUrl;
  String? _resolvedBaseUrl;
  Future<String>? _resolvingBaseUrlFuture;
  bool isOfflineMode = false;
  bool _lastUnauthorized = false;
  bool get lastUnauthorized => _lastUnauthorized;

  static const List<String> _androidBaseUrlCandidates = [
    'http://127.0.0.1:8000/api', // Prioritas #1: Perangkat fisik via USB adb reverse tcp:8000
    'http://localhost:8000/api', // Prioritas #2: Alias localhost USB
    'http://192.168.1.103:8000/api', // IP Wi-Fi LAN aktif laptop saat ini
    'http://192.168.1.27:8000/api', // IP Wi-Fi LAN sebelumnya
    'http://10.0.2.2:8000/api', // Android Emulator
    'http://192.168.1.182:8000/api', // Fallback IP LAN lama
  ];

  static const List<String> _iosBaseUrlCandidates = [
    'http://127.0.0.1:8000/api', // iOS Simulator / USB
    'http://192.168.1.103:8000/api', // IP Wi-Fi LAN aktif laptop saat ini
    'http://192.168.1.27:8000/api',
    'http://192.168.1.182:8000/api',
  ];

  void setBaseUrl(String url) {
    _customBaseUrl = url;
    _resolvedBaseUrl = null;
  }

  List<String> _getMobileCandidates() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _androidBaseUrlCandidates;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosBaseUrlCandidates;
    }
    return const ['http://localhost:8000/api'];
  }

  String get baseUrl {
    if (_customBaseUrl != null && _customBaseUrl!.isNotEmpty) {
      return _customBaseUrl!;
    }
    const customUrl = String.fromEnvironment('API_URL');
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    if (kIsWeb) {
      if (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1') {
        return 'http://${Uri.base.host}:8000/api';
      }
      final origin = Uri.base.origin;
      if (origin.isNotEmpty && !origin.startsWith('null')) {
        return '$origin/api';
      }
    }
    if (_resolvedBaseUrl != null && _resolvedBaseUrl!.isNotEmpty) {
      return _resolvedBaseUrl!;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://127.0.0.1:8000/api';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://127.0.0.1:8000/api';
    }
    return 'http://localhost:8000/api';
  }

  /// Mendeteksi host API aktif secara otomatis (Emulator `10.0.2.2`, USB `127.0.0.1`, atau IP Wi-Fi LAN)
  /// agar perubahan IP DHCP tidak memicu TimeoutException.
  Future<String> resolveBaseUrl({bool forceRefresh = false}) async {
    if (_customBaseUrl != null && _customBaseUrl!.isNotEmpty) {
      return _customBaseUrl!;
    }
    const customUrl = String.fromEnvironment('API_URL');
    if (customUrl.isNotEmpty || kIsWeb) {
      return baseUrl;
    }
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return baseUrl;
    }
    if (!forceRefresh &&
        _resolvedBaseUrl != null &&
        _resolvedBaseUrl!.isNotEmpty) {
      return _resolvedBaseUrl!;
    }
    if (!forceRefresh && _resolvingBaseUrlFuture != null) {
      return _resolvingBaseUrlFuture!;
    }

    final future = _probeReachableBaseUrl();
    _resolvingBaseUrlFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_resolvingBaseUrlFuture, future)) {
        _resolvingBaseUrlFuture = null;
      }
    }
  }

  Future<String> _probeReachableBaseUrl() async {
    final candidates = _getMobileCandidates();
    final completer = Completer<String?>();
    var remaining = candidates.length;

    for (var i = 0; i < candidates.length; i++) {
      final candidate = candidates[i];
      // Probe semua kandidat sekaligus tanpa penundaan (delay) agar host USB/LAN yang cepat langsung menang
      Future<void>(() async {
        try {
          if (completer.isCompleted) return;
          final res = await http
              .get(
                Uri.parse('$candidate/pengaturan-pembayaran'),
                headers: const {'Accept': 'application/json'},
              )
              .timeout(const Duration(milliseconds: 1800));
          if (!completer.isCompleted && res.statusCode < 500) {
            completer.complete(candidate);
          }
        } catch (_) {
          // Abaikan kandidat yang tidak terjangkau
        } finally {
          remaining--;
          if (remaining == 0 && !completer.isCompleted) {
            completer.complete(null);
          }
        }
      });
    }

    final found = await completer.future;
    if (found != null && found.isNotEmpty) {
      _resolvedBaseUrl = found;
      debugPrint('ApiService: host aktif terdeteksi -> $found');
      return found;
    }
    return baseUrl;
  }

  bool _isConnectionFailure(Object error) {
    if (error is TimeoutException) return true;
    final msg = error.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('clientexception') ||
        msg.contains('connection refused') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('timed out');
  }

  Future<http.Response> _runWithAutoHost(
    Future<http.Response> Function(String activeBaseUrl) requestFn,
  ) async {
    final firstUrl = await resolveBaseUrl();
    try {
      return await requestFn(firstUrl);
    } catch (e) {
      if (!_isConnectionFailure(e)) rethrow;
      _resolvedBaseUrl = null;
      final refreshedUrl = await resolveBaseUrl(forceRefresh: true);
      if (refreshedUrl != firstUrl) {
        return await requestFn(refreshedUrl);
      }
      rethrow;
    }
  }

  String _formatConnectionError(Object e) {
    if (_isConnectionFailure(e)) {
      return 'Server API tidak dapat dijangkau ($baseUrl). Pastikan backend Laravel aktif (php artisan serve --host=0.0.0.0 --port=8000) dan koneksi Emulator / Wi-Fi tersambung.';
    }
    return 'Gagal menghubungi server API: $e';
  }

  void setToken(String token) {
    _token = token;
  }

  void clearToken() {
    _token = null;
  }

  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  Map<String, String> _buildHeaders({bool withAuth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
    if (withAuth && _token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Map<String, dynamic> _decodeJson(String raw) {
    if (raw.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return {'data': decoded};
    } catch (_) {
      return {};
    }
  }

  bool _isOk(http.Response response, Map<String, dynamic> body) {
    if (response.statusCode < 200 || response.statusCode >= 300) return false;
    if (body.containsKey('status') && body['status'] is bool) {
      return body['status'] == true;
    }
    if (body.containsKey('success') && body['success'] is bool) {
      return body['success'] == true;
    }
    return true;
  }

  dynamic _extractData(Map<String, dynamic> body) {
    return body['data'] ?? body;
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> body) {
    dynamic d = body['data'];
    if (d is Map && d['data'] is List) {
      d = d['data'];
    }
    if (d is List) {
      return d
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> _fetchAllPaginated({
    required String path,
    Map<String, String> query = const {},
    int perPage = 100,
    int maxPages = 20,
  }) async {
    final rows = <Map<String, dynamic>>[];
    int page = 1;
    int lastPage = 1;

    do {
      final qp = <String, String>{
        ...query,
        'per_page': perPage.toString(),
        'page': page.toString(),
      };
      final response = await _runWithAutoHost((activeUrl) {
        final uri = Uri.parse('$activeUrl$path').replace(queryParameters: qp);
        return http
            .get(uri, headers: _buildHeaders())
            .timeout(const Duration(seconds: 12));
      });
      final body = _decodeJson(response.body);
      if (!_isOk(response, body)) break;

      rows.addAll(_extractList(body));

      final dataObj = body['data'];
      if (dataObj is Map) {
        final lp = dataObj['last_page'];
        lastPage = lp is int ? lp : (int.tryParse(lp?.toString() ?? '') ?? 1);
      } else {
        lastPage = 1;
      }
      page++;
    } while (page <= lastPage && page <= maxPages);

    return rows;
  }

  String _extractErrorMessage(Map<String, dynamic> body, String fallback) {
    String msg = (body['message'] ?? fallback).toString();
    final errSource = body['errors'] ?? body['error'];
    if (errSource is Map) {
      final errLines = <String>[];
      errSource.forEach((_, v) {
        if (v is List) {
          errLines.add(v.map((e) => e.toString()).join(', '));
        } else if (v != null) {
          errLines.add(v.toString());
        }
      });
      if (errLines.isNotEmpty) {
        msg = '$msg\n• ${errLines.join('\n• ')}';
      }
    } else if (errSource is String &&
        errSource.isNotEmpty &&
        errSource != msg) {
      msg = '$msg ($errSource)';
    }
    return msg;
  }

  String _normalizePaymentMethod(String method) {
    final upper = method.toUpperCase();
    if (upper.contains('BRILINK')) return 'BRILINK';
    if (upper.contains('QRIS') || upper.contains('DOKU')) return 'QRIS';
    if (upper.contains('TUNAI') ||
        upper.contains('CASH') ||
        upper.contains('KAS') ||
        upper.contains('TEMPAT')) {
      return 'TUNAI';
    }
    return 'TRANSFER BANK';
  }

  // ==========================================
  // 1. CMS PUBLIC CONTENT
  // ==========================================
  Future<CmsPublicData?> getPublicCms() async {
    if (isOfflineMode) return null;
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/cms/content'),
              headers: _buildHeaders(withAuth: false),
            )
            .timeout(const Duration(seconds: 8)),
      );

      final body = _decodeJson(response.body);
      if (_isOk(response, body) && body['data'] is Map) {
        return CmsPublicData.fromJson(
          Map<String, dynamic>.from(body['data'] as Map),
        );
      }
    } catch (e) {
      debugPrint('ApiService.getPublicCms error: $e');
    }
    return null;
  }

  // ==========================================
  // 2. AUTHENTICATION & REGISTRATION
  // ==========================================
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String nik,
    String? email,
    required String phone,
    required String address,
    required String occupation,
    required String birthDate,
    required String birthPlace,
    required String gender,
    required String password,
    String? username,
    String? ktpImage,
  }) async {
    try {
      final bodyPayload = <String, dynamic>{
        'nama_lengkap': fullName,
        'nik': nik,
        'nomor_telepon': phone,
        'alamat': address,
        'password': password,
        'password_confirmation': password,
        'pekerjaan': occupation,
        'tanggal_lahir': birthDate,
        'tempat_lahir': birthPlace,
        'jenis_kelamin': gender,
      };
      if (email != null && email.trim().isNotEmpty) {
        bodyPayload['email'] = email.trim();
      }
      if (username != null && username.trim().isNotEmpty) {
        bodyPayload['username'] = username.trim();
      }
      if (ktpImage != null && ktpImage.trim().isNotEmpty) {
        bodyPayload['foto_ktp'] = ktpImage.trim();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/auth/register-anggota'),
              headers: _buildHeaders(withAuth: false),
              body: jsonEncode(bodyPayload),
            )
            .timeout(const Duration(seconds: 25)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'message': data['message'] ?? 'Pendaftaran berhasil dikirim.',
          'data': _extractData(data),
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(
          data,
          'Pendaftaran gagal. Periksa kembali kelengkapan data.',
        ),
        'errors': data['errors'] ?? data['error'],
      };
    } catch (e) {
      debugPrint('ApiService.register error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> login(String login, String password) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/auth/login'),
              headers: _buildHeaders(withAuth: false),
              body: jsonEncode({'login': login, 'password': password}),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        final payload = _extractData(data);
        final token =
            (payload is Map ? payload['token'] : null) ?? data['token'];
        final user = (payload is Map ? payload['user'] : null) ?? data['user'];

        if (token != null && token.toString().isNotEmpty) {
          setToken(token.toString());
        }
        return {
          'success': true,
          'token': token?.toString(),
          'user': user,
          'message': data['message'] ?? 'Login berhasil.',
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(
          data,
          'Gagal masuk akun. Periksa username/email/NIK dan password.',
        ),
      };
    } catch (e) {
      debugPrint('ApiService.login error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>?> getMe() async {
    _lastUnauthorized = false;
    if (isOfflineMode || !hasToken) return null;
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(Uri.parse('$activeUrl/auth/me'), headers: _buildHeaders())
            .timeout(const Duration(seconds: 8)),
      );

      if (response.statusCode == 401) {
        _lastUnauthorized = true;
        return null;
      }

      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final payload = _extractData(body);
        if (payload is Map && payload['user'] is Map) {
          return Map<String, dynamic>.from(payload['user'] as Map);
        }
        if (payload is Map && payload['id'] != null) {
          return Map<String, dynamic>.from(payload);
        }
      }
    } catch (e) {
      debugPrint('ApiService.getMe error: $e');
    }
    return null;
  }

  Future<void> logout() async {
    if (!hasToken) return;
    try {
      await _runWithAutoHost(
        (activeUrl) => http
            .post(Uri.parse('$activeUrl/auth/logout'), headers: _buildHeaders())
            .timeout(const Duration(seconds: 5)),
      );
    } catch (_) {}
    clearToken();
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
    String? email,
    String? address,
    String? avatarUrl,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final bodyPayload = <String, dynamic>{'name': name};
      if (phone != null) bodyPayload['phone'] = phone;
      if (email != null && email.trim().isNotEmpty)
        bodyPayload['email'] = email.trim();
      if (address != null) bodyPayload['address'] = address;
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        bodyPayload['avatar_url'] = avatarUrl;
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/auth/profile'),
              headers: _buildHeaders(),
              body: jsonEncode(bodyPayload),
            )
            .timeout(const Duration(seconds: 25)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      final payload = _extractData(data);
      final user = payload is Map ? (payload['user'] ?? payload) : data['user'];

      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Profil berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui profil.'),
        'user': user,
      };
    } catch (e) {
      debugPrint('ApiService.updateProfile error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/auth/change-password'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'current_password': currentPassword,
                'new_password': newPassword,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Kata sandi berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal mengubah kata sandi.'),
      };
    } catch (e) {
      debugPrint('ApiService.changePassword error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  // ==========================================
  // 2B. SSO & SOCIAL ACCOUNT LINKING
  // ==========================================
  Future<List<Map<String, dynamic>>> getSocialAccounts() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/auth/social-accounts'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 8)),
      );
      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return _extractList(data);
      }
    } catch (e) {
      debugPrint('ApiService.getSocialAccounts error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> linkSocialAccount({
    required String provider,
    required String providerEmail,
    String? providerName,
    String? providerId,
    String? avatarUrl,
    String? userId,
    String? userEmail,
    String? userRole,
  }) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/auth/social-accounts/link'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'provider': provider.trim().toLowerCase(),
                'provider_email': providerEmail.trim().toLowerCase(),
                if (providerName != null) 'provider_name': providerName,
                if (providerId != null) 'provider_id': providerId,
                if (avatarUrl != null) 'avatar_url': avatarUrl,
                if (userId != null && userId.isNotEmpty) 'user_id': userId,
                if (userEmail != null && userEmail.isNotEmpty)
                  'user_email': userEmail,
                if (userRole != null && userRole.isNotEmpty)
                  'user_role': userRole,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );

      final data = _decodeJson(response.body);
      final newToken = data['token']?.toString() ?? '';
      if (newToken.isNotEmpty) setToken(newToken);
      return {
        'success': _isOk(response, data),
        'message':
            data['message'] ??
            'Akun SSO belum tersedia di endpoint backend aktif.',
        'data': data['data'],
        'social_accounts': data['social_accounts'],
        if (newToken.isNotEmpty) 'token': newToken,
      };
    } catch (e) {
      debugPrint('ApiService.linkSocialAccount error: $e');
      return {
        'success': false,
        'message': _formatConnectionError(e),
      };
    }
  }

  Future<Map<String, dynamic>> unlinkSocialAccount(
    String provider, {
    String? userId,
    String? userEmail,
    String? userRole,
  }) async {
    try {
      final cleanProvider = provider.trim().toLowerCase();
      final queryParams = <String, String>{};
      if (userId != null && userId.isNotEmpty) queryParams['user_id'] = userId;
      if (userEmail != null && userEmail.isNotEmpty)
        queryParams['user_email'] = userEmail;
      if (userRole != null && userRole.isNotEmpty)
        queryParams['user_role'] = userRole;

      final response = await _runWithAutoHost((activeUrl) {
        final uri = Uri.parse(
          '$activeUrl/auth/social-accounts/$cleanProvider',
        ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
        return http
            .delete(uri, headers: _buildHeaders())
            .timeout(const Duration(seconds: 10));
      });
      final data = _decodeJson(response.body);
      return {
        'success': _isOk(response, data),
        'message': data['message'] ?? 'Tautan akun berhasil diputuskan.',
        'social_accounts': data['social_accounts'],
      };
    } catch (e) {
      debugPrint('ApiService.unlinkSocialAccount error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<List<Map<String, dynamic>>> getPublicLinkedSocialAccounts(
    String provider,
  ) async {
    try {
      final cleanProvider = provider.trim().toLowerCase();
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse(
                '$activeUrl/auth/social-accounts/public?provider=$cleanProvider',
              ),
              headers: _buildHeaders(withAuth: false),
            )
            .timeout(const Duration(seconds: 8)),
      );
      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return _extractList(data);
      }
    } catch (e) {
      debugPrint('ApiService.getPublicLinkedSocialAccounts error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> socialLogin({
    required String provider,
    required String providerEmail,
    String? providerId,
  }) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/auth/social-login'),
              headers: _buildHeaders(withAuth: false),
              body: jsonEncode({
                'provider': provider.trim().toLowerCase(),
                'provider_email': providerEmail.trim().toLowerCase(),
                if (providerId != null) 'provider_id': providerId,
              }),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        final payload = _extractData(data);
        final token =
            (payload is Map ? payload['token'] : data['token'])?.toString() ??
            '';
        final user =
            payload is Map ? (payload['user'] ?? data['user']) : data['user'];
        if (token.isNotEmpty) setToken(token);
        return {
          'success': true,
          'token': token,
          'user': user,
          'message': data['message'] ?? 'Login SSO berhasil.',
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(
          data,
          'Login SSO belum tersedia / akun belum ditautkan.',
        ),
      };
    } catch (e) {
      debugPrint('ApiService.socialLogin error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  // ==========================================
  // 3. SAVINGS (SIMPANAN)
  // ==========================================
  Future<List<Map<String, dynamic>>> getJenisSimpanan() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(Uri.parse('$activeUrl/jenis-simpanan'), headers: _buildHeaders())
            .timeout(const Duration(seconds: 8)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getJenisSimpanan error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>?> getSavingsSummary(String memberId) async {
    if (!hasToken) return null;
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/transaksi-simpanan/saya?per_page=200'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final rows = _extractList(body);
        int pokok = 0;
        int wajib = 0;
        int sukarela = 0;

        for (final row in rows) {
          final status = (row['status'] ?? '').toString().toLowerCase().trim();
          if (status != 'diterima' &&
              status != 'confirmed' &&
              status != 'terverifikasi') {
            continue;
          }
          final rawNominal = row['nominal'] ?? row['amount'] ?? 0;
          final nominal =
              rawNominal is int
                  ? rawNominal
                  : (double.tryParse(rawNominal.toString()) ?? 0).toInt();
          final jenisTx =
              (row['jenis_transaksi'] ?? 'setor')
                  .toString()
                  .toLowerCase()
                  .trim();
          final signed = jenisTx == 'tarik' ? -nominal : nominal;

          final simpanan =
              row['simpanan'] is Map ? row['simpanan'] as Map : null;
          final jenisSimp =
              (simpanan?['jenis_simpanan'] ??
                      simpanan?['jenisSimpanan'] ??
                      row['jenis_simpanan'] ??
                      row['jenisSimpanan'])
                  as Map?;
          final kode =
              (jenisSimp?['kode'] ?? jenisSimp?['nama'] ?? row['tipe'] ?? '')
                  .toString()
                  .toUpperCase();

          if (kode.contains('POKOK')) {
            pokok += signed;
          } else if (kode.contains('WAJIB')) {
            wajib += signed;
          } else {
            sukarela += signed;
          }
        }

        return {
          'pokok': pokok < 0 ? 0 : pokok,
          'wajib': wajib < 0 ? 0 : wajib,
          'sukarela': sukarela < 0 ? 0 : sukarela,
        };
      }
    } catch (e) {
      debugPrint('ApiService.getSavingsSummary error: $e');
    }
    return null;
  }

  Future<List<SavingsTransaction>> getSavings({String? memberId}) async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/transaksi-simpanan/saya?per_page=100'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final list = _extractList(body);
        return list.map((item) => SavingsTransaction.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('ApiService.getSavings error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> submitDeposit({
    required String type,
    required int amount,
    required String paymentMethod,
    String? proofImageUrl,
    String? notes,
    String? memberId,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final payload = <String, dynamic>{
        'tipe': type.toUpperCase(),
        'nominal': amount,
        'metode_pembayaran': _normalizePaymentMethod(paymentMethod),
        'jenis_transaksi': 'setor',
        'catatan':
            notes ?? 'Setoran simpanan melalui aplikasi mobile Migrant Care',
      };
      if (memberId != null && int.tryParse(memberId) != null) {
        payload['id_anggota'] = int.parse(memberId);
      }
      if (proofImageUrl != null && proofImageUrl.trim().isNotEmpty) {
        payload['bukti_pembayaran'] = proofImageUrl.trim();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/transaksi-simpanan'),
              headers: _buildHeaders(),
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 25)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Setoran berhasil dikirim ke pengurus.')
                : _extractErrorMessage(data, 'Setoran gagal dikirim.'),
        'data': _extractData(data),
      };
    } catch (e) {
      debugPrint('ApiService.submitDeposit error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  // ==========================================
  // 4. LOANS (PINJAMAN & ANGSURAN)
  // ==========================================
  Future<List<Map<String, dynamic>>> getLoanTypes() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/jenis-pinjaman?per_page=50'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 8)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getLoanTypes error: $e');
    }
    return [];
  }

  Future<List<LoanRecord>> getLoans({String? memberId}) async {
    if (!hasToken) return [];
    try {
      final queryParams = <String, String>{'per_page': '50'};
      if (memberId != null && memberId.isNotEmpty) {
        queryParams['id_anggota'] = memberId;
      }

      final response = await _runWithAutoHost((activeUrl) {
        final uri = Uri.parse(
          '$activeUrl/pinjaman',
        ).replace(queryParameters: queryParams);
        return http
            .get(uri, headers: _buildHeaders())
            .timeout(const Duration(seconds: 10));
      });

      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final rawList = _extractList(body);
        final detailedList = await Future.wait(
          rawList.map((raw) async {
            final loanId = raw['id_pinjaman']?.toString();
            final status = (raw['status'] ?? '').toString().toLowerCase();
            final hasNestedInstallments =
                raw['periode'] is List &&
                (raw['periode'] as List).any(
                  (p) =>
                      p is Map &&
                      p['angsuran'] is List &&
                      (p['angsuran'] as List).isNotEmpty,
                );
            if (!hasNestedInstallments &&
                loanId != null &&
                (status == 'aktif' || status == 'lunas' || status == 'macet')) {
              try {
                final detailRes = await _runWithAutoHost(
                  (activeUrl) => http
                      .get(
                        Uri.parse('$activeUrl/pinjaman/$loanId'),
                        headers: _buildHeaders(),
                      )
                      .timeout(const Duration(seconds: 8)),
                );
                final detailBody = _decodeJson(detailRes.body);
                if (_isOk(detailRes, detailBody) && detailBody['data'] is Map) {
                  return Map<String, dynamic>.from(detailBody['data'] as Map);
                }
              } catch (_) {}
            }
            return raw;
          }),
        );
        return detailedList.map((item) => LoanRecord.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('ApiService.getLoans error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> applyLoan({
    required String memberId,
    required int principalAmount,
    required int tenorMonths,
    required String purpose,
    String? fundSource,
    int? loanTypeId,
    String skemaPembayaran = 'tetap',
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      int resolvedTypeId = loanTypeId ?? 0;
      if (resolvedTypeId <= 0) {
        final types = await getLoanTypes();
        if (types.isNotEmpty) {
          final firstActive = types.firstWhere(
            (t) => t['aktif'] == true || t['aktif'] == 1,
            orElse: () => types.first,
          );
          resolvedTypeId =
              int.tryParse(
                (firstActive['id_jenis_pinjaman'] ?? firstActive['id'] ?? '1')
                    .toString(),
              ) ??
              1;
        } else {
          resolvedTypeId = 1;
        }
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/pinjaman/storeDariAnggota'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'id_jenis_pinjaman': resolvedTypeId,
                'skema_pembayaran': skemaPembayaran,
                'jumlah_pokok_pengajuan': principalAmount,
                'tenor_bulan_diajukan': tenorMonths,
                'tujuan': purpose,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Pengajuan pinjaman berhasil dikirim.')
                : _extractErrorMessage(data, 'Pengajuan pinjaman ditolak.'),
        'data': _extractData(data),
      };
    } catch (e) {
      debugPrint('ApiService.applyLoan error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> submitPayment({
    required String loanId,
    required int amount,
    required String method,
    int? monthNumber,
    int? installmentId,
    String? proofImageUrl,
    String? notes,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final parsedLoanId = int.tryParse(loanId) ?? loanId;
      final bodyPayload = <String, dynamic>{
        'id_pinjaman': parsedLoanId,
        'nominal': amount,
        'metode_pembayaran': _normalizePaymentMethod(method),
        'catatan': notes ?? 'Pembayaran angsuran via Mobile Migrant Care',
      };
      if (installmentId != null) {
        bodyPayload['id_angsuran'] = installmentId;
      }
      if (proofImageUrl != null && proofImageUrl.trim().isNotEmpty) {
        bodyPayload['bukti_pembayaran'] = proofImageUrl.trim();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/pembayaran-pinjaman'),
              headers: _buildHeaders(),
              body: jsonEncode(bodyPayload),
            )
            .timeout(const Duration(seconds: 25)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Bukti pembayaran angsuran terkirim.')
                : _extractErrorMessage(
                  data,
                  'Pembayaran angsuran gagal diproses.',
                ),
        'data': _extractData(data),
      };
    } catch (e) {
      debugPrint('ApiService.submitPayment error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  // ==========================================
  // 5. SAHABAT AI
  // ==========================================
  Future<Map<String, dynamic>> sendAiChat(
    String message, {
    String? style,
    List<Map<String, String>>? history,
  }) async {
    try {
      final bodyMap = <String, dynamic>{'message': message};
      if (style != null && style.isNotEmpty) {
        bodyMap['style'] = style;
      }
      if (history != null && history.isNotEmpty) {
        bodyMap['history'] = history;
      }
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/ai/chat'),
              headers: _buildHeaders(),
              body: jsonEncode(bodyMap),
            )
            .timeout(const Duration(seconds: 28)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        final payload = _extractData(data);
        final replyText =
            (payload is Map ? payload['reply'] : null) ??
            data['message'] ??
            'Respon AI berhasil diterima.';
        final src =
            (payload is Map ? payload['source'] : null) ??
            data['source'] ??
            'gemini';
        return {
          'success': true,
          'message': replyText.toString(),
          'source': src.toString(),
        };
      }
    } catch (e) {
      debugPrint('ApiService.sendAiChat error: $e');
    }
    return {'success': false, 'message': 'Gagal menghubungi asisten AI.'};
  }

  Future<Map<String, dynamic>?> analyzeBusinessAi({
    required String businessName,
    required String sector,
    required int capitalAmount,
    int tenorMonths = 3,
  }) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/ai/analyze-business'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'businessName': businessName,
                'sector': sector,
                'capitalAmount': capitalAmount,
                'tenorMonths': tenorMonths,
              }),
            )
            .timeout(const Duration(seconds: 20)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data) && data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
    } catch (e) {
      debugPrint('ApiService.analyzeBusinessAi error: $e');
    }
    return null;
  }

  /// AI Vision OCR Scanner: mengirim gambar struk (base64 data URI) ke backend Gemini Vision.
  Future<Map<String, dynamic>> scanReceiptAi({
    required String imageBase64,
    int? expectedNominal,
  }) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/ai/scan-receipt'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'image_base64': imageBase64,
                if (expectedNominal != null)
                  'expected_nominal': expectedNominal,
              }),
            )
            .timeout(const Duration(seconds: 28)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'message':
              data['message']?.toString() ?? 'Pemindaian AI OCR berhasil.',
          'data': _extractData(data),
        };
      }
      return {
        'success': false,
        'message':
            data['message']?.toString() ?? 'Gagal memindai bukti pembayaran.',
      };
    } catch (e) {
      debugPrint('ApiService.scanReceiptAi error: $e');
      return {
        'success': false,
        'message': 'Koneksi ke AI Vision OCR terganggu: $e',
      };
    }
  }

  /// Asisten Konten CMS Pengurus (Opsi A Hybrid: teks terstruktur + generate/rekomendasi foto).
  Future<Map<String, dynamic>> generateCmsAssistant({
    required String prompt,
    String target = 'news',
    bool generateImage = true,
    List<Map<String, String>>? history,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/ai/cms-assistant'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'prompt': prompt,
                'target': target,
                'generate_image': generateImage,
                if (history != null && history.isNotEmpty) 'history': history,
              }),
            )
            .timeout(const Duration(seconds: 32)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'message':
              data['message']?.toString() ?? 'Draf konten CMS siap digunakan.',
          'data': _extractData(data),
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(
          data,
          'Gagal menghasilkan draf konten CMS.',
        ),
      };
    } catch (e) {
      debugPrint('ApiService.generateCmsAssistant error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  /// Membuat link pembayaran DOKU Checkout (/checkout/v1/payment) via backend Laravel.
  Future<Map<String, dynamic>> createDokuPayment({
    required String purposeType,
    required int nominal,
    String? tipe,
    int? idJenisSimpanan,
    String? periode,
    int? idPinjaman,
    int? idAngsuran,
    String? catatan,
  }) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/payment-gateway/doku/create'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'purpose_type': purposeType,
                'nominal': nominal,
                if (tipe != null) 'tipe': tipe,
                if (idJenisSimpanan != null)
                  'id_jenis_simpanan': idJenisSimpanan,
                if (periode != null) 'periode': periode,
                if (idPinjaman != null) 'id_pinjaman': idPinjaman,
                if (idAngsuran != null) 'id_angsuran': idAngsuran,
                if (catatan != null) 'catatan': catatan,
              }),
            )
            .timeout(const Duration(seconds: 20)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'message':
              data['message']?.toString() ??
              'Sesi DOKU Checkout berhasil dibuat.',
          'data': _extractData(data),
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(
          data,
          'Gagal membuat sesi pembayaran DOKU.',
        ),
      };
    } catch (e) {
      debugPrint('ApiService.createDokuPayment error: $e');
      return {
        'success': false,
        'message': _formatConnectionError(e),
      };
    }
  }

  /// Mengecek status pembayaran DOKU Checkout secara realtime dan membukukan otomatis bila SUCCESS.
  Future<Map<String, dynamic>> checkDokuPaymentStatus(
    String invoiceNumber,
  ) async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse(
                '$activeUrl/payment-gateway/doku/status/${Uri.encodeComponent(invoiceNumber)}',
              ),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 20)),
      );

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'message':
              data['message']?.toString() ?? 'Status DOKU berhasil diperiksa.',
          'data': _extractData(data),
        };
      }
      return {
        'success': false,
        'message':
            data['message']?.toString() ?? 'Gagal memeriksa status DOKU.',
      };
    } catch (e) {
      debugPrint('ApiService.checkDokuPaymentStatus error: $e');
      return {
        'success': false,
        'message': 'Koneksi ke server status DOKU terganggu: $e',
      };
    }
  }

  // ==========================================
  // 6. NOTIFIKASI & SIARAN PENGUMUMAN
  // ==========================================
  Future<List<Map<String, dynamic>>> getNotifications() async {
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(Uri.parse('$activeUrl/notifications'), headers: _buildHeaders())
            .timeout(const Duration(seconds: 8)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getNotifications error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> postBroadcastNotification({
    required String title,
    required String body,
    String category = 'INFO & PROMO',
    String icon = 'campaign',
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/admin/notifications'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'title': title,
                'body': body,
                'category': category,
                'icon': icon,
              }),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Notifikasi berhasil disiarkan.')
            : _extractErrorMessage(
                data,
                'Fitur broadcast belum tersedia di backend.',
              ),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postBroadcastNotification error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteBroadcastNotification(String id) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/admin/notifications/$id'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Notifikasi berhasil dihapus.')
            : _extractErrorMessage(data, 'Gagal menghapus notifikasi.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteBroadcastNotification error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 7. MANAJEMEN CMS WEBSITE (KHUSUS PENGURUS)
  // ==========================================
  int _parseIntAmount(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.round();
    final str = val.toString().trim();
    final asDouble = double.tryParse(str);
    if (asDouble != null) return asDouble.round();
    return int.tryParse(str.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;
  }

  String _extractDateOnly(dynamic val, [String fallback = '-']) {
    if (val == null) return fallback;
    final s = val.toString().trim();
    if (s.isEmpty) return fallback;
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

  Future<Map<String, dynamic>> uploadCmsImage(
    String base64OrUrl, {
    String folder = 'gallery',
  }) async {
    if (!hasToken)
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    final trimmed = base64OrUrl.trim();
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('/')) {
      return {'success': true, 'url': trimmed};
    }
    try {
      String ext = 'jpg';
      String payload = trimmed;
      if (trimmed.startsWith('data:')) {
        final commaIdx = trimmed.indexOf(',');
        if (commaIdx <= 0) {
          return {
            'success': false,
            'message': 'Format gambar base64 tidak valid.',
          };
        }
        final header = trimmed.substring(0, commaIdx).toLowerCase();
        if (header.contains('png')) {
          ext = 'png';
        } else if (header.contains('webp')) {
          ext = 'webp';
        } else if (header.contains('gif')) {
          ext = 'gif';
        }
        payload = trimmed.substring(commaIdx + 1);
      }

      final bytes = base64Decode(payload.replaceAll(RegExp(r'\s+'), ''));
      final response = await _runWithAutoHost((activeUrl) async {
        final req = http.MultipartRequest(
          'POST',
          Uri.parse('$activeUrl/cms/admin/upload-image'),
        );
        req.headers.addAll({
          'Accept': 'application/json',
          if (_token != null && _token!.isNotEmpty)
            'Authorization': 'Bearer $_token',
        });
        req.fields['folder'] = folder;
        req.files.add(
          http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: 'cms_upload.$ext',
          ),
        );

        final streamed = await req.send().timeout(const Duration(seconds: 25));
        return http.Response.fromStream(streamed);
      });
      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'url':
              data['url'] ?? (data['data'] is Map ? data['data']['url'] : null),
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(data, 'Gagal mengunggah gambar.'),
      };
    } catch (e) {
      debugPrint('ApiService.uploadCmsImage error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  String resolveMediaUrl(String? rawUrl) {
    final trimmed = (rawUrl ?? '').trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:')) {
      return trimmed;
    }
    final apiOrigin = baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    if (trimmed.startsWith('/')) {
      return '$apiOrigin$trimmed';
    }
    return '$apiOrigin/$trimmed';
  }

  Future<Map<String, dynamic>> getAdminCmsContent() async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/cms/admin/content'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 15)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? 'Konten CMS berhasil dimuat.'
                : _extractErrorMessage(data, 'Gagal memuat konten CMS admin.'),
        'data': data['data'] is Map ? Map<String, dynamic>.from(data['data']) : null,
      };
    } catch (e) {
      debugPrint('ApiService.getAdminCmsContent error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsBranding({
    required String logoUrl,
    String? siteTitle,
    String? tagline,
    String? faviconUrl,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      String resolvedLogo = logoUrl;
      if (logoUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(logoUrl, folder: 'branding');
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah logo.',
          };
        }
        resolvedLogo = uploadRes['url'].toString();
      }

      String? resolvedFavicon = faviconUrl;
      if (faviconUrl != null && faviconUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(faviconUrl, folder: 'branding');
        if (uploadRes['success'] == true && uploadRes['url'] != null) {
          resolvedFavicon = uploadRes['url'].toString();
        }
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/branding'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'logo_url': resolvedLogo,
                if (siteTitle != null) 'site_title': siteTitle,
                if (tagline != null) 'tagline': tagline,
                if (resolvedFavicon != null) 'favicon_url': resolvedFavicon,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Branding berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui branding.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsBranding error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsAbout({
    String? badge,
    required String headline,
    required String description,
    required String imageUrl,
    required String imageCaption,
    required String legalNumber,
    required String legalDate,
    required String jurisdiction,
    required String foundationPrinciple,
    required String vision,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      String resolvedImage = imageUrl;
      if (imageUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(imageUrl, folder: 'about');
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah foto Tentang Kami.',
          };
        }
        resolvedImage = uploadRes['url'].toString();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/about'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'badge': badge ?? '( Tentang Kami )',
                'headline': headline,
                'description': description,
                'image_url': resolvedImage,
                'image_caption': imageCaption,
                'legal_number': legalNumber,
                'legal_date': legalDate,
                'jurisdiction': jurisdiction,
                'foundation_principle': foundationPrinciple,
                'vision': vision,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Section Tentang Kami berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui Section Tentang Kami.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsAbout error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> postCmsMission({
    required String numLabel,
    required String title,
    required String description,
    required String tag,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/cms/admin/missions'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'num_label': numLabel,
                'title': title,
                'description': description,
                'tag': tag,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Butir misi berhasil ditambahkan.')
                : _extractErrorMessage(data, 'Gagal menambahkan butir misi.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsMission error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsMission({
    required String id,
    required String numLabel,
    required String title,
    required String description,
    required String tag,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/missions/$encodedId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'num_label': numLabel,
                'title': title,
                'description': description,
                'tag': tag,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Butir misi berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui butir misi.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsMission error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> deleteCmsMission(String id) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/cms/admin/missions/$encodedId'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Butir misi berhasil dihapus.')
                : _extractErrorMessage(data, 'Gagal menghapus butir misi.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsMission error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsContact({
    required String address,
    required String phone,
    required String whatsapp,
    required String email,
    required String operatingHours,
    String? googleMapsUrl,
    String? mapTitle,
    String? mapAddress,
    double? latitude,
    double? longitude,
    int? zoom,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/contact'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'address': address,
                'phone': phone,
                'whatsapp': whatsapp,
                'email': email,
                'operating_hours': operatingHours,
                if (googleMapsUrl != null) 'google_maps_url': googleMapsUrl,
                if (mapTitle != null) 'map_title': mapTitle,
                if (mapAddress != null) 'map_address': mapAddress,
                if (latitude != null) 'latitude': latitude,
                if (longitude != null) 'longitude': longitude,
                if (zoom != null) 'zoom': zoom,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Informasi kontak berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui informasi kontak.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsContact error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> postCmsMobileNews({
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) =>
      _postCmsMediaCollection(
        endpoint: 'cms/admin/mobile-news',
        uploadFolder: 'mobile_news',
        defaultSuccess: 'Kabar & Info Desa berhasil dipublikasikan.',
        defaultError: 'Gagal mempublikasikan kabar mobile.',
        title: title,
        category: category,
        date: date,
        location: location,
        imageUrl: imageUrl,
        description: description,
        isFeatured: isFeatured,
      );

  Future<Map<String, dynamic>> updateCmsMobileNews({
    required String id,
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) =>
      _updateCmsMediaCollection(
        endpoint: 'cms/admin/mobile-news',
        uploadFolder: 'mobile_news',
        defaultSuccess: 'Kabar & Info Desa berhasil diperbarui.',
        defaultError: 'Gagal memperbarui kabar mobile.',
        id: id,
        title: title,
        category: category,
        date: date,
        location: location,
        imageUrl: imageUrl,
        description: description,
        isFeatured: isFeatured,
      );

  Future<Map<String, dynamic>> deleteCmsMobileNews(String id) =>
      _deleteCmsMediaCollection(
        endpoint: 'cms/admin/mobile-news',
        defaultSuccess: 'Kabar & Info Desa berhasil dihapus.',
        defaultError: 'Gagal menghapus kabar mobile.',
        id: id,
      );

  Future<Map<String, dynamic>> postCmsGallery({
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) =>
      _postCmsMediaCollection(
        endpoint: 'cms/admin/gallery',
        uploadFolder: 'gallery',
        defaultSuccess: 'Foto galeri berhasil ditambahkan.',
        defaultError: 'Gagal mempublikasikan galeri.',
        title: title,
        category: category,
        date: date,
        location: location,
        imageUrl: imageUrl,
        description: description,
        isFeatured: isFeatured,
      );

  Future<Map<String, dynamic>> updateCmsGallery({
    required String id,
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) =>
      _updateCmsMediaCollection(
        endpoint: 'cms/admin/gallery',
        uploadFolder: 'gallery',
        defaultSuccess: 'Galeri berhasil diperbarui.',
        defaultError: 'Gagal memperbarui galeri.',
        id: id,
        title: title,
        category: category,
        date: date,
        location: location,
        imageUrl: imageUrl,
        description: description,
        isFeatured: isFeatured,
      );

  Future<Map<String, dynamic>> deleteCmsGallery(String id) =>
      _deleteCmsMediaCollection(
        endpoint: 'cms/admin/gallery',
        defaultSuccess: 'Galeri berhasil dihapus.',
        defaultError: 'Gagal menghapus galeri.',
        id: id,
      );

  Future<Map<String, dynamic>> _postCmsMediaCollection({
    required String endpoint,
    required String uploadFolder,
    required String defaultSuccess,
    required String defaultError,
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      String resolvedImageUrl = imageUrl;
      if (imageUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(imageUrl, folder: uploadFolder);
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah foto.',
          };
        }
        resolvedImageUrl = uploadRes['url'].toString();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/$endpoint'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'title': title,
                'category': category,
                'date': date,
                'location': location ?? 'Indramayu',
                'image_url': resolvedImageUrl,
                'description': description ?? '',
                'is_featured': isFeatured,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? defaultSuccess)
                : _extractErrorMessage(data, defaultError),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService._postCmsMediaCollection ($endpoint) error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> _updateCmsMediaCollection({
    required String endpoint,
    required String uploadFolder,
    required String defaultSuccess,
    required String defaultError,
    required String id,
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      String resolvedImageUrl = imageUrl;
      if (imageUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(imageUrl, folder: uploadFolder);
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah foto.',
          };
        }
        resolvedImageUrl = uploadRes['url'].toString();
      }

      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/$endpoint/$encodedId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'title': title,
                'category': category,
                'date': date,
                'location': location ?? 'Indramayu',
                'image_url': resolvedImageUrl,
                'description': description ?? '',
                'is_featured': isFeatured,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? defaultSuccess)
                : _extractErrorMessage(data, defaultError),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService._updateCmsMediaCollection ($endpoint) error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> _deleteCmsMediaCollection({
    required String endpoint,
    required String defaultSuccess,
    required String defaultError,
    required String id,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/$endpoint/$encodedId'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? defaultSuccess)
                : _extractErrorMessage(data, defaultError),
      };
    } catch (e) {
      debugPrint('ApiService._deleteCmsMediaCollection ($endpoint) error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> postCmsService({
    required String code,
    required String tag,
    required String title,
    required String description,
    List<String>? points,
    required String footerNote,
    int? orderIndex,
  }) async {
    if (!hasToken)
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/cms/admin/services'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'code': code,
                'tag': tag,
                'title': title,
                'description': description,
                'points': points ?? [],
                'footer_note': footerNote,
                if (orderIndex != null) 'order_index': orderIndex,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Layanan website berhasil disimpan.')
                : _extractErrorMessage(data, 'Gagal menyimpan layanan CMS.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsService error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsService({
    required String id,
    required String code,
    required String tag,
    required String title,
    required String description,
    List<String>? points,
    required String footerNote,
    int? orderIndex,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/services/$encodedId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'code': code,
                'tag': tag,
                'title': title,
                'description': description,
                'points': points ?? [],
                'footer_note': footerNote,
                if (orderIndex != null) 'order_index': orderIndex,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Layanan berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui layanan CMS.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsService error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> deleteCmsService(String id) async {
    if (!hasToken)
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/cms/admin/services/$encodedId'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Layanan berhasil dihapus.')
                : _extractErrorMessage(data, 'Gagal menghapus layanan CMS.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsService error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> postCmsFaq({
    required String question,
    required String answer,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/cms/admin/faqs'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'question': question,
                'answer': answer,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'FAQ berhasil ditambahkan.')
                : _extractErrorMessage(data, 'Gagal menambahkan FAQ.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsFaq error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsFaq({
    required String id,
    required String question,
    required String answer,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/faqs/$encodedId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'question': question,
                'answer': answer,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'FAQ berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui FAQ.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsFaq error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> deleteCmsFaq(String id) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/cms/admin/faqs/$encodedId'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'FAQ berhasil dihapus.')
                : _extractErrorMessage(data, 'Gagal menghapus FAQ.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsFaq error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> postCmsOfficer({
    required String fullName,
    required String positionTitle,
    required String role,
    String? roleTag,
    String? avatarUrl,
    String? duty,
    String? skNumber,
    int? termStartYear,
    int? termEndYear,
    bool isPublicDisplayed = true,
    String status = 'ACTIVE',
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      String? resolvedAvatar = avatarUrl;
      if (avatarUrl != null && avatarUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(avatarUrl, folder: 'officers');
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah foto pengurus.',
          };
        }
        resolvedAvatar = uploadRes['url'].toString();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/cms/admin/officers'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'fullName': fullName,
                'positionTitle': positionTitle,
                'role': role,
                if (roleTag != null && roleTag.isNotEmpty) 'roleTag': roleTag,
                if (resolvedAvatar != null && resolvedAvatar.isNotEmpty)
                  'avatarUrl': resolvedAvatar,
                if (duty != null) 'duty': duty,
                if (skNumber != null) 'skNumber': skNumber,
                if (termStartYear != null) 'termStartYear': termStartYear,
                if (termEndYear != null) 'termEndYear': termEndYear,
                'isPublicDisplayed': isPublicDisplayed,
                'status': status,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Pengurus berhasil ditambahkan.')
                : _extractErrorMessage(data, 'Gagal menambahkan pengurus CMS.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsOfficer error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsOfficer({
    required String id,
    required String fullName,
    required String positionTitle,
    required String role,
    String? roleTag,
    String? avatarUrl,
    String? duty,
    String? skNumber,
    int? termStartYear,
    int? termEndYear,
    bool isPublicDisplayed = true,
    String status = 'ACTIVE',
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      String? resolvedAvatar = avatarUrl;
      if (avatarUrl != null && avatarUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(avatarUrl, folder: 'officers');
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah foto pengurus.',
          };
        }
        resolvedAvatar = uploadRes['url'].toString();
      }

      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/officers/$encodedId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'fullName': fullName,
                'positionTitle': positionTitle,
                'role': role,
                if (roleTag != null) 'roleTag': roleTag,
                if (resolvedAvatar != null) 'avatarUrl': resolvedAvatar,
                if (duty != null) 'duty': duty,
                if (skNumber != null) 'skNumber': skNumber,
                if (termStartYear != null) 'termStartYear': termStartYear,
                if (termEndYear != null) 'termEndYear': termEndYear,
                'isPublicDisplayed': isPublicDisplayed,
                'status': status,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Pengurus berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui pengurus CMS.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsOfficer error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> deleteCmsOfficer(String id) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final encodedId = Uri.encodeComponent(id);
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/cms/admin/officers/$encodedId'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Pengurus berhasil dihapus.')
                : _extractErrorMessage(data, 'Gagal menghapus pengurus CMS.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsOfficer error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> updateCmsHero({
    required String badge,
    required String titleLine1,
    required String titleHighlight,
    required String titleLine2,
    required String description,
    required String ctaText,
    required String imageUrl,
    String? memberCountBadge,
    String? taglineBadge,
  }) async {
    if (!hasToken)
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      String resolvedImageUrl = imageUrl;
      if (imageUrl.trim().startsWith('data:')) {
        final uploadRes = await uploadCmsImage(imageUrl, folder: 'hero');
        if (uploadRes['success'] != true || uploadRes['url'] == null) {
          return {
            'success': false,
            'message': uploadRes['message'] ?? 'Gagal mengunggah gambar hero.',
          };
        }
        resolvedImageUrl = uploadRes['url'].toString();
      }

      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/cms/admin/hero'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'badge': badge,
                'title_line1': titleLine1,
                'title_highlight': titleHighlight,
                'title_line2': titleLine2,
                'description': description,
                'cta_text': ctaText,
                'image_url': resolvedImageUrl,
                if (memberCountBadge != null)
                  'member_count_badge': memberCountBadge,
                if (taglineBadge != null) 'tagline_badge': taglineBadge,
              }),
            )
            .timeout(const Duration(seconds: 15)),
      );

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ??
                    'Hero banner website berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui hero banner.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsHero error: $e');
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  // ==========================================
  // 8. OPERASIONAL PENGURUS & KETUA (PORTAL EKSEKUTIF)
  // ==========================================
  Future<Map<String, dynamic>> getFinancialOverview() async {
    if (!hasToken) return {};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/keuangan/overview'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 10)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final data = _extractData(body);
        if (data is Map) return Map<String, dynamic>.from(data);
      }
    } catch (e) {
      debugPrint('ApiService.getFinancialOverview error: $e');
    }
    return {};
  }

  Future<List<Map<String, dynamic>>> getAdminMembers({
    String? status,
    String? search,
  }) async {
    if (!hasToken) return [];
    try {
      final queryParams = <String, String>{};
      if (status != null && status.isNotEmpty) queryParams['status'] = status;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      final rawRows = await _fetchAllPaginated(
        path: '/anggota',
        query: queryParams,
        perPage: 200,
      );
      return rawRows.map((raw) {
        final st =
            (raw['status_keanggotaan'] ?? raw['status'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
        final totalSp = _parseIntAmount(raw['total_simpanan_pokok']);
        String normalizedStatus = 'PENDING_VERIFICATION';
        if (st == 'aktif' || st == 'active') {
          normalizedStatus = 'ACTIVE';
        } else if (st == 'menunggu_sp' || st == 'payment_pending') {
          normalizedStatus = 'PAYMENT_PENDING';
        } else if (st == 'keluar' || st == 'inactive') {
          normalizedStatus = 'INACTIVE';
        }
        return {
          ...raw,
          'id': (raw['id_anggota'] ?? raw['id'] ?? '').toString(),
          'fullName':
              (raw['nama_lengkap'] ?? raw['fullName'] ?? 'Anggota')
                  .toString(),
          'memberNumber':
              (raw['nomor_anggota'] ??
                      raw['nomor_register'] ??
                      raw['memberNumber'] ??
                      'CALON ANGGOTA')
                  .toString(),
          'nik': (raw['nik'] ?? '-').toString(),
          'phone': (raw['nomor_telepon'] ?? raw['phone'] ?? '-').toString(),
          'address': (raw['alamat'] ?? raw['address'] ?? '-').toString(),
          'occupation':
              (raw['pekerjaan'] ?? raw['occupation'] ?? 'Purna PMI')
                  .toString(),
          'status': normalizedStatus,
          'isSimpananPokokPaid': totalSp >= 100000 || st == 'aktif',
          'simpananPokokPaidAmount': totalSp,
          'totalPokokWajib': totalSp,
        };
      }).toList();
    } catch (e) {
      debugPrint('ApiService.getAdminMembers error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> verifyMemberAccount(String memberId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .patch(
              Uri.parse('$activeUrl/anggota/verifikasiAnggota'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'id_anggota': int.tryParse(memberId) ?? memberId,
                'status': 'APPROVED',
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Anggota berhasil diverifikasi.')
                : _extractErrorMessage(data, 'Verifikasi gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> confirmMemberSimpananPokok(
    String memberId, {
    int amount = 100000,
    String source = 'BANK',
    String? notes,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/anggota/$memberId/terima-dan-aktifkan'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'nominal': amount,
                'metode_pembayaran': _normalizePaymentMethod(source),
                'catatan':
                    notes ??
                    'Konfirmasi Aktivasi/Simpanan Pokok via Mobile Pengurus',
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Simpanan Pokok berhasil dikonfirmasi.')
                : _extractErrorMessage(
                  data,
                  'Konfirmasi Simpanan Pokok gagal.',
                ),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> deleteMember(
    String memberId, {
    String source = 'BANK',
    String? reason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/anggota/$memberId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'source': source,
                'alasan':
                    reason ??
                    'Anggota mengundurkan diri / dikeluarkan oleh pengurus',
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Anggota berhasil dikeluarkan.')
                : _extractErrorMessage(data, 'Gagal memproses anggota keluar.'),
        'data': data['data'],
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> createAdminSaving({
    required String memberId,
    required String type,
    required int amount,
    required String source,
    String? notes,
  }) async {
    return submitDeposit(
      type: type,
      amount: amount,
      paymentMethod: source,
      notes: notes,
      memberId: memberId,
    );
  }

  Future<Map<String, dynamic>> updateAdminSaving(
    String savingId, {
    String? type,
    int? amount,
    String? source,
    String? notes,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/transaksi-simpanan/$savingId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                if (amount != null) 'nominal': amount,
                if (source != null)
                  'metode_pembayaran': _normalizePaymentMethod(source),
                if (notes != null) 'catatan': notes,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Simpanan berhasil diperbarui.')
                : _extractErrorMessage(data, 'Gagal memperbarui simpanan.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> deleteAdminSaving(String savingId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .delete(
              Uri.parse('$activeUrl/transaksi-simpanan/$savingId'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Simpanan berhasil dihapus.')
                : _extractErrorMessage(data, 'Gagal menghapus simpanan.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> extendLoan(
    String loanId, {
    String? notes,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/periode-pinjaman'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'id_pinjaman': int.tryParse(loanId) ?? loanId,
                if (notes != null) 'catatan': notes,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Periode pinjaman diperpanjang.')
                : _extractErrorMessage(data, 'Gagal memperpanjang pinjaman.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>?> getShuReport() async {
    if (!hasToken) return null;
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/reports/shu/members'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final data = _extractData(body);
        if (data is Map) return Map<String, dynamic>.from(data);
        if (data is List) return {'members': data};
      }
    } catch (e) {
      debugPrint('ApiService.getShuReport error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getMyShu({String? memberId}) async {
    if (!hasToken) return null;
    try {
      final qp = <String, String>{'all': '1'};
      if (memberId != null && memberId.isNotEmpty) {
        qp['id_anggota'] = memberId;
      }
      final response = await _runWithAutoHost((activeUrl) {
        final uri = Uri.parse(
          '$activeUrl/hasil-shu-penerima',
        ).replace(queryParameters: qp);
        return http
            .get(uri, headers: _buildHeaders())
            .timeout(const Duration(seconds: 12));
      });
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final records = _extractList(body);
        double totalShu = 0;
        for (final r in records) {
          totalShu +=
              double.tryParse(
                (r['total_shu_diterima'] ?? r['jumlah_shu'] ?? 0).toString(),
              ) ??
              0;
        }
        return {'total_shu': totalShu.round(), 'records': records};
      }
    } catch (e) {
      debugPrint('ApiService.getMyShu error: $e');
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getAdminSavings({String? type}) async {
    if (!hasToken) return [];
    try {
      final qp = <String, String>{};
      if (type != null && type.isNotEmpty) qp['kode'] = type;
      final rawRows = await _fetchAllPaginated(
        path: '/transaksi-simpanan',
        query: qp,
        perPage: 200,
      );
      return rawRows.map((raw) {
        final anggota =
            raw['anggota'] is Map
                ? Map<String, dynamic>.from(raw['anggota'] as Map)
                : <String, dynamic>{};
        final simpanan =
            raw['simpanan'] is Map
                ? Map<String, dynamic>.from(raw['simpanan'] as Map)
                : <String, dynamic>{};
        final jenis =
            simpanan['jenis_simpanan'] is Map
                ? Map<String, dynamic>.from(simpanan['jenis_simpanan'] as Map)
                : (simpanan['jenisSimpanan'] is Map
                    ? Map<String, dynamic>.from(
                      simpanan['jenisSimpanan'] as Map,
                    )
                    : <String, dynamic>{});
        final st = (raw['status'] ?? '').toString().toLowerCase().trim();
        String normalizedStatus = 'CONFIRMED';
        if (st == 'menunggu' ||
            st == 'pending' ||
            st == 'pending_verifikasi') {
          normalizedStatus = 'PENDING';
        } else if (st == 'ditolak' || st == 'rejected') {
          normalizedStatus = 'REJECTED';
        }
        return {
          ...raw,
          'id': (raw['id_transaksi_simpanan'] ?? raw['id'] ?? '').toString(),
          'memberId':
              (raw['id_anggota'] ?? anggota['id_anggota'] ?? '').toString(),
          'memberName':
              (anggota['nama_lengkap'] ?? raw['memberName'] ?? 'Anggota')
                  .toString(),
          'memberNumber':
              (anggota['nomor_anggota'] ??
                      anggota['nomor_register'] ??
                      raw['memberNumber'] ??
                      '-')
                  .toString(),
          'type':
              (jenis['kode'] ?? raw['type'] ?? 'SUKARELA')
                  .toString()
                  .toUpperCase(),
          'typeName': (jenis['nama'] ?? 'Simpanan').toString(),
          'transactionKind': (raw['jenis_transaksi'] ?? 'setor').toString(),
          'amount': _parseIntAmount(raw['nominal'] ?? raw['amount']),
          'status': normalizedStatus,
          'transactionDate': _extractDateOnly(
            raw['tanggal_pembayaran'] ?? raw['created_at'],
          ),
          'notes': (raw['catatan'] ?? raw['notes'] ?? '').toString(),
        };
      }).toList();
    } catch (e) {
      debugPrint('ApiService.getAdminSavings error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> verifySavingTransaction(
    String savingId, {
    required bool isApproved,
    String? rejectionReason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/transaksi-simpanan/$savingId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'status': isApproved ? 'diterima' : 'ditolak',
                if (rejectionReason != null && rejectionReason.isNotEmpty)
                  'catatan': rejectionReason,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Verifikasi simpanan berhasil.')
                : _extractErrorMessage(data, 'Verifikasi simpanan gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminLoans({String? status}) async {
    if (!hasToken) return [];
    try {
      final qp = <String, String>{'per_page': '100'};
      if (status != null && status.isNotEmpty) qp['status'] = status;
      final response = await _runWithAutoHost((activeUrl) {
        final uri = Uri.parse(
          '$activeUrl/pinjaman',
        ).replace(queryParameters: qp);
        return http
            .get(uri, headers: _buildHeaders())
            .timeout(const Duration(seconds: 12));
      });
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body).map((raw) {
          final anggota =
              raw['anggota'] is Map
                  ? Map<String, dynamic>.from(raw['anggota'] as Map)
                  : <String, dynamic>{};
          final rawSt = (raw['status'] ?? '').toString().toLowerCase().trim();
          final p1 = raw['id_penyetuju_satu'];
          final p2 = raw['id_penyetuju_dua'];
          final hasOne = p1 != null && p1.toString().isNotEmpty;
          final hasTwo = p2 != null && p2.toString().isNotEmpty;

          String normalizedStatus = rawSt.toUpperCase();
          if (rawSt == 'diajukan') {
            normalizedStatus =
                (hasOne || hasTwo) ? 'VERIFIED_BENDAHARA' : 'SUBMITTED';
          } else if (rawSt == 'disetujui') {
            normalizedStatus = 'APPROVED';
          } else if (rawSt == 'aktif') {
            normalizedStatus = 'ACTIVE';
          } else if (rawSt == 'lunas') {
            normalizedStatus = 'PAID_OFF';
          } else if (rawSt == 'ditolak') {
            normalizedStatus = 'REJECTED';
          } else if (rawSt == 'dibatalkan') {
            normalizedStatus = 'CANCELLED';
          } else if (rawSt == 'macet') {
            normalizedStatus = 'MACET';
          }

          final amount = _parseIntAmount(
            raw['jumlah_pokok_disetujui'] ??
                raw['jumlah_pokok_pengajuan'] ??
                raw['amount'],
          );
          final tenor = _parseIntAmount(
            raw['tenor_bulan_disetujui'] ??
                raw['tenor_bulan_diajukan'] ??
                raw['tenorMonths'] ??
                3,
          );
          final totalKewajiban = _parseIntAmount(raw['total_kewajiban']);
          final monthly =
              raw['monthlyInstallment'] != null
                  ? _parseIntAmount(raw['monthlyInstallment'])
                  : (tenor > 0
                      ? ((totalKewajiban > 0 ? totalKewajiban : amount) / tenor)
                          .round()
                      : 0);

          return {
            ...raw,
            'id': (raw['id_pinjaman'] ?? raw['id'] ?? '').toString(),
            'loanNumber':
                (raw['nomor_pengajuan'] ?? raw['loanNumber'] ?? '-').toString(),
            'memberId':
                (raw['id_anggota'] ?? anggota['id_anggota'] ?? '').toString(),
            'memberName':
                (anggota['nama_lengkap'] ?? raw['memberName'] ?? 'Anggota')
                    .toString(),
            'memberNumber':
                (anggota['nomor_anggota'] ?? raw['memberNumber'] ?? '-')
                    .toString(),
            'purpose':
                (raw['tujuan'] ?? raw['purpose'] ?? 'Modal Usaha Mikro')
                    .toString(),
            'amount': amount,
            'tenorMonths': tenor > 0 ? tenor : 3,
            'monthlyInstallment': monthly,
            'idPenyetujuSatu': int.tryParse(p1?.toString() ?? ''),
            'idPenyetujuDua': int.tryParse(p2?.toString() ?? ''),
            'status': normalizedStatus,
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('ApiService.getAdminLoans error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> verifyLoanByBendahara(String loanId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .patch(
              Uri.parse('$activeUrl/pinjaman/$loanId/setujui'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Pinjaman berhasil disetujui tahap 1.')
                : _extractErrorMessage(data, 'Persetujuan gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> approveLoanByKetua(
    String loanId, {
    required String decision,
    String? rejectionReason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost((activeUrl) {
        final endpoint =
            decision.toUpperCase() == 'REJECT'
                ? '$activeUrl/pinjaman/$loanId/tolak'
                : '$activeUrl/pinjaman/$loanId/setujui';
        return http
            .patch(
              Uri.parse(endpoint),
              headers: _buildHeaders(),
              body: jsonEncode({
                if (rejectionReason != null && rejectionReason.isNotEmpty)
                  'alasan': rejectionReason,
              }),
            )
            .timeout(const Duration(seconds: 12));
      });
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ??
                    'Keputusan persetujuan pinjaman berhasil disimpan.')
                : _extractErrorMessage(
                  data,
                  'Gagal memproses keputusan pinjaman.',
                ),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<Map<String, dynamic>> disburseApprovedLoan(
    String loanId, {
    required int nominal,
    String paymentMethod = 'tunai',
    String? notes,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/pencairan-pinjaman'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'id_pinjaman': int.tryParse(loanId) ?? loanId,
                'nominal': nominal,
                'metode_pembayaran': paymentMethod,
                if (notes != null && notes.isNotEmpty) 'catatan': notes,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Dana pinjaman berhasil dicairkan.')
                : _extractErrorMessage(data, 'Pencairan pinjaman gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminPayments() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/pembayaran-pinjaman?per_page=100'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body).map((raw) {
          final pinjaman =
              raw['pinjaman'] is Map
                  ? Map<String, dynamic>.from(raw['pinjaman'] as Map)
                  : <String, dynamic>{};
          final anggota =
              pinjaman['anggota'] is Map
                  ? Map<String, dynamic>.from(pinjaman['anggota'] as Map)
                  : <String, dynamic>{};
          final rawSt = (raw['status'] ?? '').toString().toLowerCase().trim();
          String normalizedStatus = 'CONFIRMED';
          if (rawSt == 'menunggu_verifikasi' ||
              rawSt == 'menunggu' ||
              rawSt == 'pending') {
            normalizedStatus = 'PENDING';
          } else if (rawSt == 'ditolak' || rawSt == 'rejected') {
            normalizedStatus = 'REJECTED';
          }
          return {
            ...raw,
            'id': (raw['id_pembayaran_pinjaman'] ?? raw['id'] ?? '').toString(),
            'loanId':
                (raw['id_pinjaman'] ?? pinjaman['id_pinjaman'] ?? '')
                    .toString(),
            'memberName':
                (anggota['nama_lengkap'] ?? raw['memberName'] ?? 'Anggota')
                    .toString(),
            'amount': _parseIntAmount(raw['nominal'] ?? raw['amount']),
            'monthNumber':
                (raw['id_angsuran'] ?? raw['monthNumber'] ?? '1').toString(),
            'paymentDate': _extractDateOnly(
              raw['tanggal_pembayaran'] ?? raw['created_at'],
            ),
            'status': normalizedStatus,
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('ApiService.getAdminPayments error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> verifyLoanPayment(
    String paymentId, {
    required bool isApproved,
    String? rejectionReason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .put(
              Uri.parse('$activeUrl/pembayaran-pinjaman/$paymentId'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'status': isApproved ? 'diterima' : 'ditolak',
                if (rejectionReason != null && rejectionReason.isNotEmpty)
                  'catatan': rejectionReason,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ??
                    'Pembayaran angsuran berhasil diverifikasi.')
                : _extractErrorMessage(data, 'Verifikasi pembayaran gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<List<Map<String, dynamic>>> getFinanceCategories() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/kategori-transaksi-keuangan?per_page=100'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getFinanceCategories error: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getCashBankAccounts() async {
    if (!hasToken) return [];
    try {
      final rawRows = await _fetchAllPaginated(
        path: '/akun-kas-bank',
        perPage: 100,
      );
      return rawRows.map((raw) {
        return {
          ...raw,
          'id': (raw['id_akun_kas_bank'] ?? raw['id'] ?? '').toString(),
          'type': (raw['jenis'] ?? raw['type'] ?? 'CASH').toString(),
          'openingBalance': _parseIntAmount(
            raw['saldo_awal'] ?? raw['openingBalance'],
          ),
        };
      }).toList();
    } catch (e) {
      debugPrint('ApiService.getCashBankAccounts error: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getCashTransactions() async {
    if (!hasToken) return [];
    try {
      final rawRows = await _fetchAllPaginated(
        path: '/transaksi-keuangan',
        perPage: 100,
      );
      return rawRows.map((raw) {
        final kat =
            raw['kategori'] is Map
                ? Map<String, dynamic>.from(raw['kategori'] as Map)
                : <String, dynamic>{};
        final arah =
            (kat['arah_transaksi'] ?? raw['arah_transaksi'] ?? 'masuk')
                .toString()
                .toLowerCase()
                .trim();
        final String type;
        if (arah == 'mutasi' || arah == 'transfer') {
          type = 'TRANSFER';
        } else if (arah == 'keluar' || arah == 'expense') {
          type = 'OUT';
        } else {
          type = 'IN';
        }
        return {
          ...raw,
          'id': (raw['id_transaksi_keuangan'] ?? raw['id'] ?? '').toString(),
          'type': type,
          'status': (raw['status'] ?? 'dibukukan').toString(),
          'amount': _parseIntAmount(raw['nominal'] ?? raw['amount']),
          'description':
              (raw['deskripsi'] ??
                      kat['nama'] ??
                      raw['nomor_transaksi'] ??
                      '-')
                  .toString(),
          'category':
              (kat['nama'] ?? kat['kode'] ?? 'OPERASIONAL').toString(),
          'transactionDate': _extractDateOnly(
            raw['tanggal_transaksi'] ?? raw['created_at'],
          ),
        };
      }).toList();
    } catch (e) {
      debugPrint('ApiService.getCashTransactions error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> postCashTransaction({
    required String type,
    int? categoryId,
    String category = 'OPERASIONAL',
    required int amount,
    required String description,
    String source = 'BANK',
    int? recordedBy,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      int? resolvedCategoryId = categoryId;
      if (resolvedCategoryId == null) {
        final categories = await getFinanceCategories();
        final wantedArah = type.toUpperCase() == 'OUT' ? 'keluar' : 'masuk';
        final matching = categories.where(
          (c) =>
              (c['arah_transaksi'] ?? '').toString().toLowerCase().trim() ==
              wantedArah,
        );
        final byCodeOrName = matching.where((c) {
          final kode = (c['kode'] ?? '').toString().toUpperCase();
          final nama = (c['nama'] ?? '').toString().toUpperCase();
          final target = category.toUpperCase();
          return kode == target ||
              nama.contains(target) ||
              kode ==
                  (wantedArah == 'keluar'
                      ? 'BEBAN_LAINNYA'
                      : 'PENDAPATAN_LAIN');
        });
        final picked =
            byCodeOrName.isNotEmpty
                ? byCodeOrName.first
                : (matching.isNotEmpty
                    ? matching.first
                    : (categories.isNotEmpty ? categories.first : null));
        resolvedCategoryId = int.tryParse(
          picked?['id_kategori_transaksi']?.toString() ?? '',
        );
      }
      if (resolvedCategoryId == null) {
        return {
          'success': false,
          'message': 'Kategori transaksi keuangan tidak ditemukan.',
        };
      }

      int? userId = recordedBy;
      if (userId == null) {
        final me = await getMe();
        userId = int.tryParse(me?['id']?.toString() ?? '');
      }
      if (userId == null) {
        return {
          'success': false,
          'message': 'Identitas pencatat transaksi tidak ditemukan.',
        };
      }

      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/transaksi-keuangan'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'id_kategori_transaksi': resolvedCategoryId,
                'nominal': amount,
                'tanggal_transaksi': dateStr,
                'metode_pembayaran':
                    source.toUpperCase() == 'KAS_TUNAI' ? 'tunai' : 'transfer',
                'deskripsi': description,
                'dicatat_oleh': userId,
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Transaksi kas berhasil dicatat.')
                : _extractErrorMessage(data, 'Gagal mencatat transaksi kas.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<List<Map<String, dynamic>>> getInventoryItems() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/inventaris-aset?per_page=100'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body).map((raw) {
          final qty = _parseIntAmount(
            raw['jumlah_unit'] ?? raw['quantity'] ?? 1,
          );
          final unitVal = _parseIntAmount(
            raw['harga_satuan'] ?? raw['unitPrice'] ?? 0,
          );
          final totalVal = _parseIntAmount(
            raw['nilai_perolehan'] ?? raw['acquisitionCost'] ?? (unitVal * qty),
          );
          return {
            ...raw,
            'id': (raw['id_aset'] ?? raw['id'] ?? '').toString(),
            'code': (raw['kode_aset'] ?? raw['code'] ?? '-').toString(),
            'name': (raw['nama_aset'] ?? raw['name'] ?? 'Aset').toString(),
            'category': (raw['category'] ?? 'Inventaris Koperasi').toString(),
            'quantity': qty,
            'unitValue': unitVal,
            'totalValue': totalVal,
            'condition':
                (raw['status'] ?? raw['condition'] ?? 'AKTIF')
                    .toString()
                    .toUpperCase(),
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('ApiService.getInventoryItems error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> postInventoryItem({
    required String name,
    required String category,
    required int quantity,
    required int unitValue,
    int usefulLifeYears = 4,
    String condition = 'aktif',
    String? location,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .post(
              Uri.parse('$activeUrl/inventaris-aset'),
              headers: _buildHeaders(),
              body: jsonEncode({
                'nama_aset': name,
                'tanggal_perolehan': dateStr,
                'jumlah_unit': quantity,
                'harga_satuan': unitValue,
                'nilai_perolehan': unitValue * quantity,
                'umur_manfaat_tahun': usefulLifeYears < 1 ? 4 : usefulLifeYears,
                'status':
                    condition.toLowerCase() == 'baik'
                        ? 'aktif'
                        : condition.toLowerCase(),
              }),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message':
            ok
                ? (data['message'] ?? 'Aset inventaris berhasil ditambahkan.')
                : _extractErrorMessage(data, 'Gagal menambahkan aset.'),
      };
    } catch (e) {
      return {'success': false, 'message': _formatConnectionError(e)};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminOfficers() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/admin/users?per_page=100'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body)
            .where((u) {
              final r =
                  (u['rawRole'] ?? u['role'] ?? '')
                      .toString()
                      .toLowerCase()
                      .trim();
              return [
                'admin',
                'ketua',
                'bendahara',
                'sekretaris',
                'pengawas',
              ].contains(r);
            })
            .map(
              (u) => {
                ...u,
                'fullName':
                    (u['name'] ?? u['fullName'] ?? u['username'] ?? 'Pengurus')
                        .toString(),
                'role': (u['rawRole'] ?? u['role'] ?? 'pengurus').toString(),
                'skNumber': (u['skNumber'] ?? 'SK-KOP-PMI/2024').toString(),
              },
            )
            .toList();
      }
    } catch (e) {
      debugPrint('ApiService.getAdminOfficers error: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    if (!hasToken) return [];
    try {
      final response = await _runWithAutoHost(
        (activeUrl) => http
            .get(
              Uri.parse('$activeUrl/log-audit?per_page=100'),
              headers: _buildHeaders(),
            )
            .timeout(const Duration(seconds: 12)),
      );
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body).map((raw) {
          final pengguna =
              raw['pengguna'] is Map
                  ? Map<String, dynamic>.from(raw['pengguna'] as Map)
                  : <String, dynamic>{};
          final peran =
              raw['peran'] is Map
                  ? Map<String, dynamic>.from(raw['peran'] as Map)
                  : <String, dynamic>{};
          return {
            ...raw,
            'id': (raw['id_log_audit'] ?? raw['id'] ?? '').toString(),
            'action':
                (raw['aksi'] ?? raw['action'] ?? 'ACTION')
                    .toString()
                    .toUpperCase(),
            'entity':
                (raw['modul'] ?? raw['nama_tabel'] ?? raw['entity'] ?? '-')
                    .toString()
                    .toUpperCase(),
            'details': (raw['deskripsi'] ?? raw['details'] ?? '-').toString(),
            'userName':
                (pengguna['name'] ?? raw['userName'] ?? 'Pengurus').toString(),
            'userRole':
                (peran['nama'] ?? raw['userRole'] ?? 'pengurus').toString(),
            'timestamp':
                (raw['created_at'] ?? raw['timestamp'] ?? '').toString(),
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('ApiService.getAuditLogs error: $e');
    }
    return [];
  }
}
