import 'dart:async';
import 'package:flutter/material.dart';
import '../models/member_model.dart';
import '../models/loan_model.dart';
import '../models/savings_model.dart';
import '../models/ai_analysis_model.dart';
import '../models/chat_message_model.dart';
import '../models/cms_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../services/biometric_service.dart';

enum AuthTransitionState { none, loggingIn, loggingOut }

class AppState extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isAuthenticated = false;
  bool _hasSeenSplash = false;
  bool _hasSeenOnboarding = false;
  bool _isSessionLoaded = false;
  AuthTransitionState _authTransition = AuthTransitionState.none;
  String _authTransitionName = '';
  int _currentTab = 0;

  // State Keamanan PIN 6-Digit & Biometrik / Face ID
  bool _isPinEnabled = false;
  String? _pinCode;
  bool _isPinUnlocked = true;
  bool _isBiometricEnabled = false;
  bool _isBiometricSupported = false;
  String _biometricLabel = 'Face ID / Biometrik';

  // State Peran Pengguna (Anggota vs Pengurus / Administrator)
  String _userRole = 'anggota';
  String _userAccountKey = '';
  Map<String, dynamic>? _officerData;
  Map<String, dynamic>? _currentUserRawData;
  String _lastLoginIdentifier = '';
  String _lastLoginPassword = '';
  Map<String, Map<String, dynamic>> _linkedSocialAccounts = {};

  bool _isSyncingWithApi = false;
  String? _apiSyncError;
  CmsPublicData? _cmsData;
  Timer? _calonSyncTimer;

  void _startCalonSyncPolling() {
    _calonSyncTimer?.cancel();
    _calonSyncTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!_isAuthenticated || !isCalon) {
        _stopCalonSyncPolling();
        return;
      }
      if (_isSyncingWithApi) return;
      await fetchUserDataFromApi();
    });
  }

  void _stopCalonSyncPolling() {
    _calonSyncTimer?.cancel();
    _calonSyncTimer = null;
  }

  Future<void> syncCalonStatusNow() async {
    _isSyncingWithApi = true;
    notifyListeners();
    try {
      await fetchUserDataFromApi();
    } finally {
      _isSyncingWithApi = false;
      notifyListeners();
    }
  }

  String _deriveUserAccountKey(Map<String, dynamic>? userData, [String fallback = '']) {
    if (userData != null) {
      final id = userData['id']?.toString() ?? '';
      final username = userData['username']?.toString() ??
          userData['email']?.toString() ??
          userData['role']?.toString() ??
          '';
      final raw = '${id}_$username'.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
      if (raw.isNotEmpty && raw != '_') return raw;
    }
    if (fallback.isNotEmpty) {
      return fallback.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    }
    return '';
  }

  AppState() {
    _initSessionAndBackend();
  }

  Future<void> _initSessionAndBackend() async {
    await restoreSession();
    await initBackendSync();
  }

  Future<void> restoreSession() async {
    bool shouldRefreshUser = false;
    try {
      final results = await Future.wait([
        SessionService.loadSession(),
        SessionService.hasSeenSplash(),
        SessionService.hasSeenOnboarding(),
      ]);
      final session = results[0] as Map<String, dynamic>?;
      final seenSplash = results[1] as bool;
      final seenOnboarding = results[2] as bool;

      if (session != null) {
        final token = session['token'] as String;
        _api.setToken(token);
        _isAuthenticated = true;
        _hasSeenSplash = true;
        _hasSeenOnboarding = true;

        // Kosongkan data mock awal agar tidak membocorkan ID dummy saat sesi dipulihkan
        _activeLoan = null;
        _loanHistory.clear();
        _savingsHistory.clear();

        final userData = session['user'] as Map<String, dynamic>?;
        if (userData != null) {
          _currentUserRawData = userData;
          _userRole = (userData['role'] ?? 'anggota').toString().toLowerCase();
          _officerData = userData['officer'] as Map<String, dynamic>?;
          _userAccountKey = _deriveUserAccountKey(userData);
          final memberObj = (userData['anggota'] ?? userData['member']) as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(user: userData, member: memberObj);
        }

        // Muat pengaturan PIN, Biometrik, dan Tautan Akun Sosial khusus akun yang sedang login ini
        final pinData = await SessionService.loadSecurityPin(userKey: _userAccountKey);
        _pinCode = pinData['pinCode'] as String?;
        _isPinEnabled = pinData['isEnabled'] as bool? ?? false;
        _isBiometricEnabled = await SessionService.isBiometricEnabled(userKey: _userAccountKey);
        _linkedSocialAccounts = await SessionService.loadLinkedSocialAccounts(userKey: _userAccountKey);

        // Hanya jika akun ini pernah membuat & mengaktifkan PIN, kunci saat membuka ulang aplikasi
        if (_isPinEnabled && _pinCode != null && _pinCode!.length == 6) {
          _isPinUnlocked = false;
        } else {
          _isPinUnlocked = true;
        }

        // Muat preferensi sensor saldo dan gaya bahasa AI
        final prefs = await SessionService.loadAppPreferences();
        _isBalanceSensorActive = prefs['privacyHideBalanceDefault'] as bool? ?? false;
        _aiLanguageStyle = prefs['aiLanguageStyle'] as String? ?? 'Ramah Khas Indramayu (Sampurasun)';

        shouldRefreshUser = true;
      } else {
        // Jika pengguna sudah pernah membuka / keluar aplikasi sebelumnya, lewati splash screen
        _hasSeenSplash = seenSplash || seenOnboarding;
        _hasSeenOnboarding = seenOnboarding;
      }
    } catch (e) {
      debugPrint('AppState.restoreSession error: $e');
    } finally {
      _isSessionLoaded = true;
      notifyListeners();
    }

    // Cek biometrik & sinkronisasi data user di latar belakang tanpa menahan layar awal
    BiometricService.canCheckBiometrics().then((supported) {
      _isBiometricSupported = supported;
      return BiometricService.getBiometricLabel();
    }).then((label) {
      _biometricLabel = label;
      notifyListeners();
    }).catchError((_) {});

    if (shouldRefreshUser) {
      await fetchUserDataFromApi();
    }
  }

  MemberProfile? _member = MemberProfile(
    id: 'MEM-PURNA-002',
    memberNumber: 'AGT-2024-002',
    fullName: 'Hj. Siti Masitoh',
    nik: '3212015509880002',
    category: MemberCategory.pmiPurna,
    countryOrigin: 'Eks-PMI Taiwan (2018 - 2023)',
    phone: '0856-9876-5432',
    email: 'siti.masitoh@yahoo.com',
    address: 'Desa Karanganyar Blok C No. 04',
    subdistrict: 'Kecamatan Pasekan, Indramayu',
    avatarUrl: '',
    simpananPokok: 1000000,
    simpananWajib: 650000,
    simpananSukarela: 750000,
    activeBusinessName: 'Warung Sembako & Olahan Mangga "Berkah Purna"',
    activeBusinessSector: 'Perdagangan & Kuliner Desa',
  );

  LoanRecord? _activeLoan = LoanRecord(
    id: 'LOAN-2026-088',
    loanNumber: 'PJM-PURNA-088',
    businessName: 'Warung Sembako & Olahan Mangga "Berkah Purna"',
    businessSector: 'Perdagangan & Kuliner Desa',
    principalAmount: 5000000,
    tenureMonths: 3,
    adminFee: 30000,
    monthlyInstallment: 1766666,
    remainingBalance: 3533333,
    disbursedDate: '2026-09-10',
    status: LoanStatus.active,
    installments: [
      LoanInstallment(
        monthIndex: 1,
        nominal: 1766667,
        dueDate: '2026-10-10',
        status: InstallmentStatus.paid,
        paidAt: '2026-10-09 14:30',
        receiptNumber: 'BRILINK-98127391',
      ),
      LoanInstallment(
        monthIndex: 2,
        nominal: 1766666,
        dueDate: '2026-11-10',
        status: InstallmentStatus.due,
      ),
      LoanInstallment(
        monthIndex: 3,
        nominal: 1766667,
        dueDate: '2026-12-10',
        status: InstallmentStatus.upcoming,
      ),
    ],
    aiProposalSummary: {
      'feasibilityScore': 88,
      'projectedMonthlyRevenue': 4500000,
      'projectedNetProfit': 2200000,
      'recommendation':
          'Sangat Layak Dibiayai (Margin Laba 1.25x di atas angsuran bulanan)',
      'installmentCoverageRatio': '1.25x',
    },
  );

  final List<LoanRecord> _loanHistory = [];

  final List<SavingsTransaction> _savingsHistory = [
    SavingsTransaction(
      id: 'SAV-SUK-001',
      date: '2026-10-12',
      type: SavingsType.sukarela,
      amount: 250000,
      method: PaymentChannel.agenBrilink,
      referenceNumber: 'SKR-BRILINK-0812',
      status: 'CONFIRMED',
      note: 'Tabungan hasil omset jualan keripik mangga minggu ini',
    ),
    SavingsTransaction(
      id: 'SAV-WAJ-010',
      date: '2026-10-01',
      type: SavingsType.wajib,
      amount: 50000,
      method: PaymentChannel.bankTransfer,
      referenceNumber: 'SW-OKT-2026',
      status: 'CONFIRMED',
      note: 'Iuran Wajib Rutin Bulan Oktober 2026',
    ),
    SavingsTransaction(
      id: 'SAV-POK-001',
      date: '2024-01-15',
      type: SavingsType.pokok,
      amount: 1000000,
      method: PaymentChannel.bankTransfer,
      referenceNumber: 'SP-LUNAS-002',
      status: 'CONFIRMED',
      note: 'Simpanan Pokok Anggota Awal Purna PMI (Lunas 100%)',
    ),
  ];

  final List<ChatMessage> _chatMessages = [
    ChatMessage(
      id: 'msg-1',
      sender: ChatSender.ai,
      text:
          'Sampurasun Bu Siti! Saya Sahabat AI Usaha Koperasi PMI Indramayu. Mau konsultasi rencana modal usaha baru, cek sisa angsuran, atau catat omset warung hari ini?',
      timestamp: 'Baru saja',
      quickReplies: [
        'Berapa sisa angsuran pinjaman saya?',
        'Bantu hitung modal buka ternak bebek',
        'Catat omset warung hari ini',
        'Aturan simpan pinjam koperasi',
      ],
    ),
  ];

  // Preferensi Pengguna: Sensor Saldo & Gaya Bahasa AI
  bool _isBalanceSensorActive = false;
  String _aiLanguageStyle = 'Ramah Khas Indramayu (Sampurasun)';

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get hasSeenSplash => _hasSeenSplash;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isSessionLoaded => _isSessionLoaded;
  AuthTransitionState get authTransition => _authTransition;
  String get authTransitionName => _authTransitionName;
  int get currentTab => _currentTab;

  // Role Pengurus / Anggota
  bool get isOfficer =>
      _userRole == 'ketua' ||
      _userRole == 'sekretaris' ||
      _userRole == 'bendahara' ||
      _userRole == 'pengawas' ||
      _userRole == 'admin';

  bool get isCalon =>
      _userRole == 'calon_anggota' ||
      (_member != null && _member!.isCalon);

  String get userRole => _userRole;

  @visibleForTesting
  void setUserRoleForTest(String role) {
    _userRole = role.toLowerCase();
    notifyListeners();
  }
  int? get currentUserId =>
      int.tryParse(_currentUserRawData?['id']?.toString() ?? '');
  String get userAccountKey => _userAccountKey.isNotEmpty
      ? _userAccountKey
      : (_member?.id ?? _userRole);
  Map<String, dynamic>? _myShuReport;
  Map<String, dynamic>? get officerData => _officerData;
  Map<String, dynamic>? get myShuReport => _myShuReport;
  ApiService get api => _api;

  String get officerTitle {
    switch (_userRole.toLowerCase()) {
      case 'ketua':
        return 'Ketua Koperasi';
      case 'sekretaris':
        return 'Sekretaris Koperasi';
      case 'bendahara':
        return 'Bendahara Koperasi';
      case 'pengawas':
        return 'Pengawas Koperasi';
      case 'admin':
        return 'Administrator Koperasi';
      default:
        return 'Anggota Koperasi';
    }
  }
  bool get isPinEnabled => _isPinEnabled;
  bool get hasPinSet => _pinCode != null && _pinCode!.length == 6;
  bool get isPinRequired => _isAuthenticated && _isPinEnabled && hasPinSet && !_isPinUnlocked;
  bool get isBiometricEnabled => _isBiometricEnabled;
  bool get isBiometricSupported => _isBiometricSupported;
  String get biometricLabel => _biometricLabel;
  bool get isBalanceSensorActive => _isBalanceSensorActive;
  String get aiLanguageStyle => _aiLanguageStyle;
  Map<String, Map<String, dynamic>> get linkedSocialAccounts =>
      Map.unmodifiable(_linkedSocialAccounts);
  bool isSocialLinked(String provider) =>
      _linkedSocialAccounts.containsKey(provider.trim().toLowerCase());
  Map<String, dynamic>? getSocialLinkInfo(String provider) =>
      _linkedSocialAccounts[provider.trim().toLowerCase()];
  MemberProfile? get member => _member;
  LoanRecord? get activeLoan => _activeLoan;
  List<LoanRecord> get loanHistory => List.unmodifiable(_loanHistory);
  List<SavingsTransaction> get savingsHistory => List.unmodifiable(_savingsHistory);
  List<ChatMessage> get chatMessages => List.unmodifiable(_chatMessages);
  CmsPublicData? get cmsData => _cmsData;
  bool get isSyncingWithApi => _isSyncingWithApi;
  String? get apiSyncError => _apiSyncError;

  // Setters & Actions
  void completeSplash() {
    _hasSeenSplash = true;
    SessionService.setHasSeenSplash(true);
    notifyListeners();
  }

  void completeOnboarding() {
    _hasSeenOnboarding = true;
    SessionService.setHasSeenOnboarding(true);
    notifyListeners();
  }

  void replayOnboarding() {
    _hasSeenOnboarding = false;
    notifyListeners();
  }

  void replaySplash() {
    _hasSeenSplash = false;
    notifyListeners();
  }

  void setTab(int index) {
    _currentTab = index;
    notifyListeners();
  }

  // ==========================================
  // SYNC WITH LARAVEL BACKEND API
  // ==========================================
  Future<void> initBackendSync() async {
    _isSyncingWithApi = true;
    _apiSyncError = null;
    notifyListeners();

    try {
      // 1. Ambil Konten Dinamis CMS Website untuk Beranda
      await fetchCmsContent();
    } catch (e) {
      _apiSyncError = e.toString();
      debugPrint('AppState.initBackendSync fallback: $e');
    } finally {
      _isSyncingWithApi = false;
      notifyListeners();
    }
  }

  Future<void> fetchCmsContent() async {
    try {
      final cms = await _api.getPublicCms();
      if (cms != null) {
        _cmsData = cms;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('fetchCmsContent error: $e');
    }
  }

  Future<void> fetchUserDataFromApi() async {
    try {
      final user = await _api.getMe();
      if (user != null) {
        _userRole = (user['role'] ?? _userRole).toString().toLowerCase();
        _officerData = user['officer'] as Map<String, dynamic>? ?? _officerData;
        _userAccountKey = _deriveUserAccountKey(user, _userAccountKey);
        final memberObj = (user['anggota'] ?? user['member']) as Map<String, dynamic>?;

        if (isOfficer) {
          // Untuk Pengurus (Ketua, Sekretaris, Bendahara, Pengawas):
          // Hanya muat profil identitas pengurus tanpa mencampur saldo simpanan/pinjaman anggota
          _member = MemberProfile.fromApi(
            user: user,
            member: memberObj,
          );
          _activeLoan = null;
          _loanHistory.clear();
          _savingsHistory.clear();
        } else {
          final memberId =
              (memberObj?['id_anggota'] ?? memberObj?['id'] ?? user['id'] ?? '1').toString();

          // 1. Rangkuman Simpanan Pokok, Wajib & Sukarela Realtime dari Database
          final savingsSummary = await _api.getSavingsSummary(memberId);
          _myShuReport = await _api.getMyShu(memberId: memberId);

          // 2. Perbarui Profil Anggota Realtime
          _member = MemberProfile.fromApi(
            user: user,
            member: memberObj,
            savingsSummary: savingsSummary,
          );

          // 3. Riwayat Transaksi Simpanan Realtime (Selalu sinkron sesuai akun yang login)
          final savingsList = await _api.getSavings(memberId: memberId);
          _savingsHistory.clear();
          _savingsHistory.addAll(savingsList);

          // 4. Data Pinjaman & Jadwal Angsuran Realtime (Selalu sinkron sesuai akun yang login)
          final loansList = await _api.getLoans(memberId: memberId);
          _loanHistory.clear();

          if (loansList.isNotEmpty) {
            final activeOrSubmitted = loansList.where(
              (l) => l.status == LoanStatus.active || l.status == LoanStatus.submitted || l.status == LoanStatus.approved,
            ).toList();

            if (activeOrSubmitted.isNotEmpty) {
              _activeLoan = activeOrSubmitted.first;
              _member!.activeBusinessName = _activeLoan!.businessName;
              _loanHistory.addAll(loansList.where((l) => l.id != _activeLoan?.id));
            } else {
              _activeLoan = null;
              _loanHistory.addAll(loansList);
            }
          } else {
            _activeLoan = null;
          }

          // 5. Inisialisasi Sapaan Awal Sahabat AI hanya jika belum ada chat milik akun ini
          final expectedWelcomeId = 'msg-welcome-${_member!.id}';
          if (_chatMessages.isEmpty || _chatMessages.first.id != expectedWelcomeId) {
            _chatMessages.clear();
            final loanHighlight = _activeLoan != null
                ? (_activeLoan!.hasDueInstallment
                    ? 'Pinjaman usaha **${_activeLoan!.businessName}** memiliki tagihan angsuran yang perlu diperhatikan. '
                    : 'Pinjaman usaha **${_activeLoan!.businessName}** Anda sedang aktif (sisa pokok **Rp ${_fmtRupiahInt(_activeLoan!.remainingBalance)}**). ')
                : 'Simpanan Pokok Anda saat ini **Rp ${_fmtRupiahInt(_member!.simpananPokok)}**. ';
            _chatMessages.add(
              ChatMessage(
                id: expectedWelcomeId,
                sender: ChatSender.ai,
                text:
                    'Sampurasun **${_member!.fullName}**! Saya Sahabat AI Usaha Koperasi PMI Indramayu. '
                    '$loanHighlight'
                    'Mau hitung estimasi modal usaha, cek sisa angsuran, atau catat kas warung hari ini?',
                timestamp: 'Baru saja',
                quickReplies: [
                  'Berapa sisa angsuran pinjaman saya?',
                  'Berapa total simpanan saya saat ini?',
                  'Bantu hitung modal buka ternak bebek',
                  'Aturan simpan pinjam koperasi',
                ],
              ),
            );
          }
        }

        // Sinkronisasi daftar akun sosial (Google, Apple, Facebook) langsung dari Database PostgreSQL
        final rawSocialList = user['social_accounts'];
        if (rawSocialList is List) {
          final dbMap = <String, Map<String, dynamic>>{};
          for (final item in rawSocialList) {
            if (item is Map) {
              final prov = (item['provider'] ?? '').toString().toLowerCase();
              if (prov.isNotEmpty) {
                dbMap[prov] = {
                  'provider': prov,
                  'email': item['provider_email']?.toString() ?? '',
                  'displayName': item['provider_name']?.toString() ??
                      user['name']?.toString() ??
                      '',
                  'linkedAt': item['updated_at']
                          ?.toString()
                          .replaceFirst('T', ' ')
                          .split('.')
                          .first ??
                      '',
                };
              }
            }
          }
          _linkedSocialAccounts = dbMap;
        }

        // Simpan juga update user terbaru ke session
        if (_api.token != null) {
          await SessionService.saveSession(token: _api.token!, userData: user);
        }

        // Pantau status calon anggota secara berkala jika belum aktif
        if (isCalon && _isAuthenticated) {
          if (_calonSyncTimer == null || !_calonSyncTimer!.isActive) {
            _startCalonSyncPolling();
          }
        } else {
          _stopCalonSyncPolling();
        }

        notifyListeners();
      } else if (_api.lastUnauthorized && _isAuthenticated) {
        await logout();
      }
    } catch (e) {
      debugPrint('fetchUserDataFromApi error: $e');
    }
  }

  Future<void> refreshAllData() async {
    _isSyncingWithApi = true;
    notifyListeners();
    try {
      await fetchCmsContent();
      if (_api.hasToken) {
        await fetchUserDataFromApi();
      } else {
        await initBackendSync();
      }
    } finally {
      _isSyncingWithApi = false;
      notifyListeners();
    }
  }

  Future<bool> login(String nikOrEmail, [String password = 'password123']) async {
    final startedAt = DateTime.now();
    _isSyncingWithApi = true;
    _apiSyncError = null;
    _authTransitionName = '';
    _authTransition = AuthTransitionState.loggingIn;
    notifyListeners();

    try {
      final res = await _api.login(nikOrEmail, password);
      if (res['success'] == true) {
        _isAuthenticated = true;
        _hasSeenSplash = true;
        _hasSeenOnboarding = true;
        _currentTab = 0;

        final token = _api.token ?? res['token']?.toString() ?? '';
        final userObj = res['user'] as Map<String, dynamic>?;

        // Reset state lama sebelum memuat data akun yang baru login
        _activeLoan = null;
        _loanHistory.clear();
        _savingsHistory.clear();
        _lastLoginIdentifier = nikOrEmail.trim();
        _lastLoginPassword = password;
        _currentUserRawData = userObj;

        if (userObj != null) {
          _userRole = (userObj['role'] ?? 'anggota').toString().toLowerCase();
          _officerData = userObj['officer'] as Map<String, dynamic>?;
          _userAccountKey = _deriveUserAccountKey(userObj, nikOrEmail);
          final memberObj = (userObj['anggota'] ?? userObj['member']) as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(user: userObj, member: memberObj);
          _authTransitionName =
              (_member?.fullName ?? userObj['name']?.toString() ?? '').trim();
          notifyListeners();
        } else {
          _userAccountKey = _deriveUserAccountKey(null, nikOrEmail);
        }

        // Simpan sesi permanen ke SharedPreferences agar saat buka app di device ini langsung masuk
        await SessionService.saveSession(
          token: token,
          userData: userObj,
        );

        // Simpan kredensial terenkripsi lokal untuk keperluan penautan akun sosial (Google/Apple/Facebook)
        await SessionService.saveUserCredentials(
          userKey: _userAccountKey,
          identifier: _lastLoginIdentifier,
          password: _lastLoginPassword,
          token: token,
          userData: userObj,
        );

        // Muat status PIN, Biometrik & Tautan Akun Sosial spesifik milik akun ini
        final pinData = await SessionService.loadSecurityPin(userKey: _userAccountKey);
        _pinCode = pinData['pinCode'] as String?;
        _isPinEnabled = pinData['isEnabled'] as bool? ?? false;
        _isBiometricEnabled = await SessionService.isBiometricEnabled(userKey: _userAccountKey);
        _linkedSocialAccounts = await SessionService.loadLinkedSocialAccounts(userKey: _userAccountKey);
        _isPinUnlocked = true;

        await fetchUserDataFromApi();

        // Jaga durasi minimal animasi transisi login agar terlihat halus & tidak berkedip singkat
        final elapsedMs = DateTime.now().difference(startedAt).inMilliseconds;
        if (elapsedMs < 1150) {
          await Future.delayed(Duration(milliseconds: 1150 - elapsedMs));
        }

        _isSyncingWithApi = false;
        _authTransition = AuthTransitionState.none;
        _authTransitionName = '';
        notifyListeners();
        return true;
      } else {
        _apiSyncError = res['message']?.toString();
      }
    } catch (e) {
      debugPrint('AppState.login error: $e');
      _apiSyncError = e.toString();
    }

    _isSyncingWithApi = false;
    _authTransition = AuthTransitionState.none;
    _authTransitionName = '';
    notifyListeners();
    return false;
  }

  Future<Map<String, dynamic>> registerNewMember({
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
    _isSyncingWithApi = true;
    notifyListeners();

    try {
      final res = await _api.register(
        fullName: fullName,
        nik: nik,
        email: email,
        phone: phone,
        address: address,
        occupation: occupation,
        birthDate: birthDate,
        birthPlace: birthPlace,
        gender: gender,
        password: password,
        username: username,
        ktpImage: ktpImage,
      );
      _isSyncingWithApi = false;
      notifyListeners();
      return res;
    } catch (e) {
      _isSyncingWithApi = false;
      notifyListeners();
      return {
        'success': false,
        'message': 'Terjadi kesalahan sistem: $e',
      };
    }
  }

  Future<void> logout() async {
    final startedAt = DateTime.now();
    _authTransitionName =
        (_member?.fullName ??
                _officerData?['fullName']?.toString() ??
                _officerData?['name']?.toString() ??
                _currentUserRawData?['name']?.toString() ??
                '')
            .trim();
    _authTransition = AuthTransitionState.loggingOut;
    notifyListeners();

    _stopCalonSyncPolling();
    try {
      await _api.logout();
    } catch (_) {}
    await SessionService.clearSession();

    // Jaga durasi minimal animasi keluar agar terasa tenang, aman & elegan
    final elapsedMs = DateTime.now().difference(startedAt).inMilliseconds;
    if (elapsedMs < 1050) {
      await Future.delayed(Duration(milliseconds: 1050 - elapsedMs));
    }

    _isAuthenticated = false;
    _isPinUnlocked = true;
    _pinCode = null;
    _isPinEnabled = false;
    _isBiometricEnabled = false;
    _userRole = 'anggota';
    _userAccountKey = '';
    _officerData = null;
    _currentUserRawData = null;
    _member = null;
    _activeLoan = null;
    _loanHistory.clear();
    _savingsHistory.clear();
    _linkedSocialAccounts = {};
    _currentTab = 0;
    _authTransition = AuthTransitionState.none;
    _authTransitionName = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _stopCalonSyncPolling();
    super.dispose();
  }

  // =========================================================================
  // METODE PENAUTAN AKUN SOSIAL (GOOGLE, APPLE ID, FACEBOOK) & SOCIAL LOGIN
  // TERINTEGRASI DATABASE POSTGRESQL LARAVEL (/api/auth/social-*)
  // =========================================================================
  Future<Map<String, dynamic>> linkSocialAccount({
    required String provider,
    required String socialEmail,
    String? displayName,
  }) async {
    final fallbackIdentifier = _lastLoginIdentifier.isNotEmpty
        ? _lastLoginIdentifier
        : (_officerData?['email']?.toString() ??
            _member?.email ??
            _member?.nik ??
            '');
    final fullName = _officerData?['fullName']?.toString() ??
        _officerData?['name']?.toString() ??
        _member?.fullName ??
        'Anggota Koperasi';

    final currentUserId = _currentUserRawData?['id']?.toString() ?? '';

    // 1. Simpan ke Tabel Database PostgreSQL (user_social_accounts) via API Backend
    final apiRes = await _api.linkSocialAccount(
      provider: provider,
      providerEmail: socialEmail,
      providerName: displayName ?? fullName,
      avatarUrl: _member?.avatarUrl,
      userId: currentUserId,
      userEmail: fallbackIdentifier,
      userRole: _userRole,
    );

    if (apiRes['success'] != true) {
      return {
        'success': false,
        'message': apiRes['message']?.toString() ??
            'Gagal menautkan akun ke database server.',
      };
    }

    // Jika server menerbitkan token pemulihan baru, simpan ke SessionService
    final healedToken = apiRes['token']?.toString() ?? '';
    if (healedToken.isNotEmpty) {
      await SessionService.saveSession(
        token: healedToken,
        userData: _currentUserRawData,
      );
    }

    // 2. Simpan juga ke cache lokal perangkat (SessionService) sebagai cadangan
    await SessionService.linkSocialAccount(
      userKey: userAccountKey,
      provider: provider,
      socialEmail: socialEmail,
      socialDisplayName: displayName ?? fullName,
      memberFullName: fullName,
      userRole: _userRole,
      loginIdentifier: fallbackIdentifier,
      loginPassword: _lastLoginPassword.isNotEmpty ? _lastLoginPassword : null,
      currentToken: _api.token,
      currentUserData: _currentUserRawData,
      avatarUrl: _member?.avatarUrl,
    );

    _linkedSocialAccounts = await SessionService.loadLinkedSocialAccounts(
      userKey: userAccountKey,
    );
    await fetchUserDataFromApi();
    notifyListeners();
    return {
      'success': true,
      'message': apiRes['message']?.toString() ??
          'Akun berhasil ditautkan ke database Koperasi.',
    };
  }

  Future<void> unlinkSocialAccount(String provider) async {
    final currentUserId = _currentUserRawData?['id']?.toString() ?? '';
    final fallbackIdentifier = _lastLoginIdentifier.isNotEmpty
        ? _lastLoginIdentifier
        : (_officerData?['email']?.toString() ??
            _member?.email ??
            _member?.nik ??
            '');

    // 1. Hapus dari tabel user_social_accounts di Database PostgreSQL
    await _api.unlinkSocialAccount(
      provider,
      userId: currentUserId,
      userEmail: fallbackIdentifier,
      userRole: _userRole,
    );

    // 2. Hapus dari cache lokal perangkat
    await SessionService.unlinkSocialAccount(
      userKey: userAccountKey,
      provider: provider,
    );
    _linkedSocialAccounts.remove(provider.trim().toLowerCase());
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> getRegisteredSocialAccounts(
    String provider,
  ) async {
    // Ambil daftar akun yang tertaut langsung dari Database PostgreSQL Server
    final dbAccounts = await _api.getPublicLinkedSocialAccounts(provider);
    final localAccounts = await SessionService.getRegisteredAccountsForProvider(
      provider,
    );

    final merged = <String, Map<String, dynamic>>{};
    for (final item in dbAccounts) {
      final email = (item['email'] ?? '').toString().toLowerCase();
      if (email.isNotEmpty) {
        merged[email] = item;
      }
    }
    for (final item in localAccounts) {
      final email = (item['email'] ?? '').toString().toLowerCase();
      if (email.isNotEmpty && !merged.containsKey(email)) {
        merged[email] = item;
      }
    }
    return merged.values.toList();
  }

  Future<Map<String, dynamic>> loginWithSocialAccount({
    required String provider,
    required String socialEmail,
  }) async {
    final startedAt = DateTime.now();
    _isSyncingWithApi = true;
    _authTransitionName = '';
    _authTransition = AuthTransitionState.loggingIn;
    notifyListeners();

    try {
      // 1. Utamakan Otentikasi SSO Langsung ke Database PostgreSQL (/api/auth/social-login)
      final ssoRes = await _api.socialLogin(
        provider: provider,
        providerEmail: socialEmail,
      );

      if (ssoRes['success'] == true) {
        _isAuthenticated = true;
        _hasSeenSplash = true;
        _hasSeenOnboarding = true;
        _currentTab = 0;

        final token = ssoRes['token']?.toString() ?? _api.token ?? '';
        final userObj = ssoRes['user'] is Map
            ? Map<String, dynamic>.from(ssoRes['user'] as Map)
            : null;

        _activeLoan = null;
        _loanHistory.clear();
        _savingsHistory.clear();
        _currentUserRawData = userObj;

        if (userObj != null) {
          _userRole = (userObj['role'] ?? 'anggota').toString().toLowerCase();
          _officerData = userObj['officer'] as Map<String, dynamic>?;
          _userAccountKey = _deriveUserAccountKey(userObj, socialEmail);
          final memberObj = (userObj['anggota'] ?? userObj['member']) as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(user: userObj, member: memberObj);
          _authTransitionName =
              (_member?.fullName ?? userObj['name']?.toString() ?? '').trim();
          notifyListeners();
        }

        await SessionService.saveSession(token: token, userData: userObj);

        final pinData = await SessionService.loadSecurityPin(
          userKey: _userAccountKey,
        );
        _pinCode = pinData['pinCode'] as String?;
        _isPinEnabled = pinData['isEnabled'] as bool? ?? false;
        _isBiometricEnabled = await SessionService.isBiometricEnabled(
          userKey: _userAccountKey,
        );
        _isPinUnlocked = true;

        await fetchUserDataFromApi();

        final elapsedMs = DateTime.now().difference(startedAt).inMilliseconds;
        if (elapsedMs < 1150) {
          await Future.delayed(Duration(milliseconds: 1150 - elapsedMs));
        }

        _isSyncingWithApi = false;
        _authTransition = AuthTransitionState.none;
        _authTransitionName = '';
        notifyListeners();

        return {
          'success': true,
          'memberFullName':
              userObj?['name'] ?? _member?.fullName ?? 'Pengguna Koperasi',
        };
      }

      // 2. Fallback ke registry lokal jika server sedang offline
      final target = await SessionService.findSocialLoginAccount(
        provider: provider,
        socialEmail: socialEmail,
      );

      if (target != null) {
        final identifier = target['identifier']?.toString() ?? '';
        final password = target['password']?.toString() ?? 'password123';
        if (identifier.isNotEmpty) {
          final ok = await login(identifier, password);
          if (ok) {
            _isSyncingWithApi = false;
            notifyListeners();
            return {
              'success': true,
              'memberFullName':
                  target['memberFullName'] ?? 'Pengguna Koperasi',
            };
          }
        }
      }

      _isSyncingWithApi = false;
      _authTransition = AuthTransitionState.none;
      _authTransitionName = '';
      notifyListeners();
      return {
        'success': false,
        'message': ssoRes['message']?.toString() ??
            'Akun belum ditautkan di database.',
      };
    } catch (e) {
      _isSyncingWithApi = false;
      _authTransition = AuthTransitionState.none;
      _authTransitionName = '';
      notifyListeners();
      return {
        'success': false,
        'message': 'Terjadi kesalahan saat login SSO: $e',
      };
    }
  }

  // --- Metode Keamanan PIN 6-Digit (Tersimpan Spesifik Per Akun User) ---
  bool verifyAndUnlockPin(String inputPin) {
    if (_pinCode != null && inputPin == _pinCode) {
      _isPinUnlocked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  bool verifyCurrentPin(String inputPin) {
    if (!hasPinSet) return true;
    return inputPin == _pinCode;
  }

  Future<void> saveSecurityPin(String newPin, {bool enable = true}) async {
    _pinCode = newPin;
    _isPinEnabled = enable;
    _isPinUnlocked = true;
    await SessionService.saveSecurityPin(
      pinCode: newPin,
      isEnabled: enable,
      userKey: userAccountKey,
    );
    notifyListeners();
  }

  Future<void> togglePinSecurity(bool enabled) async {
    if (enabled && !hasPinSet) return;
    _isPinEnabled = enabled;
    if (!enabled) {
      _isPinUnlocked = true;
    }
    await SessionService.setPinEnabled(
      enabled,
      userKey: userAccountKey,
    );
    notifyListeners();
  }

  void lockAppNow() {
    if (hasPinSet) {
      _isPinEnabled = true;
      _isPinUnlocked = false;
      notifyListeners();
    }
  }

  // --- Metode Biometrik / Face ID (Tersimpan Spesifik Per Akun User) ---
  Future<void> toggleBiometricSecurity(bool enabled) async {
    _isBiometricEnabled = enabled;
    await SessionService.setBiometricEnabled(
      enabled,
      userKey: userAccountKey,
    );
    notifyListeners();
  }

  Future<bool> unlockWithBiometrics() async {
    final ok = await BiometricService.authenticate(
      reason: 'Pindai wajah atau sidik jari untuk membuka akun Koperasi PMI',
    );
    if (ok) {
      _isPinUnlocked = true;
      notifyListeners();
    }
    return ok;
  }

  Future<void> toggleBalanceSensor([bool? forceValue]) async {
    _isBalanceSensorActive = forceValue ?? !_isBalanceSensorActive;
    notifyListeners();
    final prefs = await SessionService.loadAppPreferences();
    prefs['privacyHideBalanceDefault'] = _isBalanceSensorActive;
    await SessionService.saveAppPreferences(prefs);
  }

  Future<void> setAiLanguageStyle(String style) async {
    _aiLanguageStyle = style;
    notifyListeners();
    final prefs = await SessionService.loadAppPreferences();
    prefs['aiLanguageStyle'] = style;
    await SessionService.saveAppPreferences(prefs);
  }

  Future<Map<String, dynamic>> updateMemberProfile({
    required String name,
    required String phone,
    required String email,
    required String address,
    String? avatarDataUri,
  }) async {
    _isSyncingWithApi = true;
    notifyListeners();
    try {
      final res = await _api.updateProfile(
        name: name,
        phone: phone,
        email: email,
        address: address,
        avatarUrl: avatarDataUri,
      );

      if (res['success'] == true) {
        final updatedUser = res['user'] is Map
            ? Map<String, dynamic>.from(res['user'] as Map)
            : null;
        if (updatedUser != null) {
          _currentUserRawData = updatedUser;
          final memberObj = (updatedUser['anggota'] ?? updatedUser['member'])
              as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(
            user: updatedUser,
            member: memberObj,
          );
          await SessionService.saveSession(
            token: _api.token ?? '',
            userData: updatedUser,
          );
        }
        await fetchUserDataFromApi();
      }
      _isSyncingWithApi = false;
      notifyListeners();
      return res;
    } catch (e) {
      _isSyncingWithApi = false;
      notifyListeners();
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  Future<Map<String, dynamic>> changeAccountPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isSyncingWithApi = true;
    notifyListeners();
    try {
      final res = await _api.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (res['success'] == true) {
        _lastLoginPassword = newPassword;
        await SessionService.saveUserCredentials(
          userKey: userAccountKey,
          identifier: _lastLoginIdentifier.isNotEmpty
              ? _lastLoginIdentifier
              : (_member?.email ?? ''),
          password: newPassword,
          token: _api.token,
          userData: _currentUserRawData,
        );
      }
      _isSyncingWithApi = false;
      notifyListeners();
      return res;
    } catch (e) {
      _isSyncingWithApi = false;
      notifyListeners();
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  // Setoran Simpanan Dinamis (Pokok, Wajib, Sukarela) -> terhubung langsung ke API Backend
  Future<Map<String, dynamic>> submitDepositTransaction({
    required int amount,
    required SavingsType type,
    required PaymentChannel method,
    String? proofImage,
  }) async {
    if (_member == null) {
      return {'success': false, 'message': 'Data anggota belum dimuat.'};
    }

    String methodStr = 'TRANSFER BANK';
    if (method == PaymentChannel.agenBrilink) methodStr = 'BRILINK';
    if (method == PaymentChannel.kasKeliling) methodStr = 'TUNAI';
    if (method == PaymentChannel.dokuGateway) methodStr = 'DOKU GATEWAY';

    String typeStr = 'SUKARELA';
    if (type == SavingsType.pokok) typeStr = 'POKOK';
    if (type == SavingsType.wajib) typeStr = 'WAJIB';

    try {
      final res = await _api.submitDeposit(
        type: typeStr,
        amount: amount,
        paymentMethod: methodStr,
        proofImageUrl: proofImage,
        notes: 'Setoran $typeStr via Mobile Apps',
        memberId: _member!.id,
      );
      if (res['success'] == true) {
        final updatedUser = res['user'] is Map
            ? Map<String, dynamic>.from(res['user'] as Map)
            : null;
        if (updatedUser != null) {
          _currentUserRawData = updatedUser;
          final memberObj = (updatedUser['anggota'] ?? updatedUser['member'])
              as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(
            user: updatedUser,
            member: memberObj,
          );
          await SessionService.saveSession(
            token: _api.token ?? '',
            userData: updatedUser,
          );
        }
        await fetchUserDataFromApi();
      }
      return res;
    } catch (e) {
      debugPrint('submitDepositTransaction API error: $e');
      return {'success': false, 'message': 'Gagal mengirim setoran: $e'};
    }
  }

  // Setoran Simpanan Sukarela Dinamis (Koneksi Backend)
  Future<Map<String, dynamic>> submitVoluntaryDeposit(
    int amount,
    PaymentChannel method, {
    String? proofImage,
  }) async {
    return submitDepositTransaction(
      amount: amount,
      type: SavingsType.sukarela,
      method: method,
      proofImage: proofImage,
    );
  }

  // Pembayaran Angsuran Pinjaman Dinamis (Koneksi Backend)
  Future<Map<String, dynamic>> payInstallment(
    int monthIndex,
    int amount, {
    String? receiptNumber,
    String? proofDataUri,
    String paymentMethod = 'TRANSFER BANK',
  }) async {
    if (_activeLoan == null) {
      return {'success': false, 'message': 'Tidak ada pinjaman aktif yang ditemukan.'};
    }

    final loanId = _activeLoan!.id;
    int? installmentId;
    for (final inst in _activeLoan!.installments) {
      if (inst.monthIndex == monthIndex) {
        installmentId = inst.installmentId;
        break;
      }
    }

    try {
      final res = await _api.submitPayment(
        loanId: loanId,
        installmentId: installmentId,
        amount: amount,
        monthNumber: monthIndex,
        method: paymentMethod,
        proofImageUrl: proofDataUri,
        notes: 'Pembayaran Angsuran Bulan ke-$monthIndex via Mobile Apps',
      );
      if (res['success'] == true) {
        final updatedUser = res['user'] is Map
            ? Map<String, dynamic>.from(res['user'] as Map)
            : null;
        if (updatedUser != null) {
          _currentUserRawData = updatedUser;
          final memberObj = (updatedUser['anggota'] ?? updatedUser['member'])
              as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(
            user: updatedUser,
            member: memberObj,
          );
          await SessionService.saveSession(
            token: _api.token ?? '',
            userData: updatedUser,
          );
        }
        await fetchUserDataFromApi();
      }
      return res;
    } catch (e) {
      debugPrint('payInstallment API error: $e');
      return {'success': false, 'message': 'Gagal mengirim pembayaran: $e'};
    }
  }

  // AI Business Feasibility Generator (Terhubung ke Google Gemini LLM via Backend Laravel)
  Future<AiBusinessAnalysis> generateAiBusinessAnalysis(
    String description,
    int capital,
    String sector, {
    int tenureMonths = 3,
  }) async {
    final cleanTitle = description.length > 35
        ? '${description.substring(0, 35)}...'
        : (description.isEmpty ? 'Usaha Mikro PMI Purna' : description);

    try {
      final apiRes = await _api.analyzeBusinessAi(
        businessName: description.isEmpty ? 'Usaha Mikro PMI Purna' : description,
        sector: sector,
        capitalAmount: capital,
        tenorMonths: tenureMonths,
      );

      if (apiRes != null) {
        final monthlyRev = (apiRes['projectedMonthlyRevenue'] as num?)?.toInt() ?? (capital * 0.85).round();
        final monthlyCost = (apiRes['projectedMonthlyCost'] as num?)?.toInt() ?? (capital * 0.45).round();
        final monthlyProfit = (apiRes['projectedNetProfit'] as num?)?.toInt() ?? (monthlyRev - monthlyCost);
        final monthlyInst = (apiRes['monthlyInstallment'] as num?)?.toInt() ?? ((capital + 30000) / tenureMonths).round();
        final surplus = (apiRes['surplusMargin'] as num?)?.toInt() ?? (monthlyProfit - monthlyInst);
        final score = (apiRes['feasibilityScore'] as num?)?.toInt() ?? 88;
        final label = apiRes['scoreLabel']?.toString() ?? 'Sangat Layak Dibiayai';
        final advice = apiRes['aiAdvice']?.toString() ??
            'Usaha ini layak dibiayai dengan proyeksi arus kas positif di wilayah Indramayu.';

        return AiBusinessAnalysis(
          businessName: cleanTitle,
          sector: sector,
          capitalNeeded: capital,
          feasibilityScore: score,
          scoreLabel: label,
          costItems: [
            CostItem(label: 'Belanja Bahan Baku / Stok Awal', amount: (capital * 0.55).round()),
            CostItem(label: 'Peralatan & Perlengkapan Usaha', amount: (capital * 0.25).round()),
            CostItem(label: 'Operasional Distribusi Desa', amount: (capital * 0.10).round()),
            CostItem(label: 'Cadangan Darurat Kas Warung', amount: (capital * 0.10).round()),
          ],
          revenueItems: [
            RevenueItem(label: 'Penjualan Ritel Harian Warga', amount: (monthlyRev * 0.7).round()),
            RevenueItem(label: 'Pesanan Grosir / Kelompok Desa', amount: (monthlyRev * 0.3).round()),
          ],
          projectedMonthlyRevenue: monthlyRev,
          projectedMonthlyCost: monthlyCost,
          projectedNetProfit: monthlyProfit,
          monthlyInstallment: monthlyInst,
          surplusMargin: surplus,
          aiAdvice: advice,
        );
      }
    } catch (e) {
      debugPrint('generateAiBusinessAnalysis API error: $e');
    }

    // Fallback perhitungan otomatis jika server sedang offline
    final isPerdagangan =
        sector.toLowerCase().contains('dagang') || sector.toLowerCase().contains('warung');
    final monthlyRev = (capital * (isPerdagangan ? 0.85 : 0.95)).round();
    final monthlyCost = (capital * (isPerdagangan ? 0.45 : 0.50)).round();
    final monthlyProfit = monthlyRev - monthlyCost;
    final monthlyInstallment = ((capital + 30000) / tenureMonths).round();
    final surplus = monthlyProfit - monthlyInstallment;

    return AiBusinessAnalysis(
      businessName: cleanTitle,
      sector: sector,
      capitalNeeded: capital,
      feasibilityScore: surplus > 500000 ? 88 : 78,
      scoreLabel: surplus > 500000 ? 'Sangat Layak Dibiayai' : 'Layak dengan Pendampingan',
      costItems: [
        CostItem(label: 'Belanja Bahan Baku / Stok Awal', amount: (capital * 0.55).round()),
        CostItem(label: 'Peralatan & Perlengkapan Usaha', amount: (capital * 0.25).round()),
        CostItem(label: 'Operasional Distribusi Desa', amount: (capital * 0.10).round()),
        CostItem(label: 'Cadangan Darurat Kas Warung', amount: (capital * 0.10).round()),
      ],
      revenueItems: [
        RevenueItem(label: 'Penjualan Ritel Harian Warga', amount: (monthlyRev * 0.7).round()),
        RevenueItem(label: 'Pesanan Grosir / Kelompok Desa', amount: (monthlyRev * 0.3).round()),
      ],
      projectedMonthlyRevenue: monthlyRev,
      projectedMonthlyCost: monthlyCost,
      projectedNetProfit: monthlyProfit,
      monthlyInstallment: monthlyInstallment,
      surplusMargin: surplus,
      aiAdvice:
          'Berdasarkan kalkulasi pasar pedesaan di Indramayu, usaha ini memiliki proyeksi laba bersih Rp ${monthlyProfit.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}/bulan. Setelah membayar cicilan koperasi (Rp ${monthlyInstallment.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}), masih tersisa surplus aman sebesar Rp ${surplus.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}/bulan.',
    );
  }

  // Pengajuan Pinjaman Modal Baru -> terhubung langsung ke API Backend
  Future<Map<String, dynamic>> submitLoanApplication(
    String businessName,
    String sector,
    int amount,
    int tenure, {
    AiBusinessAnalysis? analysis,
    int? loanTypeId,
    String skemaPembayaran = 'tetap',
  }) async {
    if (_member == null) {
      return {'success': false, 'message': 'Data anggota belum dimuat.'};
    }

    try {
      final res = await _api.applyLoan(
        memberId: _member!.id,
        principalAmount: amount,
        tenorMonths: tenure,
        purpose: '$businessName ($sector)',
        fundSource: 'BANK',
        loanTypeId: loanTypeId,
        skemaPembayaran: skemaPembayaran,
      );
      if (res['success'] == true) {
        final updatedUser = res['user'] is Map
            ? Map<String, dynamic>.from(res['user'] as Map)
            : null;
        if (updatedUser != null) {
          _currentUserRawData = updatedUser;
          final memberObj = (updatedUser['anggota'] ?? updatedUser['member'])
              as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(
            user: updatedUser,
            member: memberObj,
          );
          await SessionService.saveSession(
            token: _api.token ?? '',
            userData: updatedUser,
          );
        }
        await fetchUserDataFromApi();
      }
      return res;
    } catch (e) {
      debugPrint('submitLoanApplication API error: $e');
      return {'success': false, 'message': 'Gagal mengirim pengajuan pinjaman: $e'};
    }
  }

  /// Membuat sesi Checkout DOKU Sandbox untuk Setoran Simpanan maupun Angsuran Pinjaman.
  Future<Map<String, dynamic>> createDokuCheckout({
    required String purposeType,
    required int amount,
    SavingsType? savingsType,
    String? catatan,
    int? monthIndex,
  }) async {
    String? tipeStr;
    if (savingsType != null) {
      if (savingsType == SavingsType.pokok) tipeStr = 'POKOK';
      if (savingsType == SavingsType.wajib) tipeStr = 'WAJIB';
      if (savingsType == SavingsType.sukarela) tipeStr = 'SUKARELA';
    }

    int? loanId;
    int? installmentId;
    if (purposeType == 'pinjaman') {
      if (_activeLoan == null || int.tryParse(_activeLoan!.id) == null) {
        await fetchUserDataFromApi();
      }
      if (_activeLoan == null) {
        return {
          'success': false,
          'message': 'Tidak ada pinjaman aktif yang ditemukan untuk akun Anda.',
        };
      }
      loanId = int.tryParse(_activeLoan!.id);
      if (loanId == null) {
        return {
          'success': false,
          'message':
              'Data pinjaman belum sinkron dengan server (mode pratinjau atau sesi berakhir). Silakan keluar lalu login ulang.',
        };
      }
      if (monthIndex != null) {
        for (final inst in _activeLoan!.installments) {
          if (inst.monthIndex == monthIndex) {
            installmentId = inst.installmentId;
            break;
          }
        }
      }
    }

    return _api.createDokuPayment(
      purposeType: purposeType,
      nominal: amount,
      tipe: tipeStr,
      idPinjaman: loanId,
      idAngsuran: installmentId,
      catatan: catatan,
    );
  }

  /// Mengecek status pembayaran DOKU Checkout secara realtime & sinkronkan saldo jika lunas.
  Future<Map<String, dynamic>> verifyDokuPayment(String invoiceNumber) async {
    final res = await _api.checkDokuPaymentStatus(invoiceNumber);
    if (res['success'] == true && res['data'] is Map) {
      final payload = Map<String, dynamic>.from(res['data'] as Map);
      if (payload['paid'] == true) {
        await fetchUserDataFromApi();
      }
    }
    return res;
  }

  // AI Vision OCR Scanner (Gemini Vision Backend + Fallback Demo Tanpa Gambar)
  Future<OcrScanResult> simulateAiReceiptScan(
    int expectedNominal, {
    String? proofImageDataUri,
  }) async {
    final now = DateTime.now();

    if (proofImageDataUri != null && proofImageDataUri.trim().isNotEmpty) {
      final apiRes = await _api.scanReceiptAi(
        imageBase64: proofImageDataUri,
        expectedNominal: expectedNominal,
      );

      if (apiRes['success'] == true && apiRes['data'] is Map) {
        final d = Map<String, dynamic>.from(apiRes['data'] as Map);
        final rawAmt = d['detectedAmount'] ?? 0;
        final detectedAmt = rawAmt is num
            ? rawAmt.toInt()
            : (int.tryParse(rawAmt.toString()) ?? 0);
        final rawConf = d['confidenceScore'] ?? 0.0;
        final conf = rawConf is num
            ? rawConf.toDouble()
            : (double.tryParse(rawConf.toString()) ?? 0.0);

        return OcrScanResult(
          detectedAmount: detectedAmt,
          detectedDate: (d['detectedDate'] ?? '-').toString(),
          referenceNumber: (d['referenceNumber'] ?? '-').toString(),
          senderBank: (d['senderBank'] ?? 'Bank / E-Wallet').toString(),
          recipientBank:
              (d['recipientBank'] ?? 'Koperasi Desa PMI Indramayu').toString(),
          confidenceScore: conf,
          isAmountMatching: d['isAmountMatching'] == true,
          summaryNote: d['summaryNote']?.toString(),
        );
      }
    }

    await Future.delayed(const Duration(milliseconds: 900));

    return OcrScanResult(
      detectedAmount: expectedNominal,
      detectedDate:
          '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}',
      referenceNumber:
          'SIM-${now.millisecondsSinceEpoch.toString().substring(6)}',
      senderBank: 'Simulasi Tanpa Foto Struk',
      recipientBank: 'Koperasi Desa PMI Indramayu',
      confidenceScore: 0.90,
      isAmountMatching: true,
      summaryNote:
          'Mode pratinjau simulasi aktif. Unggah foto/screenshot struk DOKU atau transfer untuk pemindaian AI Vision asli.',
    );
  }

  // Sahabat AI Chat (Terhubung langsung ke Google Gemini LLM via Backend Laravel)
  Future<void> sendAiChatMessage(String text) async {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    _chatMessages.add(
      ChatMessage(
        id: 'usr-${now.millisecondsSinceEpoch}',
        sender: ChatSender.user,
        text: text,
        timestamp: timeStr,
      ),
    );
    notifyListeners();

    String reply = '';

    try {
      final historyPayload = _chatMessages
          .where((m) => !m.id.startsWith('msg-welcome-') && m.id != 'usr-${now.millisecondsSinceEpoch}')
          .map((m) => {
                'role': m.isUser ? 'user' : 'model',
                'text': m.text,
              })
          .toList();

      // 1. Panggil LLM via Backend dengan gaya bahasa & riwayat percakapan
      final aiRes = await _api.sendAiChat(
        text,
        style: _aiLanguageStyle,
        history: historyPayload.length > 8
            ? historyPayload.sublist(historyPayload.length - 8)
            : historyPayload,
      );
      if (aiRes['success'] == true && aiRes['message'] != null && aiRes['message'].toString().isNotEmpty) {
        reply = aiRes['message'].toString();
      }
    } catch (e) {
      debugPrint('sendAiChatMessage API error: $e');
    }

    // 2. Fallback cerdas akurat berbasis data real akun jika offline / server tidak terjangkau
    if (reply.isEmpty) {
      reply = _buildOfflineAiFallback(text);
    }

    _chatMessages.add(
      ChatMessage(
        id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
        sender: ChatSender.ai,
        text: reply,
        timestamp: timeStr,
        quickReplies: [
          'Cek jadwal angsuran',
          'Ajukan pinjaman modal',
          'Setor simpanan sukarela',
          'Konsultasi usaha ternak bebek',
        ],
      ),
    );
    notifyListeners();
  }

  String _fmtRupiahInt(int value) {
    final absStr = value.abs().toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        );
    return value < 0 ? '-$absStr' : absStr;
  }

  int _extractAmountNearKeyword(String text, List<String> keywords) {
    final joined = keywords.map(RegExp.escape).join('|');
    final regex = RegExp(
      '(?:$joined)[^0-9]{0,28}(?:rp\\.?\\s*)?([0-9][0-9.,]*)(?:\\s*(rb|ribu|jt|juta))?',
      caseSensitive: false,
    );
    final match = regex.firstMatch(text);
    if (match == null) return 0;
    var numStr = (match.group(1) ?? '').trim();
    final unit = (match.group(2) ?? '').toLowerCase().trim();
    if (numStr.isEmpty) return 0;
    if (unit == 'jt' || unit == 'juta') {
      final v = RegExp(r'^\d+[.,]\d{1,2}$').hasMatch(numStr)
          ? double.tryParse(numStr.replaceAll(',', '.')) ?? 0
          : double.tryParse(numStr.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
      return (v * 1000000).round();
    }
    if (unit == 'rb' || unit == 'ribu') {
      final v = double.tryParse(numStr.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
      return (v * 1000).round();
    }
    numStr = numStr.replaceFirst(RegExp(r',\d{1,2}$'), '');
    return int.tryParse(numStr.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
  }

  String _buildOfflineAiFallback(String text) {
    final memberName = _member?.fullName ?? 'Anggota';
    final isFormal = _aiLanguageStyle.toLowerCase().contains('formal');
    final isMentor = _aiLanguageStyle.toLowerCase().contains('mentor') ||
        _aiLanguageStyle.toLowerCase().contains('bisnis');
    final greeting = isFormal
        ? 'Yth. Bapak/Ibu **$memberName**,'
        : isMentor
            ? 'Halo **$memberName**, rekan wirausaha!'
            : 'Sampurasun **$memberName**!';

    final lower = text.toLowerCase();

    if (lower.contains('catat') ||
        lower.contains('omset') ||
        lower.contains('omzet') ||
        lower.contains('penjualan') ||
        lower.contains('belanja') ||
        lower.contains('kas warung')) {
      final omset = _extractAmountNearKeyword(
          text, ['omset', 'omzet', 'penjualan', 'masuk', 'pemasukan']);
      final belanja = _extractAmountNearKeyword(
          text, ['belanja', 'stok', 'kulak', 'keluar', 'pengeluaran', 'modal']);
      if (omset > 0 || belanja > 0) {
        final surplus = omset - belanja;
        final saranTabung = surplus > 0 ? ((surplus * 0.2) / 1000).round() * 1000 : 0;
        return '$greeting Ringkasan pencatatan kas warung hari ini:\n'
            '• **Omset / Pemasukan:** Rp ${_fmtRupiahInt(omset)}\n'
            '• **Belanja Stok / Pengeluaran:** Rp ${_fmtRupiahInt(belanja)}\n'
            '• **Surplus Kas Harian:** **Rp ${_fmtRupiahInt(surplus)}**\n\n'
            '${surplus > 0 ? "Sisihkan sekitar **Rp ${_fmtRupiahInt(saranTabung < 5000 ? 5000 : saranTabung)}** ke Simpanan Sukarela melalui menu **Simpanan > Setor**." : "Periksa kembali perputaran stok agar margin harian tetap sehat."}';
      }
      return '$greeting Tuliskan angka omset dan belanja stok Anda (misal: omset Rp 350.000, belanja stok Rp 200.000) untuk menghitung surplus kas harian.';
    }

    if (lower.contains('angsuran') ||
        lower.contains('tagihan') ||
        lower.contains('cicilan') ||
        lower.contains('jadwal') ||
        (lower.contains('sisa') && lower.contains('pinjam'))) {
      final loan = _activeLoan;
      if (loan == null) {
        return '$greeting Berdasarkan data akun Anda, saat ini tidak ada pinjaman aktif berjalan di koperasi.';
      }
      final paidCount = loan.paidInstallmentsCount;
      final dueCount = loan.dueInstallmentsCount;
      final nextInst = loan.installments
          .where((i) => i.status != InstallmentStatus.paid)
          .toList()
        ..sort((a, b) => a.monthIndex.compareTo(b.monthIndex));
      final firstDue = nextInst.isNotEmpty ? nextInst.first : null;
      final dueNote = firstDue != null
          ? '• **Tagihan Prioritas:** Bulan ke-${firstDue.monthIndex} sebesar **Rp ${_fmtRupiahInt(firstDue.nominal)}** (jatuh tempo ${firstDue.dueDate}).'
          : '• Semua jadwal angsuran sudah lunas.';
      final overdueWarning = dueCount > 0
          ? '\n• **Perhatian:** Terdapat **$dueCount angsuran** jatuh tempo/terlambat. Segera lunasi lewat menu **Pinjaman > Bayar Angsuran**.'
          : '';
      return '$greeting Rincian pinjaman aktif **${loan.loanNumber}** (**${loan.businessName}**):\n'
          '• **Sisa Pokok Pinjaman:** **Rp ${_fmtRupiahInt(loan.remainingBalance)}**\n'
          '• **Progres:** $paidCount dari ${loan.installments.length} angsuran lunas\n'
          '$dueNote$overdueWarning';
    }

    if (lower.contains('simpanan') ||
        lower.contains('saldo') ||
        lower.contains('sukarela') ||
        lower.contains('nabung') ||
        lower.contains('setor')) {
      final pokok = _member?.simpananPokok ?? 0;
      final wajib = _member?.simpananWajib ?? 0;
      final sukarela = _member?.simpananSukarela ?? 0;
      final total = pokok + wajib + sukarela;
      return '$greeting Berikut rincian saldo simpanan Anda:\n'
          '• **Simpanan Pokok:** Rp ${_fmtRupiahInt(pokok)}\n'
          '• **Simpanan Wajib:** Rp ${_fmtRupiahInt(wajib)}\n'
          '• **Simpanan Sukarela:** Rp ${_fmtRupiahInt(sukarela)}\n'
          '• **Total Simpanan:** **Rp ${_fmtRupiahInt(total)}**\n\n'
          'Untuk setor Simpanan Sukarela, buka menu **Simpanan > Setor Simpanan**.';
    }

    if (lower.contains('aturan') ||
        lower.contains('syarat') ||
        lower.contains('bunga') ||
        lower.contains('jasa') ||
        lower.contains('ajukan')) {
      return '$greeting Aturan resmi simpan pinjam koperasi:\n'
          '• **Level 1 (Pokok ≥ Rp 100.000):** Keanggotaan aktif & Simpanan Wajib Rp 5.000/bulan.\n'
          '• **Level 2 (Pokok ≥ Rp 500.000):** Membuka akses pengajuan pinjaman.\n'
          '• **Level 3 (Pokok Rp 1.000.000):** Akses penuh pembiayaan (Pinjaman Reguler jasa 1%/bulan, Pinjaman Modal Usaha Mikro jasa 1,25%/bulan, dll.).\n'
          '${_activeLoan != null && _activeLoan!.hasDueInstallment ? "\nCatatan: Selesaikan terlebih dahulu angsuran pinjaman **${_activeLoan!.loanNumber}** yang jatuh tempo sebelum mengajukan pembiayaan baru." : ""}';
    }

    if (lower.contains('bebek') ||
        lower.contains('ternak') ||
        lower.contains('warung') ||
        lower.contains('modal') ||
        lower.contains('bibit')) {
      return '$greeting Estimasi modal usaha awal di Indramayu:\n'
          '• **Warung Sembako Pemula:** Rp 5.000.000 (stok pokok Rp 3,5 jt, rak & timbangan Rp 1 jt, kas cadangan Rp 500 rb).\n'
          '• **Bibit Ternak / Bebek (100 ekor):** Rp 4.000.000 (bibit Rp 1,5 jt, kandang & peralatan Rp 1,25 jt, pakan awal Rp 1,25 jt).\n\n'
          'Sesuaikan skala awal dengan kas warung dan gunakan menu **Pinjaman** bila membutuhkan tambahan modal produktif.';
    }

    return '$greeting Saya Sahabat AI Koperasi PMI Indramayu. Anda dapat menanyakan **sisa angsuran**, **saldo simpanan**, **catat kas warung**, **estimasi modal usaha**, atau **aturan pinjaman**.';
  }

  // ==========================================
  // FITUR PENGURUS: SIARAN NOTIFIKASI & CMS
  // ==========================================
  Future<Map<String, dynamic>> broadcastNotification({
    required String title,
    required String body,
    String category = 'INFO & PROMO',
    String icon = 'campaign',
  }) async {
    final res = await _api.postBroadcastNotification(
      title: title,
      body: body,
      category: category,
      icon: icon,
    );
    return res;
  }

  Future<Map<String, dynamic>> deleteBroadcastNotification(String id) async {
    final res = await _api.deleteBroadcastNotification(id);
    return res;
  }

  Future<Map<String, dynamic>> publishNews({
    required String title,
    required String category,
    required String date,
    String? location,
    required String imageUrl,
    String? description,
    bool isFeatured = false,
  }) async {
    final res = await _api.postCmsMobileNews(
      title: title,
      category: category,
      date: date,
      location: location,
      imageUrl: imageUrl,
      description: description,
      isFeatured: isFeatured,
    );
    if (res['success'] == true) {
      await fetchCmsContent();
    }
    return res;
  }

  Future<Map<String, dynamic>> deleteNews(String id) async {
    final res = await _api.deleteCmsMobileNews(id);
    if (res['success'] == true) {
      await fetchCmsContent();
    }
    return res;
  }

  Future<Map<String, dynamic>> publishWebsiteService({
    required String code,
    required String tag,
    required String title,
    required String description,
    List<String>? points,
    required String footerNote,
  }) async {
    final res = await _api.postCmsService(
      code: code,
      tag: tag,
      title: title,
      description: description,
      points: points,
      footerNote: footerNote,
    );
    if (res['success'] == true) {
      await fetchCmsContent();
    }
    return res;
  }

  Future<Map<String, dynamic>> deleteWebsiteService(String id) async {
    final res = await _api.deleteCmsService(id);
    if (res['success'] == true) {
      await fetchCmsContent();
    }
    return res;
  }

  Future<Map<String, dynamic>> updateWebsiteHero({
    required String badge,
    required String titleLine1,
    required String titleHighlight,
    required String titleLine2,
    required String description,
    required String ctaText,
    required String imageUrl,
  }) async {
    final res = await _api.updateCmsHero(
      badge: badge,
      titleLine1: titleLine1,
      titleHighlight: titleHighlight,
      titleLine2: titleLine2,
      description: description,
      ctaText: ctaText,
      imageUrl: imageUrl,
    );
    if (res['success'] == true) {
      await fetchCmsContent();
    }
    return res;
  }
}
