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
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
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
  // 2. AUTHENTICATION
  // ==========================================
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
}
