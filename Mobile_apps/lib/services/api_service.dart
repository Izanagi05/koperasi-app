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
  bool isOfflineMode = false;

  void setBaseUrl(String url) {
    _customBaseUrl = url;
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
    // IP LAN default untuk pengujian perangkat fisik Android / iOS
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://192.168.1.182:8000/api';
    }
    return 'http://localhost:8000/api';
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
      return d.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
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
    } else if (errSource is String && errSource.isNotEmpty && errSource != msg) {
      msg = '$msg ($errSource)';
    }
    return msg;
  }

  String _normalizePaymentMethod(String method) {
    final upper = method.toUpperCase();
    if (upper.contains('BRILINK')) return 'BRILINK';
    if (upper.contains('QRIS')) return 'QRIS';
    if (upper.contains('TUNAI') || upper.contains('CASH') || upper.contains('KAS')) {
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
      final response = await http
          .get(
            Uri.parse('$baseUrl/cms/content'),
            headers: _buildHeaders(withAuth: false),
          )
          .timeout(const Duration(seconds: 8));

      final body = _decodeJson(response.body);
      if (_isOk(response, body) && body['data'] is Map) {
        return CmsPublicData.fromJson(Map<String, dynamic>.from(body['data'] as Map));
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

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register-anggota'),
            headers: _buildHeaders(withAuth: false),
            body: jsonEncode(bodyPayload),
          )
          .timeout(const Duration(seconds: 15));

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
      return {
        'success': false,
        'message': 'Gagal menghubungi server API: $e',
      };
    }
  }

  Future<Map<String, dynamic>> login(String login, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: _buildHeaders(withAuth: false),
            body: jsonEncode({'login': login, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        final payload = _extractData(data);
        final token = (payload is Map ? payload['token'] : null) ?? data['token'];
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
      return {
        'success': false,
        'message': 'Gagal menghubungi server API: $e',
      };
    }
  }

  Future<Map<String, dynamic>?> getMe() async {
    if (isOfflineMode || !hasToken) return null;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/auth/me'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 8));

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
      await http
          .post(
            Uri.parse('$baseUrl/auth/logout'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 5));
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
      if (email != null && email.trim().isNotEmpty) bodyPayload['email'] = email.trim();
      if (address != null) bodyPayload['address'] = address;
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        bodyPayload['avatar_url'] = avatarUrl;
      }

      final response = await http
          .put(
            Uri.parse('$baseUrl/auth/profile'),
            headers: _buildHeaders(),
            body: jsonEncode(bodyPayload),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      final payload = _extractData(data);
      final user = payload is Map ? (payload['user'] ?? payload) : data['user'];

      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Profil berhasil diperbarui.')
            : _extractErrorMessage(data, 'Gagal memperbarui profil.'),
        'user': user,
      };
    } catch (e) {
      debugPrint('ApiService.updateProfile error: $e');
      return {'success': false, 'message': 'Gagal memperbarui profil: $e'};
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
      final response = await http
          .put(
            Uri.parse('$baseUrl/auth/change-password'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'current_password': currentPassword,
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Kata sandi berhasil diperbarui.')
            : _extractErrorMessage(data, 'Gagal mengubah kata sandi.'),
      };
    } catch (e) {
      debugPrint('ApiService.changePassword error: $e');
      return {'success': false, 'message': 'Gagal mengubah kata sandi: $e'};
    }
  }

  // ==========================================
  // 2B. SSO & SOCIAL ACCOUNT LINKING
  // ==========================================
  Future<List<Map<String, dynamic>>> getSocialAccounts() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/auth/social-accounts'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 8));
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
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/social-accounts/link'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'provider': provider.trim().toLowerCase(),
              'provider_email': providerEmail.trim().toLowerCase(),
              if (providerName != null) 'provider_name': providerName,
              if (providerId != null) 'provider_id': providerId,
              if (avatarUrl != null) 'avatar_url': avatarUrl,
              if (userId != null && userId.isNotEmpty) 'user_id': userId,
              if (userEmail != null && userEmail.isNotEmpty) 'user_email': userEmail,
              if (userRole != null && userRole.isNotEmpty) 'user_role': userRole,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      final newToken = data['token']?.toString() ?? '';
      if (newToken.isNotEmpty) setToken(newToken);
      return {
        'success': _isOk(response, data),
        'message': data['message'] ?? 'Akun SSO belum tersedia di endpoint backend aktif.',
        'data': data['data'],
        'social_accounts': data['social_accounts'],
        if (newToken.isNotEmpty) 'token': newToken,
      };
    } catch (e) {
      debugPrint('ApiService.linkSocialAccount error: $e');
      return {
        'success': false,
        'message': 'Gagal menautkan akun ke server database: $e',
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
      if (userEmail != null && userEmail.isNotEmpty) queryParams['user_email'] = userEmail;
      if (userRole != null && userRole.isNotEmpty) queryParams['user_role'] = userRole;
      final uri = Uri.parse('$baseUrl/auth/social-accounts/$cleanProvider')
          .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

      final response = await http.delete(uri, headers: _buildHeaders()).timeout(const Duration(seconds: 10));
      final data = _decodeJson(response.body);
      return {
        'success': _isOk(response, data),
        'message': data['message'] ?? 'Tautan akun berhasil diputuskan.',
        'social_accounts': data['social_accounts'],
      };
    } catch (e) {
      debugPrint('ApiService.unlinkSocialAccount error: $e');
      return {'success': false, 'message': 'Gagal memutuskan tautan: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getPublicLinkedSocialAccounts(String provider) async {
    try {
      final cleanProvider = provider.trim().toLowerCase();
      final response = await http
          .get(
            Uri.parse('$baseUrl/auth/social-accounts/public?provider=$cleanProvider'),
            headers: _buildHeaders(withAuth: false),
          )
          .timeout(const Duration(seconds: 8));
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
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/social-login'),
            headers: _buildHeaders(withAuth: false),
            body: jsonEncode({
              'provider': provider.trim().toLowerCase(),
              'provider_email': providerEmail.trim().toLowerCase(),
              if (providerId != null) 'provider_id': providerId,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        final payload = _extractData(data);
        final token = (payload is Map ? payload['token'] : data['token'])?.toString() ?? '';
        final user = payload is Map ? (payload['user'] ?? data['user']) : data['user'];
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
        'message': _extractErrorMessage(data, 'Login SSO belum tersedia / akun belum ditautkan.'),
      };
    } catch (e) {
      debugPrint('ApiService.socialLogin error: $e');
      return {'success': false, 'message': 'Tidak dapat terhubung ke server SSO: $e'};
    }
  }

  // ==========================================
  // 3. SAVINGS (SIMPANAN)
  // ==========================================
  Future<List<Map<String, dynamic>>> getJenisSimpanan() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/jenis-simpanan'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));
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
      final response = await http
          .get(
            Uri.parse('$baseUrl/transaksi-simpanan/saya?per_page=200'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));

      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final rows = _extractList(body);
        int pokok = 0;
        int wajib = 0;
        int sukarela = 0;

        for (final row in rows) {
          final status = (row['status'] ?? '').toString().toLowerCase().trim();
          if (status != 'diterima' && status != 'confirmed' && status != 'terverifikasi') {
            continue;
          }
          final rawNominal = row['nominal'] ?? row['amount'] ?? 0;
          final nominal = rawNominal is int
              ? rawNominal
              : (double.tryParse(rawNominal.toString()) ?? 0).toInt();
          final jenisTx = (row['jenis_transaksi'] ?? 'setor').toString().toLowerCase().trim();
          final signed = jenisTx == 'tarik' ? -nominal : nominal;

          final simpanan = row['simpanan'] is Map ? row['simpanan'] as Map : null;
          final jenisSimp = (simpanan?['jenis_simpanan'] ??
              simpanan?['jenisSimpanan'] ??
              row['jenis_simpanan'] ??
              row['jenisSimpanan']) as Map?;
          final kode = (jenisSimp?['kode'] ?? jenisSimp?['nama'] ?? row['tipe'] ?? '')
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
      final response = await http
          .get(
            Uri.parse('$baseUrl/transaksi-simpanan/saya?per_page=100'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));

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
        'catatan': notes ?? 'Setoran simpanan melalui aplikasi mobile Migrant Care',
      };
      if (memberId != null && int.tryParse(memberId) != null) {
        payload['id_anggota'] = int.parse(memberId);
      }
      if (proofImageUrl != null && proofImageUrl.trim().isNotEmpty) {
        payload['bukti_pembayaran'] = proofImageUrl.trim();
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/transaksi-simpanan'),
            headers: _buildHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Setoran berhasil dikirim ke pengurus.')
            : _extractErrorMessage(data, 'Setoran gagal dikirim.'),
        'data': _extractData(data),
      };
    } catch (e) {
      debugPrint('ApiService.submitDeposit error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 4. LOANS (PINJAMAN & ANGSURAN)
  // ==========================================
  Future<List<Map<String, dynamic>>> getLoanTypes() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/jenis-pinjaman?per_page=50'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));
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
      final uri = Uri.parse('$baseUrl/pinjaman').replace(queryParameters: queryParams);

      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final rawList = _extractList(body);
        final detailedList = await Future.wait(
          rawList.map((raw) async {
            final loanId = raw['id_pinjaman']?.toString();
            final status = (raw['status'] ?? '').toString().toLowerCase();
            final hasNestedInstallments = raw['periode'] is List &&
                (raw['periode'] as List).any(
                  (p) => p is Map && p['angsuran'] is List && (p['angsuran'] as List).isNotEmpty,
                );
            if (!hasNestedInstallments &&
                loanId != null &&
                (status == 'aktif' || status == 'lunas' || status == 'macet')) {
              try {
                final detailRes = await http
                    .get(Uri.parse('$baseUrl/pinjaman/$loanId'), headers: _buildHeaders())
                    .timeout(const Duration(seconds: 8));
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
          resolvedTypeId = int.tryParse(
                (firstActive['id_jenis_pinjaman'] ?? firstActive['id'] ?? '1').toString(),
              ) ??
              1;
        } else {
          resolvedTypeId = 1;
        }
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/pinjaman/storeDariAnggota'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'id_jenis_pinjaman': resolvedTypeId,
              'skema_pembayaran': skemaPembayaran,
              'jumlah_pokok_pengajuan': principalAmount,
              'tenor_bulan_diajukan': tenorMonths,
              'tujuan': purpose,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Pengajuan pinjaman berhasil dikirim.')
            : _extractErrorMessage(data, 'Pengajuan pinjaman ditolak.'),
        'data': _extractData(data),
      };
    } catch (e) {
      debugPrint('ApiService.applyLoan error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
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

      final response = await http
          .post(
            Uri.parse('$baseUrl/pembayaran-pinjaman'),
            headers: _buildHeaders(),
            body: jsonEncode(bodyPayload),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Bukti pembayaran angsuran terkirim.')
            : _extractErrorMessage(data, 'Pembayaran angsuran gagal diproses.'),
        'data': _extractData(data),
      };
    } catch (e) {
      debugPrint('ApiService.submitPayment error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 5. SAHABAT AI
  // ==========================================
  Future<Map<String, dynamic>> sendAiChat(String message, {String? style}) async {
    try {
      final bodyMap = <String, dynamic>{'message': message};
      if (style != null && style.isNotEmpty) {
        bodyMap['style'] = style;
      }
      final response = await http
          .post(
            Uri.parse('$baseUrl/ai/chat'),
            headers: _buildHeaders(),
            body: jsonEncode(bodyMap),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'message': data['message'] ?? 'Respon AI berhasil diterima.',
          'source': data['source'] ?? 'gemini',
        };
      }
    } catch (e) {
      debugPrint('ApiService.sendAiChat error: $e');
    }
    return {
      'success': false,
      'message': 'Gagal menghubungi asisten AI.',
    };
  }

  Future<Map<String, dynamic>?> analyzeBusinessAi({
    required String businessName,
    required String sector,
    required int capitalAmount,
    int tenorMonths = 3,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/ai/analyze-business'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'businessName': businessName,
              'sector': sector,
              'capitalAmount': capitalAmount,
              'tenorMonths': tenorMonths,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeJson(response.body);
      if (_isOk(response, data) && data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
    } catch (e) {
      debugPrint('ApiService.analyzeBusinessAi error: $e');
    }
    return null;
  }

  // ==========================================
  // 6. NOTIFIKASI & SIARAN PENGUMUMAN
  // ==========================================
  Future<List<Map<String, dynamic>>> getNotifications() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/notifications'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));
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
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/notifications'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'title': title,
              'body': body,
              'category': category,
              'icon': icon,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Notifikasi berhasil disiarkan.')
            : _extractErrorMessage(data, 'Fitur broadcast belum tersedia di backend.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postBroadcastNotification error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteBroadcastNotification(String id) async {
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/admin/notifications/$id'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));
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
  Future<Map<String, dynamic>> uploadCmsImage(
    String base64OrUrl, {
    String folder = 'gallery',
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/cms/admin/upload-image'),
            headers: _buildHeaders(),
            body: jsonEncode({'image_base64': base64OrUrl, 'folder': folder}),
          )
          .timeout(const Duration(seconds: 20));

      final data = _decodeJson(response.body);
      if (_isOk(response, data)) {
        return {
          'success': true,
          'url': data['url'] ?? (data['data'] is Map ? data['data']['url'] : null),
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(data, 'Gagal mengunggah gambar.'),
      };
    } catch (e) {
      debugPrint('ApiService.uploadCmsImage error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> postCmsGallery({
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/cms/admin/gallery'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'title': title,
              'category': category,
              'date': date,
              'location': location ?? 'Indramayu',
              'image_url': imageUrl,
              'description': description ?? '',
              'is_featured': isFeatured,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Berita kegiatan berhasil dipublikasikan.')
            : _extractErrorMessage(data, 'Gagal mempublikasikan galeri.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsGallery error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteCmsGallery(String id) async {
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/cms/admin/gallery/$id'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Berita/galeri berhasil dihapus.')
            : _extractErrorMessage(data, 'Gagal menghapus galeri.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsGallery error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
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
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/cms/admin/services'),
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
          .timeout(const Duration(seconds: 12));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Layanan website berhasil disimpan.')
            : _extractErrorMessage(data, 'Gagal menyimpan layanan CMS.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsService error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteCmsService(String id) async {
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/cms/admin/services/$id'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Layanan berhasil dihapus.')
            : _extractErrorMessage(data, 'Gagal menghapus layanan CMS.'),
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsService error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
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
    if (!hasToken) return {'success': false, 'message': 'Sesi Anda belum login.'};
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/cms/admin/hero'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'badge': badge,
              'title_line1': titleLine1,
              'title_highlight': titleHighlight,
              'title_line2': titleLine2,
              'description': description,
              'cta_text': ctaText,
              'image_url': imageUrl,
              'member_count_badge': memberCountBadge ?? '500+ Anggota Aktif',
              'tagline_badge': taglineBadge ?? 'Berizin Kemenkop UKM',
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Hero banner website berhasil diperbarui.')
            : _extractErrorMessage(data, 'Gagal memperbarui hero banner.'),
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.updateCmsHero error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 8. OPERASIONAL PENGURUS & KETUA (PORTAL EKSEKUTIF)
  // ==========================================
  Future<Map<String, dynamic>> getFinancialOverview() async {
    if (!hasToken) return {};
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/keuangan/overview'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));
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
      final queryParams = <String, String>{'per_page': '200'};
      if (status != null && status.isNotEmpty) queryParams['status'] = status;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      final uri = Uri.parse('$baseUrl/anggota').replace(queryParameters: queryParams);
      final response = await http.get(uri, headers: _buildHeaders()).timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getAdminMembers error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> verifyMemberAccount(String memberId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/anggota/verifikasiAnggota'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'id_anggota': int.tryParse(memberId) ?? memberId,
              'status': 'APPROVED',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Anggota berhasil diverifikasi.')
            : _extractErrorMessage(data, 'Verifikasi gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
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
      final response = await http
          .post(
            Uri.parse('$baseUrl/anggota/$memberId/terima-dan-aktifkan'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'nominal': amount,
              'metode_pembayaran': _normalizePaymentMethod(source),
              'catatan': notes ?? 'Konfirmasi Aktivasi/Simpanan Pokok via Mobile Pengurus',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Simpanan Pokok berhasil dikonfirmasi.')
            : _extractErrorMessage(data, 'Konfirmasi Simpanan Pokok gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteMember(
    String memberId, {
    String source = 'BANK',
    String? reason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/anggota/$memberId'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'source': source,
              'alasan': reason ?? 'Anggota mengundurkan diri / dikeluarkan oleh pengurus',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Anggota berhasil dikeluarkan.')
            : _extractErrorMessage(data, 'Gagal memproses anggota keluar.'),
        'data': data['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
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
      final response = await http
          .put(
            Uri.parse('$baseUrl/transaksi-simpanan/$savingId'),
            headers: _buildHeaders(),
            body: jsonEncode({
              if (amount != null) 'nominal': amount,
              if (source != null) 'metode_pembayaran': _normalizePaymentMethod(source),
              if (notes != null) 'catatan': notes,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Simpanan berhasil diperbarui.')
            : _extractErrorMessage(data, 'Gagal memperbarui simpanan.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteAdminSaving(String savingId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/transaksi-simpanan/$savingId'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Simpanan berhasil dihapus.')
            : _extractErrorMessage(data, 'Gagal menghapus simpanan.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> extendLoan(String loanId, {String? notes}) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/periode-pinjaman'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'id_pinjaman': int.tryParse(loanId) ?? loanId,
              if (notes != null) 'catatan': notes,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Periode pinjaman diperpanjang.')
            : _extractErrorMessage(data, 'Gagal memperpanjang pinjaman.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>?> getShuReport() async {
    if (!hasToken) return null;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/reports/shu/members'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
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
      final uri = Uri.parse('$baseUrl/hasil-shu-penerima').replace(queryParameters: qp);
      final response = await http.get(uri, headers: _buildHeaders()).timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        final records = _extractList(body);
        double totalShu = 0;
        for (final r in records) {
          totalShu += double.tryParse((r['total_shu_diterima'] ?? r['jumlah_shu'] ?? 0).toString()) ?? 0;
        }
        return {
          'total_shu': totalShu.round(),
          'records': records,
        };
      }
    } catch (e) {
      debugPrint('ApiService.getMyShu error: $e');
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getAdminSavings({String? type}) async {
    if (!hasToken) return [];
    try {
      final qp = <String, String>{'per_page': '200'};
      if (type != null && type.isNotEmpty) qp['kode'] = type;
      final uri = Uri.parse('$baseUrl/transaksi-simpanan').replace(queryParameters: qp);
      final response = await http.get(uri, headers: _buildHeaders()).timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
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
      final response = await http
          .put(
            Uri.parse('$baseUrl/transaksi-simpanan/$savingId'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'status': isApproved ? 'diterima' : 'ditolak',
              if (rejectionReason != null && rejectionReason.isNotEmpty) 'catatan': rejectionReason,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Verifikasi simpanan berhasil.')
            : _extractErrorMessage(data, 'Verifikasi simpanan gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminLoans({String? status}) async {
    if (!hasToken) return [];
    try {
      final qp = <String, String>{'per_page': '100'};
      if (status != null && status.isNotEmpty) qp['status'] = status;
      final uri = Uri.parse('$baseUrl/pinjaman').replace(queryParameters: qp);
      final response = await http.get(uri, headers: _buildHeaders()).timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getAdminLoans error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> verifyLoanByBendahara(String loanId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .patch(Uri.parse('$baseUrl/pinjaman/$loanId/setujui'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Pinjaman berhasil disetujui tahap 1.')
            : _extractErrorMessage(data, 'Persetujuan gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> approveLoanByKetua(
    String loanId, {
    required String decision,
    String? rejectionReason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final endpoint = decision.toUpperCase() == 'REJECT'
          ? '$baseUrl/pinjaman/$loanId/tolak'
          : '$baseUrl/pinjaman/$loanId/setujui';
      final response = await http
          .patch(
            Uri.parse(endpoint),
            headers: _buildHeaders(),
            body: jsonEncode({
              if (rejectionReason != null && rejectionReason.isNotEmpty) 'alasan': rejectionReason,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Keputusan persetujuan pinjaman berhasil disimpan.')
            : _extractErrorMessage(data, 'Gagal memproses keputusan pinjaman.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> disburseApprovedLoan(String loanId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/pencairan-pinjaman'),
            headers: _buildHeaders(),
            body: jsonEncode({'id_pinjaman': int.tryParse(loanId) ?? loanId}),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Dana pinjaman berhasil dicairkan.')
            : _extractErrorMessage(data, 'Pencairan pinjaman gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminPayments() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/pembayaran-pinjaman?per_page=100'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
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
      final response = await http
          .put(
            Uri.parse('$baseUrl/pembayaran-pinjaman/$paymentId'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'status': isApproved ? 'diterima' : 'ditolak',
              if (rejectionReason != null && rejectionReason.isNotEmpty) 'catatan': rejectionReason,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Pembayaran angsuran berhasil diverifikasi.')
            : _extractErrorMessage(data, 'Verifikasi pembayaran gagal.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getCashTransactions() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/transaksi-keuangan?per_page=100'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getCashTransactions error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> postCashTransaction({
    required String type,
    required String category,
    required int amount,
    required String description,
    String source = 'BANK',
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/transaksi-keuangan'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'arah_transaksi': type.toUpperCase() == 'OUT' ? 'keluar' : 'masuk',
              'kategori': category,
              'nominal': amount,
              'keterangan': description,
              'metode': source,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Transaksi kas berhasil dicatat.')
            : _extractErrorMessage(data, 'Gagal mencatat transaksi kas.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getInventoryItems() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/inventaris-aset?per_page=100'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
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
    required String condition,
    String? location,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
      final response = await http
          .post(
            Uri.parse('$baseUrl/inventaris-aset'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'nama_aset': name,
              'kategori': category,
              'jumlah': quantity,
              'harga_perolehan': unitValue * quantity,
              'kondisi': condition.toLowerCase(),
              'tanggal_perolehan': dateStr,
              'lokasi': location ?? 'Kantor Pusat Koperasi Indramayu',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(response.body);
      final ok = _isOk(response, data);
      return {
        'success': ok,
        'message': ok
            ? (data['message'] ?? 'Aset inventaris berhasil ditambahkan.')
            : _extractErrorMessage(data, 'Gagal menambahkan aset.'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminOfficers() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/pengguna?per_page=100'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getAdminOfficers error: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/log-audit?per_page=100'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      final body = _decodeJson(response.body);
      if (_isOk(response, body)) {
        return _extractList(body);
      }
    } catch (e) {
      debugPrint('ApiService.getAuditLogs error: $e');
    }
    return [];
  }
}
