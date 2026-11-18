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
    // Jika dijalankan di browser (Flutter Web), gunakan origin saat ini (misal via ngrok/tunnel/IP LAN)
    if (kIsWeb) {
      final origin = Uri.base.origin;
      // Jika origin bukan null atau kosong, sambungkan ke backend di origin yang sama
      if (origin.isNotEmpty && !origin.startsWith('null')) {
        return '$origin/api';
      }
    }
    // Jika dijalankan di HP Android / iOS fisik, gunakan IP LAN laptop (192.168.1.4)
    // agar koneksi stabil baik via Wi-Fi maupun USB tanpa ketergantungan adb reverse
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://192.168.1.4:8000/api';
    }
    // Default Desktop (Windows/macOS/Linux)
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
    if (withAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  // ==========================================
  // 1. CMS PUBLIC CONTENT
  // ==========================================
  Future<CmsPublicData?> getPublicCms() async {
    if (isOfflineMode) return null;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/public/cms'),
            headers: _buildHeaders(withAuth: false),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return CmsPublicData.fromJson(data['data']);
        }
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
      final body = <String, dynamic>{
        'fullName': fullName,
        'nik': nik,
        'phone': phone,
        'address': address,
        'occupation': occupation,
        'birthDate': birthDate,
        'birthPlace': birthPlace,
        'gender': gender,
        'password': password,
      };
      if (email != null && email.trim().isNotEmpty) {
        body['email'] = email.trim();
      }

      if (username != null && username.trim().isNotEmpty) {
        body['username'] = username.trim();
      }
      if (ktpImage != null && ktpImage.trim().isNotEmpty) {
        body['ktpImage'] = ktpImage.trim();
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: _buildHeaders(withAuth: false),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message': data['message'] ?? 'Pendaftaran berhasil dikirim.',
          'data': data['data'],
        };
      } else {
        String errorMsg = data['message'] ?? 'Pendaftaran gagal. Periksa kembali kelengkapan data.';
        if (data['errors'] != null && data['errors'] is Map) {
          final errMap = data['errors'] as Map<String, dynamic>;
          final errLines = errMap.values.map((v) => v is List ? v.join(', ') : v.toString()).toList();
          if (errLines.isNotEmpty) {
            errorMsg = '$errorMsg\n• ${errLines.join('\n• ')}';
          }
        }
        return {
          'success': false,
          'message': errorMsg,
          'errors': data['errors'],
        };
      }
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

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        if (data['token'] != null) {
          setToken(data['token'].toString());
        }
        return data;
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Gagal masuk akun. Periksa username dan password.',
        };
      }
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

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['user'];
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
      await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: _buildHeaders(),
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
      final body = <String, dynamic>{
        'name': name,
      };
      if (phone != null) body['phone'] = phone;
      if (email != null) body['email'] = email;
      if (address != null) body['address'] = address;
      if (avatarUrl != null && avatarUrl.isNotEmpty) body['avatar_url'] = avatarUrl;

      final response = await http
          .put(
            Uri.parse('$baseUrl/auth/profile'),
            headers: _buildHeaders(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'] == true,
        'message': data['message'] ?? 'Profil berhasil diperbarui.',
        'user': data['user'],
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
          .post(
            Uri.parse('$baseUrl/auth/change-password'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'current_password': currentPassword,
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'] == true,
        'message': data['message'] ?? 'Kata sandi berhasil diperbarui.',
      };
    } catch (e) {
      debugPrint('ApiService.changePassword error: $e');
      return {'success': false, 'message': 'Gagal mengubah kata sandi: $e'};
    }
  }

  // ==========================================
  // 2B. SSO & SOCIAL ACCOUNT LINKING (DATABASE)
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
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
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
              if (userEmail != null && userEmail.isNotEmpty)
                'user_email': userEmail,
              if (userRole != null && userRole.isNotEmpty)
                'user_role': userRole,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      final newToken = data['token']?.toString() ?? '';
      if (newToken.isNotEmpty) {
        setToken(newToken);
      }
      return {
        'success': (response.statusCode == 200 || response.statusCode == 201) &&
            data['success'] == true,
        'message': data['message'] ?? 'Akun SSO berhasil ditautkan ke database.',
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
      if (userEmail != null && userEmail.isNotEmpty) {
        queryParams['user_email'] = userEmail;
      }
      if (userRole != null && userRole.isNotEmpty) {
        queryParams['user_role'] = userRole;
      }
      final uri = Uri.parse('$baseUrl/auth/social-accounts/$cleanProvider')
          .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

      final response = await http
          .delete(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'] == true,
        'message': data['message'] ?? 'Tautan akun berhasil diputuskan.',
        'social_accounts': data['social_accounts'],
      };
    } catch (e) {
      debugPrint('ApiService.unlinkSocialAccount error: $e');
      return {
        'success': false,
        'message': 'Gagal memutuskan tautan di server: $e',
      };
    }
  }

  Future<List<Map<String, dynamic>>> getPublicLinkedSocialAccounts(
    String provider,
  ) async {
    try {
      final cleanProvider = provider.trim().toLowerCase();
      final response = await http
          .get(
            Uri.parse(
              '$baseUrl/auth/social-accounts/public?provider=$cleanProvider',
            ),
            headers: _buildHeaders(withAuth: false),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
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

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        final token = data['token']?.toString() ?? '';
        if (token.isNotEmpty) {
          setToken(token);
        }
        return {
          'success': true,
          'token': token,
          'user': data['user'],
          'message': data['message'] ?? 'Login SSO berhasil.',
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Akun SSO belum ditautkan di database.',
      };
    } catch (e) {
      debugPrint('ApiService.socialLogin error: $e');
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server SSO: $e',
      };
    }
  }

  // ==========================================
  // 3. SAVINGS (SIMPANAN)
  // ==========================================
  Future<Map<String, dynamic>?> getSavingsSummary(String memberId) async {
    if (!hasToken) return null;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/members/$memberId/savings-summary'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      debugPrint('ApiService.getSavingsSummary error: $e');
    }
    return null;
  }

  Future<List<SavingsTransaction>> getSavings({String? memberId}) async {
    if (!hasToken) return [];
    try {
      final uri = memberId != null
          ? Uri.parse('$baseUrl/savings?member_id=$memberId')
          : Uri.parse('$baseUrl/savings');

      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          final list = data['data'] as List;
          return list
              .map((item) => SavingsTransaction.fromJson(item as Map<String, dynamic>))
              .toList();
        }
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
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/savings/deposit'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'type': type,
              'amount': amount,
              'payment_method': paymentMethod,
              'proof_image_url': proofImageUrl ??
                  'https://images.unsplash.com/photo-1554415707-9e49017a1430?w=400',
              'notes': notes ?? 'Setoran simpanan melalui aplikasi mobile Migrant Care',
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Setoran berhasil dikirim.',
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.submitDeposit error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 4. LOANS (PINJAMAN & ANGSURAN)
  // ==========================================
  Future<List<LoanRecord>> getLoans({String? memberId}) async {
    if (!hasToken) return [];
    try {
      final uri = memberId != null
          ? Uri.parse('$baseUrl/loans?member_id=$memberId')
          : Uri.parse('$baseUrl/loans');

      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          final list = data['data'] as List;
          return list
              .map((item) => LoanRecord.fromJson(item as Map<String, dynamic>))
              .toList();
        }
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
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/loans'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'member_id': memberId,
              'principal_amount': principalAmount,
              'tenor_months': tenorMonths,
              'purpose': purpose,
              'fund_source': fundSource ?? 'BANK',
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Pengajuan pinjaman berhasil dikirim.',
        'data': data['data'],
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
    String? proofImageUrl,
    String? notes,
  }) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/loans/$loanId/payments'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'amount': amount,
              'method': method,
              if (monthNumber != null) 'month_number': monthNumber,
              'proof_image_url': proofImageUrl ??
                  'https://images.unsplash.com/photo-1554415707-9e49017a1430?w=400',
              'notes': notes ?? 'Pembayaran angsuran via Mobile Migrant Care',
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Bukti pembayaran angsuran terkirim.',
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.submitPayment error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 5. SAHABAT AI (GOOGLE GEMINI LLM)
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

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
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

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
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
          .get(
            Uri.parse('$baseUrl/notifications'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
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

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Notifikasi berhasil disiarkan.',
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
      final response = await http
          .delete(
            Uri.parse('$baseUrl/admin/notifications/$id'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Notifikasi berhasil dihapus.',
      };
    } catch (e) {
      debugPrint('ApiService.deleteBroadcastNotification error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // 7. MANAJEMEN CMS WEBSITE (KHUSUS PENGURUS)
  // ==========================================
  Future<Map<String, dynamic>> uploadCmsImage(String base64OrUrl, {String folder = 'gallery'}) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/cms/upload-image'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'image_base64': base64OrUrl,
              'folder': folder,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'url': data['url'] ?? data['data']?['url'],
        };
      }
      return {'success': false, 'message': data['message'] ?? 'Gagal mengunggah gambar.'};
    } catch (e) {
      debugPrint('ApiService.uploadCmsImage error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // Publikasi Kabar & Berita Koperasi / Galeri Kegiatan
  Future<Map<String, dynamic>> postCmsGallery({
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
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/cms/gallery'),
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

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Berita kegiatan berhasil dipublikasikan.',
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsGallery error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteCmsGallery(String id) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/admin/cms/gallery/$id'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Berita/galeri berhasil dihapus.',
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsGallery error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // Kelola Layanan CMS Website
  Future<Map<String, dynamic>> postCmsService({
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
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/cms/services'),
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

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Layanan website berhasil disimpan.',
        'data': data['data'],
      };
    } catch (e) {
      debugPrint('ApiService.postCmsService error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteCmsService(String id) async {
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/admin/cms/services/$id'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Layanan berhasil dihapus.',
      };
    } catch (e) {
      debugPrint('ApiService.deleteCmsService error: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // Kelola Hero Section & Pengumuman Utama Landing Page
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
    if (!hasToken) {
      return {'success': false, 'message': 'Sesi Anda belum login.'};
    }
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/admin/cms/hero'),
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

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Hero banner website berhasil diperbarui.',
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

  // A. Ikhtisar Keuangan Koperasi (Dashboard Eksekutif)
  Future<Map<String, dynamic>> getFinancialOverview() async {
    if (!hasToken) return {};
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/financial-overview'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (e) {
      debugPrint('ApiService.getFinancialOverview error: $e');
    }
    return {};
  }

  // B. Manajemen Anggota (Daftar, Verifikasi KTP, Pelunasan Simpanan Pokok)
  Future<List<Map<String, dynamic>>> getAdminMembers({
    String? status,
    String? search,
  }) async {
    if (!hasToken) return [];
    try {
      final queryParams = <String, String>{};
      if (status != null && status.isNotEmpty) queryParams['status'] = status;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      final uri = Uri.parse('$baseUrl/members')
          .replace(queryParameters: queryParams.isEmpty ? null : queryParams);
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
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
            Uri.parse('$baseUrl/members/$memberId/verify'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Anggota berhasil diverifikasi.',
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
            Uri.parse('$baseUrl/members/$memberId/simpanan-pokok'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'amount': amount,
              'source': source,
              'notes': notes ?? 'Konfirmasi Aktivasi/Simpanan Pokok via Mobile Pengurus',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Simpanan Pokok berhasil dikonfirmasi.',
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
            Uri.parse('$baseUrl/members/$memberId'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'source': source,
              'reason': reason ?? 'Anggota mengundurkan diri / dikeluarkan oleh pengurus',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Anggota berhasil dikeluarkan.',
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
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/savings'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'member_id': memberId,
              'type': type,
              'amount': amount,
              'source': source,
              if (notes != null && notes.isNotEmpty) 'notes': notes,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Simpanan berhasil dicatat.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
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
            Uri.parse('$baseUrl/savings/$savingId'),
            headers: _buildHeaders(),
            body: jsonEncode({
              if (type != null) 'type': type,
              if (amount != null) 'amount': amount,
              if (source != null) 'source': source,
              if (notes != null) 'notes': notes,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Simpanan berhasil diperbarui.',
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
            Uri.parse('$baseUrl/savings/$savingId'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Simpanan berhasil dihapus.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> extendLoan(String loanId, {String? notes}) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/loans/$loanId/extend'),
            headers: _buildHeaders(),
            body: jsonEncode({if (notes != null) 'notes': notes}),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Periode pinjaman diperpanjang (+Rp30rb admin masuk SHU).',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>?> getShuReport() async {
    if (!hasToken) return null;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/shu'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (e) {
      debugPrint('ApiService.getShuReport error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getMyShu() async {
    if (!hasToken) return null;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/shu/me'), headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (e) {
      debugPrint('ApiService.getMyShu error: $e');
    }
    return null;
  }

  // C. Manajemen Simpanan Anggota (Daftar & Verifikasi Setoran)
  Future<List<Map<String, dynamic>>> getAdminSavings({String? type}) async {
    if (!hasToken) return [];
    try {
      final uri = Uri.parse(
        type != null && type.isNotEmpty
            ? '$baseUrl/savings?type=$type'
            : '$baseUrl/savings',
      );
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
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
          .patch(
            Uri.parse('$baseUrl/savings/$savingId/verify'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'isApproved': isApproved,
              if (rejectionReason != null) 'rejectionReason': rejectionReason,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Verifikasi simpanan berhasil.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  // D. Manajemen Pinjaman & Angsuran (Verifikasi Bendahara, Approval Ketua, Pencairan)
  Future<List<Map<String, dynamic>>> getAdminLoans({String? status}) async {
    if (!hasToken) return [];
    try {
      final uri = Uri.parse(
        status != null && status.isNotEmpty
            ? '$baseUrl/loans?status=$status'
            : '$baseUrl/loans',
      );
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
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
          .patch(
            Uri.parse('$baseUrl/loans/$loanId/verify'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Pinjaman berhasil diverifikasi.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> approveLoanByKetua(
    String loanId, {
    required String decision, // 'APPROVE' or 'REJECT'
    String? rejectionReason,
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/loans/$loanId/approve'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'decision': decision,
              if (rejectionReason != null) 'rejectionReason': rejectionReason,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Keputusan persetujuan pinjaman berhasil disimpan.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> disburseApprovedLoan(String loanId) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/loans/$loanId/disburse'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Dana pinjaman berhasil dicairkan.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminPayments() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/payments'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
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
          .patch(
            Uri.parse('$baseUrl/payments/$paymentId/verify'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'isApproved': isApproved,
              if (rejectionReason != null) 'rejectionReason': rejectionReason,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ?? 'Pembayaran angsuran berhasil diverifikasi.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  // E. Buku Kas & Inventaris Koperasi
  Future<List<Map<String, dynamic>>> getCashTransactions() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/cash'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('ApiService.getCashTransactions error: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> postCashTransaction({
    required String type, // 'IN' or 'OUT'
    required String category,
    required int amount,
    required String description,
    String source = 'BANK',
  }) async {
    if (!hasToken) return {'success': false, 'message': 'Belum login.'};
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/cash'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'type': type,
              'category': category,
              'amount': amount,
              'description': description,
              'source': source,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Transaksi kas berhasil dicatat.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getInventoryItems() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/inventory'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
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
            Uri.parse('$baseUrl/inventory'),
            headers: _buildHeaders(),
            body: jsonEncode({
              'name': name,
              'category': category,
              'quantity': quantity,
              'unitValue': unitValue,
              'condition': condition,
              'acquisitionDate': dateStr,
              'location': location ?? 'Kantor Pusat Koperasi Indramayu',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 || response.statusCode == 201,
        'message': data['message'] ?? 'Aset inventaris berhasil ditambahkan.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal: $e'};
    }
  }

  // F. Manajemen Pengurus & Audit Trail Transparansi
  Future<List<Map<String, dynamic>>> getAdminOfficers() async {
    if (!hasToken) return [];
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/officers'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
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
          .get(
            Uri.parse('$baseUrl/audit-logs'),
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('ApiService.getAuditLogs error: $e');
    }
    return [];
  }
}
