import 'package:flutter/material.dart';
import '../models/member_model.dart';
import '../models/loan_model.dart';
import '../models/savings_model.dart';
import '../models/ai_analysis_model.dart';
import '../models/chat_message_model.dart';
import '../models/cms_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';

class AppState extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isAuthenticated = false;
  bool _hasSeenSplash = false;
  bool _hasSeenOnboarding = false;
  bool _isSessionLoaded = false;
  int _currentTab = 0;

  // State Keamanan PIN 6-Digit
  bool _isPinEnabled = false;
  String? _pinCode;
  bool _isPinUnlocked = true;

  bool _isSyncingWithApi = false;
  String? _apiSyncError;
  CmsPublicData? _cmsData;

  AppState() {
    _initSessionAndBackend();
  }

  Future<void> _initSessionAndBackend() async {
    await restoreSession();
    await initBackendSync();
  }

  Future<void> restoreSession() async {
    try {
      final pinData = await SessionService.loadSecurityPin();
      _pinCode = pinData['pinCode'] as String?;
      _isPinEnabled = pinData['isEnabled'] as bool? ?? false;

      final session = await SessionService.loadSession();
      if (session != null) {
        final token = session['token'] as String;
        _api.setToken(token);
        _isAuthenticated = true;
        _hasSeenSplash = true;
        _hasSeenOnboarding = true;

        // Jika PIN Keamanan diaktifkan, wajib masukkan PIN terlebih dahulu saat buka aplikasi
        if (_isPinEnabled && _pinCode != null && _pinCode!.length == 6) {
          _isPinUnlocked = false;
        } else {
          _isPinUnlocked = true;
        }

        final userData = session['user'] as Map<String, dynamic>?;
        if (userData != null) {
          final memberObj = userData['member'] as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(user: userData, member: memberObj);
        }

        // Muat preferensi sensor saldo dan gaya bahasa AI
        final prefs = await SessionService.loadAppPreferences();
        _isBalanceSensorActive = prefs['privacyHideBalanceDefault'] as bool? ?? false;
        _aiLanguageStyle = prefs['aiLanguageStyle'] as String? ?? 'Ramah Khas Indramayu (Sampurasun)';

        notifyListeners();

        // Segera perbarui profil dan status keuangan terbaru dari backend
        fetchUserDataFromApi();
      } else {
        // Cek apakah pengguna sudah pernah melewati onboarding sebelumnya
        final seenOnboarding = await SessionService.hasSeenOnboarding();
        if (seenOnboarding) {
          _hasSeenOnboarding = true;
        }
      }
    } catch (e) {
      debugPrint('AppState.restoreSession error: $e');
    } finally {
      _isSessionLoaded = true;
      notifyListeners();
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
    avatarUrl:
        'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150&h=150&fit=crop&crop=face',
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
          'Sampurasun Bu Siti! 🙏 Saya Sahabat AI Usaha Koperasi PMI Indramayu. Mau konsultasi rencana modal usaha baru, cek sisa angsuran, atau catat omset warung hari ini?',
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
  int get currentTab => _currentTab;
  bool get isPinEnabled => _isPinEnabled;
  bool get hasPinSet => _pinCode != null && _pinCode!.length == 6;
  bool get isPinRequired => _isAuthenticated && _isPinEnabled && hasPinSet && !_isPinUnlocked;
  bool get isBalanceSensorActive => _isBalanceSensorActive;
  String get aiLanguageStyle => _aiLanguageStyle;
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
        final memberObj = user['member'] as Map<String, dynamic>?;
        final memberId = memberObj?['id']?.toString() ?? user['id']?.toString() ?? '1';

        // 1. Rangkuman Simpanan Pokok, Wajib & Sukarela Realtime dari Database
        final savingsSummary = await _api.getSavingsSummary(memberId);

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

        // 5. Perbarui Sapaan Awal Sahabat AI sesuai Nama & Status Anggota yang Login
        _chatMessages.clear();
        _chatMessages.add(
          ChatMessage(
            id: 'msg-welcome-${_member!.id}',
            sender: ChatSender.ai,
            text:
                'Sampurasun ${_member!.fullName}! 🙏 Saya Sahabat AI Usaha Koperasi PMI Indramayu. '
                '${_activeLoan != null ? "Pinjaman usaha ${_activeLoan!.businessName} Anda sedang berjalan. " : ""}'
                'Mau konsultasi rencana modal usaha, cek sisa angsuran, atau cek saldo simpanan hari ini?',
            timestamp: 'Baru saja',
            quickReplies: [
              'Berapa sisa angsuran pinjaman saya?',
              'Berapa total simpanan saya saat ini?',
              'Bantu hitung modal buka ternak bebek',
              'Aturan simpan pinjam koperasi',
            ],
          ),
        );

        // Simpan juga update user terbaru ke session
        if (_api.token != null) {
          await SessionService.saveSession(token: _api.token!, userData: user);
        }

        notifyListeners();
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
    _isSyncingWithApi = true;
    notifyListeners();

    try {
      final res = await _api.login(nikOrEmail, password);
      if (res['success'] == true) {
        _isAuthenticated = true;
        _hasSeenSplash = true;
        _hasSeenOnboarding = true;

        final token = _api.token ?? res['token']?.toString() ?? '';
        final userObj = res['user'] as Map<String, dynamic>?;

        // Reset state lama sebelum memuat data anggota yang baru login
        _activeLoan = null;
        _loanHistory.clear();
        _savingsHistory.clear();
        if (userObj != null) {
          final memberObj = userObj['member'] as Map<String, dynamic>?;
          _member = MemberProfile.fromApi(user: userObj, member: memberObj);
        }

        // Simpan sesi permanen ke SharedPreferences agar saat buka app di device ini langsung masuk
        await SessionService.saveSession(
          token: token,
          userData: userObj,
        );

        // Cek apakah PIN Keamanan aktif di perangkat ini; jika aktif, tampilkan tahap verifikasi PIN
        final pinData = await SessionService.loadSecurityPin();
        _pinCode = pinData['pinCode'] as String?;
        _isPinEnabled = pinData['isEnabled'] as bool? ?? false;
        if (_isPinEnabled && _pinCode != null && _pinCode!.length == 6) {
          _isPinUnlocked = false;
        } else {
          _isPinUnlocked = true;
        }

        await fetchUserDataFromApi();
        _isSyncingWithApi = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('AppState.login error: $e');
    }

    _isSyncingWithApi = false;
    notifyListeners();
    return false;
  }

  Future<Map<String, dynamic>> registerNewMember({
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
    try {
      await _api.logout();
    } catch (_) {}
    await SessionService.clearSession();
    _isAuthenticated = false;
    _isPinUnlocked = true;
    _currentTab = 0;
    notifyListeners();
  }

  // --- Metode Keamanan PIN 6-Digit ---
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
    await SessionService.saveSecurityPin(pinCode: newPin, isEnabled: enable);
    notifyListeners();
  }

  Future<void> togglePinSecurity(bool enabled) async {
    if (enabled && !hasPinSet) return;
    _isPinEnabled = enabled;
    if (!enabled) {
      _isPinUnlocked = true;
    }
    await SessionService.setPinEnabled(enabled);
    notifyListeners();
  }

  void lockAppNow() {
    if (hasPinSet) {
      _isPinEnabled = true;
      _isPinUnlocked = false;
      notifyListeners();
    }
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
      _isSyncingWithApi = false;
      notifyListeners();
      return res;
    } catch (e) {
      _isSyncingWithApi = false;
      notifyListeners();
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  // Setoran Simpanan Sukarela Dinamis (Koneksi Backend)
  Future<void> submitVoluntaryDeposit(int amount, PaymentChannel method, {String? proofImage}) async {
    if (_member == null) return;
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final newTx = SavingsTransaction(
      id: 'SAV-SUK-${now.millisecondsSinceEpoch.toString().substring(8)}',
      date: dateStr,
      type: SavingsType.sukarela,
      amount: amount,
      method: method,
      referenceNumber: 'SKR-${now.millisecondsSinceEpoch.toString().substring(7)}',
      status: 'CONFIRMED',
      proofImageUrl: proofImage,
      note: 'Setoran Simpanan Sukarela Mobile',
    );

    _savingsHistory.insert(0, newTx);
    _member!.simpananSukarela += amount;
    notifyListeners();

    // Kirim langsung ke backend API
    try {
      String methodStr = 'TRANSFER_BANK';
      if (method == PaymentChannel.agenBrilink) methodStr = 'QRIS';
      if (method == PaymentChannel.kasKeliling) methodStr = 'TUNAI';

      await _api.submitDeposit(
        type: 'SUKARELA',
        amount: amount,
        paymentMethod: methodStr,
        proofImageUrl: proofImage ?? 'https://images.unsplash.com/photo-1554415707-9e49017a1430?w=400',
        notes: 'Setoran Sukarela via Mobile Apps',
      );
    } catch (e) {
      debugPrint('submitVoluntaryDeposit API error: $e');
    }
  }

  // Pembayaran Angsuran Pinjaman Dinamis (Koneksi Backend)
  Future<void> payInstallment(int monthIndex, int amount, {String? receiptNumber}) async {
    if (_activeLoan == null) return;

    final loanId = _activeLoan!.id;

    for (var inst in _activeLoan!.installments) {
      if (inst.monthIndex == monthIndex) {
        inst.status = InstallmentStatus.paid;
        inst.paidAt = DateTime.now().toString().substring(0, 16);
        inst.receiptNumber =
            receiptNumber ?? 'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      }
    }

    _activeLoan!.remainingBalance =
        (_activeLoan!.remainingBalance - amount).clamp(0, 999999999);

    final isAllPaid = _activeLoan!.installments
        .every((i) => i.status == InstallmentStatus.paid);

    if (isAllPaid) {
      _activeLoan!.status = LoanStatus.paidOff;
      _loanHistory.insert(0, _activeLoan!);
      _activeLoan = null;
    }

    notifyListeners();

    // Kirim langsung ke backend API
    try {
      await _api.submitPayment(
        loanId: loanId,
        amount: amount,
        method: 'BANK_TRANSFER',
        proofImageUrl: 'https://images.unsplash.com/photo-1554415707-9e49017a1430?w=400',
        notes: 'Pembayaran Angsuran Bulan ke-$monthIndex via Mobile Apps',
      );
    } catch (e) {
      debugPrint('payInstallment API error: $e');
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

  // Pengajuan Pinjaman Modal Baru
  void submitLoanApplication(
    String businessName,
    String sector,
    int amount,
    int tenure, {
    AiBusinessAnalysis? analysis,
  }) {
    final monthlyInst = ((amount + 30000) / tenure).round();
    final now = DateTime.now();

    final newLoan = LoanRecord(
      id: 'LOAN-${now.millisecondsSinceEpoch.toString().substring(8)}',
      loanNumber: 'PJM-PURNA-${now.millisecondsSinceEpoch.toString().substring(8)}',
      businessName: businessName,
      businessSector: sector,
      principalAmount: amount,
      tenureMonths: tenure,
      adminFee: 30000,
      monthlyInstallment: monthlyInst,
      remainingBalance: amount,
      disbursedDate:
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      status: LoanStatus.submitted,
      installments: List.generate(
        tenure,
        (i) => LoanInstallment(
          monthIndex: i + 1,
          nominal: monthlyInst,
          dueDate:
              '${now.year}-${(now.month + i + 1).toString().padLeft(2, '0')}-10',
          status: i == 0 ? InstallmentStatus.due : InstallmentStatus.upcoming,
        ),
      ),
      aiProposalSummary: analysis != null
          ? {
              'feasibilityScore': analysis.feasibilityScore,
              'projectedMonthlyRevenue': analysis.projectedMonthlyRevenue,
              'projectedNetProfit': analysis.projectedNetProfit,
              'recommendation': analysis.scoreLabel,
              'installmentCoverageRatio':
                  '${(analysis.projectedNetProfit / monthlyInst).toStringAsFixed(2)}x',
            }
          : null,
    );

    _activeLoan = newLoan;
    notifyListeners();

    // Kirim langsung ke backend API
    try {
      if (_member != null) {
        _api.applyLoan(
          memberId: _member!.id,
          principalAmount: amount,
          tenorMonths: tenure,
          purpose: businessName,
          fundSource: 'BANK',
        );
      }
    } catch (e) {
      debugPrint('submitLoanApplication API error: $e');
    }
  }

  // AI Vision OCR Simulation
  Future<OcrScanResult> simulateAiReceiptScan(int expectedNominal) async {
    await Future.delayed(const Duration(milliseconds: 1400));
    final now = DateTime.now();

    return OcrScanResult(
      detectedAmount: expectedNominal,
      detectedDate:
          '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}',
      referenceNumber: 'FT-${now.millisecondsSinceEpoch.toString().substring(5)}',
      senderBank: 'Bank Rakyat Indonesia (BRI Agen)',
      recipientBank: 'Bank Mandiri Koperasi PMI',
      confidenceScore: 0.98,
      isAmountMatching: true,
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
      // 1. Panggil LLM via Backend dengan gaya bahasa yang dipilih pengguna
      final aiRes = await _api.sendAiChat(text, style: _aiLanguageStyle);
      if (aiRes['success'] == true && aiRes['message'] != null && aiRes['message'].toString().isNotEmpty) {
        reply = aiRes['message'].toString();
      }
    } catch (e) {
      debugPrint('sendAiChatMessage API error: $e');
    }

    // 2. Fallback cerdas jika offline / server belum aktif
    if (reply.isEmpty) {
      final memberName = _member?.fullName ?? 'Anggota';
      final isFormal = _aiLanguageStyle.toLowerCase().contains('formal');
      final isMentor = _aiLanguageStyle.toLowerCase().contains('mentor') || _aiLanguageStyle.toLowerCase().contains('bisnis');
      final greeting = isFormal
          ? 'Yth. Bapak/Ibu $memberName,'
          : isMentor
              ? 'Halo rekan wirausaha $memberName!'
              : 'Sampurasun $memberName! 🙏';

      final lower = text.toLowerCase();
      if (lower.contains('angsuran') || lower.contains('tagihan') || lower.contains('sisa')) {
        reply =
            '$greeting Berdasarkan buku keuangan koperasi, saat ini Anda memiliki pinjaman aktif untuk Usaha ${_activeLoan?.businessName ?? "Warung Sembako"}. Sisa pokok pinjaman sebesar Rp ${_activeLoan?.remainingBalance.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.') ?? '0'}.';
      } else if (lower.contains('bebek') ||
          lower.contains('ternak') ||
          lower.contains('warung') ||
          lower.contains('modal')) {
        reply =
            '$greeting Ide usaha yang sangat prospektif di Indramayu! Untuk modal usaha produktif, Anda bisa mengajukan Pinjaman Modal Usaha di Koperasi dengan tenor 3-12 bulan (jasa 0.8% flat). Anda bisa memakai fitur Generator Proposal AI di menu Pinjaman.';
      } else if (lower.contains('sukarela') || lower.contains('simpanan') || lower.contains('saldo')) {
        reply =
            '$greeting Total simpanan Anda di koperasi saat ini: Simpanan Pokok Rp ${_member?.simpananPokok.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}, Simpanan Wajib Rp ${_member?.simpananWajib.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}, dan Simpanan Sukarela Rp ${_member?.simpananSukarela.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}.';
      } else {
        reply =
            '$greeting Saya Sahabat AI Koperasi PMI Indramayu. Sebagai anggota aktif, Anda berhak atas pendampingan usaha produktif dan fasilitas simpan pinjam bunga ringan. Ada hal seputar rencana usaha atau simpanan yang ingin dikonsultasikan?';
      }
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
}
