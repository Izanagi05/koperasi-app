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

  String get baseUrl {
    const customUrl = String.fromEnvironment('API_URL');
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    // Domain Ngrok Statis Permanen
    return 'https://polymorphistic-ferdinand-nitty.ngrok-free.dev/api';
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
    required String email,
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
        'email': email,
        'phone': phone,
        'address': address,
        'occupation': occupation,
        'birthDate': birthDate,
        'birthPlace': birthPlace,
        'gender': gender,
        'password': password,
      };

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
    if (!hasToken) return null;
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
}
