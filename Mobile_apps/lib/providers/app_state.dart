import 'package:flutter/material.dart';
import '../models/member_model.dart';
import '../models/loan_model.dart';
import '../models/savings_model.dart';
import '../models/ai_analysis_model.dart';
import '../models/chat_message_model.dart';
import '../models/cms_model.dart';
import '../services/api_service.dart';

class AppState extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isAuthenticated = false;
  bool _hasSeenSplash = false;
  bool _hasSeenOnboarding = false;
  int _currentTab = 0;

  bool _isSyncingWithApi = false;
  String? _apiSyncError;
  CmsPublicData? _cmsData;

  AppState() {
    initBackendSync();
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

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get hasSeenSplash => _hasSeenSplash;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  int get currentTab => _currentTab;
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
    notifyListeners();
  }

  void completeOnboarding() {
    _hasSeenOnboarding = true;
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

        // 1. Rangkuman Simpanan Pokok & Wajib
        final savingsSummary = await _api.getSavingsSummary(memberId);

        // 2. Perbarui Profil Anggota Realtime
        _member = MemberProfile.fromApi(
          user: user,
          member: memberObj,
          savingsSummary: savingsSummary,
        );

        // 3. Riwayat Transaksi Simpanan Realtime
        final savingsList = await _api.getSavings(memberId: memberId);
        if (savingsList.isNotEmpty) {
          _savingsHistory.clear();
          _savingsHistory.addAll(savingsList);
        }

        // 4. Data Pinjaman & Jadwal Angsuran Realtime
        final loansList = await _api.getLoans(memberId: memberId);
        if (loansList.isNotEmpty) {
          final activeOrSubmitted = loansList.where(
            (l) => l.status == LoanStatus.active || l.status == LoanStatus.submitted,
          ).toList();

          if (activeOrSubmitted.isNotEmpty) {
            _activeLoan = activeOrSubmitted.first;
            _loanHistory.clear();
            _loanHistory.addAll(loansList.where((l) => l.id != _activeLoan?.id));
          } else {
            _activeLoan = null;
            _loanHistory.clear();
            _loanHistory.addAll(loansList);
          }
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

  void logout() {
    _api.logout();
    _isAuthenticated = false;
    _currentTab = 0;
    notifyListeners();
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

  // AI Business Feasibility Generator
  Future<AiBusinessAnalysis> generateAiBusinessAnalysis(
    String description,
    int capital,
    String sector,
  ) async {
    // Artificial latency for authentic AI calculation feel
    await Future.delayed(const Duration(milliseconds: 1200));

    final isPerdagangan =
        sector.toLowerCase().contains('dagang') || sector.toLowerCase().contains('warung');
    final monthlyRev = (capital * (isPerdagangan ? 0.85 : 0.95)).round();
    final monthlyCost = (capital * (isPerdagangan ? 0.45 : 0.50)).round();
    final monthlyProfit = monthlyRev - monthlyCost;
    final monthlyInstallment = ((capital + 30000) / 3).round();
    final surplus = monthlyProfit - monthlyInstallment;

    return AiBusinessAnalysis(
      businessName: description.length > 35
          ? '${description.substring(0, 35)}...'
          : (description.isEmpty ? 'Usaha Mikro PMI Purna' : description),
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

  // Sahabat AI Chat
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

    await Future.delayed(const Duration(milliseconds: 900));

    String reply = '';
    final lower = text.toLowerCase();

    if (lower.contains('angsuran') || lower.contains('tagihan') || lower.contains('sisa')) {
      reply =
          'Halo Bu Siti, saat ini Anda memiliki pinjaman aktif untuk Usaha Warung Sembako. Sisa pokok pinjaman sebesar Rp ${_activeLoan?.remainingBalance.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.') ?? '0'}. Angsuran bulan ke-2 jatuh tempo pada 10 November 2026.';
    } else if (lower.contains('bebek') ||
        lower.contains('ternak') ||
        lower.contains('warung') ||
        lower.contains('modal')) {
      reply =
          'Ide yang sangat prospektif di Indramayu! Untuk modal Rp5.000.000, Anda bisa mengajukan Pinjaman Modal Usaha Produktif di Koperasi dengan tenor 3 bulan (angsuran ~Rp1.766.000/bulan). Anda bisa menggunakan fitur Generator Proposal AI di tab Pinjaman untuk menghitung kelayakannya!';
    } else if (lower.contains('omset') || lower.contains('penjualan') || lower.contains('laku')) {
      reply =
          'Catatan omset berhasil dianalisis! Rata-rata pemasukan harian Anda dalam batas aman. Sangat disarankan menyisihkan Rp25.000 - Rp50.000/hari langsung ke Simpanan Sukarela agar saat jatuh tempo angsuran Anda tidak terasa berat.';
    } else if (lower.contains('sukarela') || lower.contains('simpanan') || lower.contains('saldo')) {
      reply =
          'Total simpanan Anda di koperasi saat ini: Simpanan Pokok Rp 1.000.000 (Lunas), Simpanan Wajib Rp ${_member?.simpananWajib.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}, dan Simpanan Sukarela Rp ${_member?.simpananSukarela.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}. Simpanan Sukarela bisa ditarik sewaktu-waktu atau dipakai bayar angsuran!';
    } else {
      reply =
          'Terima kasih Bu Siti. Sebagai anggota Purna PMI di Koperasi, Anda berhak atas pendampingan usaha produktif dan fasilitas pinjaman bergulir bunga ringan. Ada hal lain seputar kas usaha atau koperasi yang bisa saya bantu?';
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
        ],
      ),
    );
    notifyListeners();
  }
}
