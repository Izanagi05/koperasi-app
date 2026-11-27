import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../utils/file_downloader.dart';
import '../../widgets/logout_dialog.dart';
import '../../widgets/officer_profile_settings_sheet.dart';
import '../../widgets/social_account_sheets.dart';
import '../../widgets/top_notification.dart';
import 'admin_management_screen.dart';

class OfficerMainScaffold extends StatefulWidget {
  final AppState appState;

  const OfficerMainScaffold({super.key, required this.appState});

  @override
  State<OfficerMainScaffold> createState() => _OfficerMainScaffoldState();
}

class _OfficerMainScaffoldState extends State<OfficerMainScaffold> {
  final ApiService _api = ApiService();

  bool _isLoading = false;
  Map<String, dynamic> _overview = {};
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _savings = [];
  List<Map<String, dynamic>> _loans = [];
  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _cashList = [];
  List<Map<String, dynamic>> _cashBankAccounts = [];
  List<Map<String, dynamic>> _inventoryList = [];
  List<Map<String, dynamic>> _officersList = [];
  List<Map<String, dynamic>> _auditLogs = [];
  List<Map<String, dynamic>> _financeCategories = [];
  Map<String, dynamic> _shuReport = {};

  // Sub-tab selectors inside each module page
  final ValueNotifier<int> _stateTick = ValueNotifier<int>(0);
  int _memberSavingSubTab = 0; // 0 = Manajemen Anggota, 1 = Verifikasi Simpanan
  int _loanCashSubTab = 0; // 0 = Pinjaman & Angsuran, 1 = Buku Kas, 2 = Inventaris
  String _memberFilter = 'ALL'; // ALL, PENDING, ACTIVE
  String _loanFilter = 'ALL'; // ALL, PENDING, ACTIVE
  String _memberSearch = '';
  String _dashboardChartMetric = 'finance'; // 'finance' | 'members'
  String _dashboardChartPeriod = 'monthly'; // 'monthly' | 'annually'
  int? _selectedChartBarIndex;

  @override
  void initState() {
    super.initState();
    _loadAllOfficerData();
  }

  @override
  void didUpdateWidget(covariant OfficerMainScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stateTick.value++;
    });
  }

  @override
  void dispose() {
    _stateTick.dispose();
    super.dispose();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _stateTick.value++;
  }

  Future<void> _loadAllOfficerData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final role = widget.appState.userRole.toLowerCase();
      final canAudit = ['admin', 'ketua', 'pengawas'].contains(role);
      final canListUsers = ['admin', 'ketua', 'sekretaris'].contains(role);
      final canFinance = ['admin', 'ketua', 'bendahara', 'pengawas'].contains(role);

      final results = await Future.wait([
        _api.getFinancialOverview(),
        _api.getAdminMembers(),
        _api.getAdminSavings(),
        _api.getAdminLoans(),
        _api.getAdminPayments(),
        _api.getCashTransactions(),
        _api.getInventoryItems(),
        canAudit ? _api.getAuditLogs() : Future.value(<Map<String, dynamic>>[]),
        _api.getShuReport(),
        canListUsers ? _api.getAdminOfficers() : Future.value(<Map<String, dynamic>>[]),
        canFinance ? _api.getFinanceCategories() : Future.value(<Map<String, dynamic>>[]),
        canFinance ? _api.getCashBankAccounts() : Future.value(<Map<String, dynamic>>[]),
      ]);

      if (!mounted) return;
      setState(() {
        _overview = results[0] as Map<String, dynamic>;
        _members = results[1] as List<Map<String, dynamic>>;
        _savings = results[2] as List<Map<String, dynamic>>;
        _loans = results[3] as List<Map<String, dynamic>>;
        _payments = results[4] as List<Map<String, dynamic>>;
        _cashList = results[5] as List<Map<String, dynamic>>;
        _inventoryList = results[6] as List<Map<String, dynamic>>;
        _auditLogs = results[7] as List<Map<String, dynamic>>;
        _shuReport = (results[8] as Map<String, dynamic>?) ?? {};
        _officersList = results[9] as List<Map<String, dynamic>>;
        _financeCategories = results[10] as List<Map<String, dynamic>>;
        _cashBankAccounts = results[11] as List<Map<String, dynamic>>;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  final NumberFormat _idr = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  String _formatRp(int val) => _idr.format(val);

  int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.round();
    final str = val.toString().trim();
    final asDouble = double.tryParse(str);
    if (asDouble != null) return asDouble.round();
    return int.tryParse(str.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;
  }

  // Counts for badges & pending queue
  List<Map<String, dynamic>> get _pendingMembers => _members
      .where((m) =>
          (m['status']?.toString().toUpperCase() ?? '') != 'ACTIVE' ||
          m['isSimpananPokokPaid'] == false)
      .toList();

  List<Map<String, dynamic>> get _pendingSavings => _savings
      .where((s) => (s['status']?.toString().toUpperCase() ?? '') == 'PENDING')
      .toList();

  List<Map<String, dynamic>> get _pendingLoans => _loans
      .where((l) {
        final st = (l['status']?.toString().toUpperCase() ?? '');
        return st == 'SUBMITTED' ||
            st == 'PENDING' ||
            st == 'VERIFIED_BENDAHARA' ||
            st == 'APPROVED';
      })
      .toList();

  List<Map<String, dynamic>> get _pendingPayments => _payments
      .where((p) => (p['status']?.toString().toUpperCase() ?? '') == 'PENDING')
      .toList();

  void _pushReactiveOfficerPage(Widget Function(BuildContext routeCtx) builder) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (routeCtx) => ValueListenableBuilder<int>(
          valueListenable: _stateTick,
          builder: (ctx, _, __) => builder(ctx),
        ),
      ),
    );
  }

  void _navigateToModule({required int tab, int? subTab, String? filter}) {
    setState(() {
      if (tab == 1 && subTab != null) _memberSavingSubTab = subTab;
      if (tab == 2 && subTab != null) _loanCashSubTab = subTab;
      if (tab == 1 && filter != null) _memberFilter = filter;
      if (tab == 2 && filter != null) _loanFilter = filter;
    });

    if (tab == 1) {
      _pushReactiveOfficerPage(
        (ctx) => _buildMembersAndSavingsTab(showBack: true, routeContext: ctx),
      );
      return;
    }
    if (tab == 2) {
      _pushReactiveOfficerPage(
        (ctx) => _buildLoansAndCashTab(showBack: true, routeContext: ctx),
      );
      return;
    }
    if (tab == 3) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AdminManagementScreen(
            appState: widget.appState,
            isEmbedded: false,
          ),
        ),
      );
      return;
    }
    if (tab == 4 && subTab == 1) {
      _pushReactiveOfficerPage(
        (ctx) => _buildOfficersStructurePage(routeContext: ctx),
      );
      return;
    }
    if (tab == 4 && subTab == 2) {
      _pushReactiveOfficerPage(
        (ctx) => _buildAuditAndRatPage(routeContext: ctx),
      );
      return;
    }

    widget.appState.setTab(tab.clamp(0, 1));
  }

  @override
  Widget build(BuildContext context) {
    final tab = widget.appState.currentTab.clamp(0, 1);

    final Widget body =
        tab == 0 ? _buildExecutiveDashboardTab() : _buildOfficerProfileTab();

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      body: body,
      bottomNavigationBar: _buildOfficerBottomNav(tab),
    );
  }

  // ==========================================
  // BOTTOM NAVIGATION KHUSUS PENGURUS (BEBAS DUPLIKASI MENU HOME)
  // ==========================================
  Widget _buildOfficerBottomNav(int currentIndex) {
    final items = [
      {
        'icon': Icons.home_outlined,
        'activeIcon': Icons.home_rounded,
        'label': 'Beranda',
      },
      {
        'icon': Icons.person_outline_rounded,
        'activeIcon': Icons.person_rounded,
        'label': 'Profil',
      },
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.black.withValues(alpha: 0.06), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isSelected = currentIndex == i;

              return Expanded(
                child: InkWell(
                  onTap: () => widget.appState.setTab(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF09A46E).withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isSelected
                              ? item['activeIcon'] as IconData
                              : item['icon'] as IconData,
                          size: 22,
                          color: isSelected
                              ? const Color(0xFF09A46E)
                              : const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item['label'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? const Color(0xFF09A46E)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TAB 1: DASHBOARD EKSEKUTIF PENGURUS (PERSIS WEBSITE)
  // ==========================================
  Widget _buildExecutiveDashboardTab() {
    final officerName = widget.appState.member?.fullName ?? 'Pengurus Koperasi';
    final officerTitle = widget.appState.officerTitle;
    final skNumber = widget.appState.officerData?['skNumber']?.toString() ??
        'SK-KOP-PMI/2024/001';

    final totalAset = _toInt(_overview['totalAset']);
    final saldoKas = _toInt(_overview['saldoKas']);
    final kasTunai = _toInt(_overview['kasTunai']);
    final kasBank = _toInt(_overview['kasBank']);
    final totalSimpanan = _toInt(_overview['totalSimpanan']);
    final totalPiutang = _toInt(_overview['totalPiutang']);
    final totalNilaiInventaris = _toInt(_overview['totalNilaiInventaris']);
    final shuSummary = _shuReport['summary'] is Map ? Map<String, dynamic>.from(_shuReport['summary'] as Map) : {};
    final pendapatanAdmin = _toInt(
      _overview['totalBiayaAdminMasukShu'] ??
          shuSummary['totalBiayaAdminMasukShu'] ??
          _overview['pendapatanAdmin'],
    );
    final activeMembersCount = _overview['activeMembersCount'] != null
        ? _toInt(_overview['activeMembersCount'])
        : _members
            .where((m) => (m['status']?.toString().toUpperCase() ?? '') == 'ACTIVE')
            .length;
    final activeLoansCount = _toInt(_overview['activeLoansCount']);
    final displayYear = _overview['tahun_buku'] != null
        ? _toInt(_overview['tahun_buku'])
        : DateTime.now().year;

    return RefreshIndicator(
      color: const Color(0xFF09A46E),
      onRefresh: _loadAllOfficerData,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Clean Solid Sticky Header
          SliverAppBar(
            pinned: true,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: false,
            toolbarHeight: 68,
            title: Row(
              children: [
                InkWell(
                  onTap: () => widget.appState.setTab(1),
                  borderRadius: BorderRadius.circular(12),
                  child: (widget.appState.member?.avatarUrl ?? '').isNotEmpty
                      ? buildOfficerAvatarPreview(
                          avatarUrl: widget.appState.member?.avatarUrl ?? '',
                          fullName: officerName,
                          size: 42,
                          borderRadius: 12,
                        )
                      : Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFF09A46E),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: Color(0xFFE5C158),
                              size: 22,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F7F1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              officerTitle.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF09A46E),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              skNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        officerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _loadAllOfficerData,
                  tooltip: 'Sinkronkan Data',
                  icon: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF09A46E),
                          ),
                        )
                      : const Icon(
                          Icons.sync_rounded,
                          color: Color(0xFF09A46E),
                          size: 22,
                        ),
                ),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. KARTU UTAMA NERACA & KEUANGAN KOPERASI
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF09A46E), Color(0xFF089664), Color(0xFF31B285)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF09A46E).withValues(alpha: 0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'TOTAL ASET LIKUID & PIUTANG KOPERASI',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFA7F3D0),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.cloud_done_rounded, size: 12, color: Color(0xFF6EE7B7)),
                                  SizedBox(width: 4),
                                  Text(
                                    'Sinkron Web',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatRp(totalAset),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Kas Tunai: ${_formatRp(kasTunai)} • Bank: ${_formatRp(kasBank)} • Inventaris (Terpisah): ${_formatRp(totalNilaiInventaris)}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildHeroMetricItem(
                                      label: 'Saldo Kas Aktif',
                                      value: _formatRp(saldoKas),
                                      icon: Icons.account_balance_rounded,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 32,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildHeroMetricItem(
                                      label: 'Total Simpanan',
                                      value: _formatRp(totalSimpanan),
                                      icon: Icons.savings_rounded,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Divider(
                                  height: 1,
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildHeroMetricItem(
                                      label: 'Piutang Pinjaman',
                                      value: _formatRp(totalPiutang),
                                      icon: Icons.trending_up_rounded,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 32,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildHeroMetricItem(
                                      label: 'Jasa Admin SHU',
                                      value: _formatRp(pendapatanAdmin),
                                      icon: Icons.stars_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatPill(
                                icon: Icons.groups_rounded,
                                text: '$activeMembersCount Anggota Aktif',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatPill(
                                icon: Icons.handshake_rounded,
                                text: '$activeLoansCount Pinjaman Berjalan',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Sub-kartu Total Simpanan Anggota Sah (Persis Card 1B Website)
                  _buildCompactSimpananCard(totalSimpanan),

                  // Interactive Pill Bar Chart (Pertumbuhan Kas & Aset / Anggota Persis Website)
                  _buildDashboardPillChart(
                    activeMembersCount: activeMembersCount,
                    displayYear: displayYear,
                  ),

                  // Kartu Portofolio Pinjaman & Kolektibilitas NPL
                  _buildLoanPortfolioCard(totalPiutang, activeLoansCount),

                  const SizedBox(height: 20),

                  // 2. ANTREAN TUGAS & VERIFIKASI PENGURUS
                  const Text(
                    'Antrean Persetujuan & Verifikasi',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tindak lanjuti pengajuan anggota secara real-time seperti di Portal Website.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _buildQueueCard(
                          title: 'Calon Anggota',
                          count: _pendingMembers.length,
                          subtitle: 'Verifikasi KTP & Pokok',
                          icon: Icons.person_add_alt_1_rounded,
                          color: const Color(0xFF0284C7),
                          bgColor: const Color(0xFFE0F2FE),
                          onTap: () => _navigateToModule(
                            tab: 1,
                            subTab: 0,
                            filter: 'PENDING',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildQueueCard(
                          title: 'Approval Pinjaman',
                          count: _pendingLoans.length,
                          subtitle: 'Verifikasi & Pencairan',
                          icon: Icons.gavel_rounded,
                          color: const Color(0xFFD97706),
                          bgColor: const Color(0xFFFEF3C7),
                          onTap: () => _navigateToModule(
                            tab: 2,
                            subTab: 0,
                            filter: 'PENDING',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildQueueCard(
                          title: 'Setoran Simpanan',
                          count: _pendingSavings.length,
                          subtitle: 'Cek Bukti Transfer',
                          icon: Icons.receipt_long_rounded,
                          color: const Color(0xFF09A46E),
                          bgColor: const Color(0xFFE8F7F1),
                          onTap: () => _navigateToModule(
                            tab: 1,
                            subTab: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildQueueCard(
                          title: 'Bayar Angsuran',
                          count: _pendingPayments.length,
                          subtitle: 'Konfirmasi Cicilan',
                          icon: Icons.payments_rounded,
                          color: const Color(0xFF7C3AED),
                          bgColor: const Color(0xFFEDE9FE),
                          onTap: () => _navigateToModule(
                            tab: 2,
                            subTab: 0,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // 3. MODUL LENGKAP PORTAL PENGURUS (SAMA PERSIS DENGAN WEBSITE)
                  const Text(
                    'Modul Kerja Pengurus Koperasi',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),

                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.85,
                    children: [
                      _buildModuleIcon(
                        icon: Icons.groups_2_rounded,
                        label: 'Data Anggota',
                        color: const Color(0xFF09A46E),
                        onTap: () => _navigateToModule(tab: 1, subTab: 0, filter: 'ALL'),
                      ),
                      _buildModuleIcon(
                        icon: Icons.savings_rounded,
                        label: 'Simpanan',
                        color: const Color(0xFF059669),
                        onTap: () => _navigateToModule(tab: 1, subTab: 1),
                      ),
                      _buildModuleIcon(
                        icon: Icons.request_quote_rounded,
                        label: 'Pinjaman',
                        color: const Color(0xFFD97706),
                        onTap: () => _navigateToModule(tab: 2, subTab: 0, filter: 'ALL'),
                      ),
                      _buildModuleIcon(
                        icon: Icons.menu_book_rounded,
                        label: 'Buku Kas',
                        color: const Color(0xFF0284C7),
                        onTap: () => _navigateToModule(tab: 2, subTab: 1),
                      ),
                      _buildModuleIcon(
                        icon: Icons.inventory_2_rounded,
                        label: 'Inventaris',
                        color: const Color(0xFF4F46E5),
                        onTap: () => _navigateToModule(tab: 2, subTab: 2),
                      ),
                      _buildModuleIcon(
                        icon: Icons.campaign_rounded,
                        label: 'Siaran & CMS',
                        color: const Color(0xFFE11D48),
                        onTap: () => _navigateToModule(tab: 3),
                      ),
                      _buildModuleIcon(
                        icon: Icons.admin_panel_settings_rounded,
                        label: 'Pengurus',
                        color: const Color(0xFF0F766E),
                        onTap: () => _navigateToModule(tab: 4, subTab: 1),
                      ),
                      _buildModuleIcon(
                        icon: Icons.fact_check_rounded,
                        label: 'RAT & Audit',
                        color: const Color(0xFF334155),
                        onTap: () => _navigateToModule(tab: 4, subTab: 2),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // 4. PENGAJUAN PINJAMAN TERBARU YANG BUTUH KEPUTUSAN
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Pengajuan Pinjaman Terbaru',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _navigateToModule(tab: 2, subTab: 0, filter: 'ALL'),
                        child: const Text(
                          'Lihat Semua',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF09A46E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_loans.isEmpty)
                    _buildEmptyBox('Belum ada data pengajuan pinjaman.')
                  else
                    ..._loans.take(3).map((loan) => _buildLoanItemCard(loan)),

                  // 5. MUTASI KAS & TRANSAKSI TERAKHIR (PERSIS WEBSITE DASHBOARD)
                  _buildLatestCashSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // WIDGET PENDUKUNG DASHBOARD PERSIS WEBSITE
  // ========================================================
  Widget _buildCompactSimpananCard(int totalSimpanan) {
    return InkWell(
      onTap: () => _navigateToModule(tab: 1, subTab: 1),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE4EDE8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Simpanan Anggota Sah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _formatRp(totalSimpanan),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF111827),
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F7F1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF09A46E).withValues(alpha: 0.2)),
              ),
              child: Text(
                '${_savings.length} Mutasi',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF09A46E),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const List<String> _shortMonthsId = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MEI',
    'JUN',
    'JUL',
    'AGU',
    'SEP',
    'OKT',
    'NOV',
    'DES',
  ];

  List<String> _buildTrailingMonths(String endYm, [int count = 6]) {
    final parts = endYm.split('-');
    int year = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? DateTime.now().year;
    int month = int.tryParse(parts.length > 1 ? parts[1] : '') ?? DateTime.now().month;
    final list = <String>[];
    for (var i = 0; i < count; i++) {
      list.insert(0, '$year-${month.toString().padLeft(2, '0')}');
      month -= 1;
      if (month < 1) {
        month = 12;
        year -= 1;
      }
    }
    return list;
  }

  String _formatChartMonthLabel(String ym) {
    final parts = ym.split('-');
    final yStr = parts.isNotEmpty ? parts[0] : '';
    final mStr = parts.length > 1 ? parts[1] : '01';
    final mIdx = (int.tryParse(mStr) ?? 1) - 1;
    final mName = (mIdx >= 0 && mIdx < _shortMonthsId.length)
        ? _shortMonthsId[mIdx]
        : mStr;
    final yrShort = yStr.length >= 2 ? yStr.substring(yStr.length - 2) : yStr;
    return '$mName $yrShort';
  }

  String _formatAxisRp(double amount) {
    if (amount <= 0) return '0';
    if (amount >= 1000000) {
      final jt = amount / 1000000;
      final isWhole = (jt - jt.roundToDouble()).abs() < 0.0001;
      final text = isWhole
          ? jt.round().toString()
          : jt.toStringAsFixed(1).replaceAll('.', ',');
      return '${text}Jt';
    }
    return '${(amount / 1000).round()}Rb';
  }

  ({
    List<String> yAxis,
    List<({String label, double heightPct, String value, bool isPeak, String growth})> bars,
  }) _computeWebsiteSyncedChartData({required int activeMembersCount}) {
    final now = DateTime.now();
    final nowYm = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final currentYear = now.year;

    // 1. Saldo awal seluruh rekening kas & bank (identik dengan DashboardParts.tsx)
    double openingTotal = 0;
    if (_cashBankAccounts.isNotEmpty) {
      for (final acc in _cashBankAccounts) {
        openingTotal += _toInt(acc['openingBalance'] ?? acc['saldo_awal']).toDouble();
      }
    } else if (_overview['detailKasBank'] is List) {
      for (final raw in _overview['detailKasBank'] as List) {
        if (raw is Map) {
          openingTotal += _toInt(raw['saldo_awal'] ?? raw['openingBalance']).toDouble();
        }
      }
    }

    // 2. Kumpulkan event arus kas riil berdasarkan tanggal transaksi
    final cashEvents = <({String ym, int year, double delta})>[];
    if (_cashList.isNotEmpty) {
      for (final tx in _cashList) {
        final st = (tx['status'] ?? '').toString().toLowerCase();
        if (st == 'cancelled' || st == 'dibatalkan') continue;
        final dateStr = (tx['transactionDate'] ??
                tx['transaction_date'] ??
                tx['tanggal_transaksi'] ??
                '')
            .toString();
        if (dateStr.length < 7) continue;
        final dir = (tx['type'] ?? tx['direction'] ?? tx['arah_transaksi'] ?? '')
            .toString()
            .toUpperCase();
        if (dir == 'TRANSFER' || dir == 'MUTASI') continue;
        final amt = _toInt(tx['amount'] ?? tx['nominal']).toDouble();
        final delta = (dir == 'INCOME' || dir == 'IN' || dir == 'MASUK')
            ? amt
            : ((dir == 'OUT' || dir == 'EXPENSE' || dir == 'KELUAR') ? -amt : 0.0);
        if (delta != 0) {
          cashEvents.add((
            ym: dateStr.substring(0, 7),
            year: int.tryParse(dateStr.substring(0, 4)) ?? currentYear,
            delta: delta,
          ));
        }
      }
    } else if (_savings.isNotEmpty) {
      for (final s in _savings) {
        final st = (s['status'] ?? 'diterima').toString().toLowerCase();
        if (!['confirmed', 'diterima', 'verified', 'accepted'].contains(st)) continue;
        final dateStr = (s['transactionDate'] ??
                s['tanggal_pembayaran'] ??
                s['created_at'] ??
                '')
            .toString();
        if (dateStr.length < 7) continue;
        final isTarik =
            (s['transactionKind'] ?? s['jenis_transaksi'] ?? 'setor')
                    .toString()
                    .toLowerCase() ==
                'tarik';
        final amt = _toInt(s['amount'] ?? s['nominal']).toDouble();
        if (amt != 0) {
          cashEvents.add((
            ym: dateStr.substring(0, 7),
            year: int.tryParse(dateStr.substring(0, 4)) ?? currentYear,
            delta: isTarik ? -amt : amt,
          ));
        }
      }
    }

    if (_dashboardChartMetric == 'finance') {
      if (_dashboardChartPeriod == 'monthly') {
        final latestEventYm = cashEvents.isNotEmpty
            ? cashEvents
                .map((e) => e.ym)
                .reduce((a, b) => a.compareTo(b) > 0 ? a : b)
            : nowYm;
        final months = _buildTrailingMonths(latestEventYm, 6);
        final values = months.map((ym) {
          var sum = openingTotal;
          for (final e in cashEvents) {
            if (e.ym.compareTo(ym) <= 0) sum += e.delta;
          }
          return math.max(0.0, sum);
        }).toList();

        final maxVal = values.fold(0.0, math.max);
        final unit = maxVal >= 100000000
            ? 50000000.0
            : (maxVal >= 15000000 ? 5000000.0 : 1000000.0);
        final yMax = maxVal > 0
            ? math.max(((maxVal * 1.15) / unit).ceil() * unit, unit)
            : 5000000.0;

        final lastVal = values.isNotEmpty ? values.last : 0.0;
        final prevVal = values.length >= 2 ? values[values.length - 2] : 0.0;
        final growthPct = prevVal > 0
            ? ((lastVal - prevVal) / prevVal) * 100
            : (lastVal > 0 ? 100.0 : 0.0);
        final growthLabel =
            '${growthPct >= 0 ? '+' : ''}${growthPct.toStringAsFixed(1)}%';

        return (
          yAxis: [
            _formatAxisRp(yMax),
            _formatAxisRp(yMax * 0.8),
            _formatAxisRp(yMax * 0.6),
            _formatAxisRp(yMax * 0.4),
            _formatAxisRp(yMax * 0.2),
            '0',
          ],
          bars: List.generate(months.length, (i) {
            final val = values[i];
            return (
              label: _formatChartMonthLabel(months[i]),
              heightPct: (yMax > 0 && val > 0)
                  ? (math.max(((val / yMax) * 90).round(), 8) / 100.0)
                  : 0.0,
              value: _formatRp(val.round()),
              isPeak: i == months.length - 1,
              growth: growthLabel,
            );
          }),
        );
      }

      // Finance Tahunan
      final yearSet = <int>{...cashEvents.map((e) => e.year), currentYear};
      final sortedYears = yearSet.toList()..sort();
      final years = sortedYears.length >= 2
          ? sortedYears.sublist(math.max(0, sortedYears.length - 4))
          : [currentYear - 1, currentYear];

      final values = years.map((yr) {
        var sum = openingTotal;
        for (final e in cashEvents) {
          if (e.year <= yr) sum += e.delta;
        }
        return math.max(0.0, sum);
      }).toList();

      final maxVal = values.fold(0.0, math.max);
      final unit = maxVal >= 100000000
          ? 50000000.0
          : (maxVal >= 15000000 ? 5000000.0 : 1000000.0);
      final yMax = maxVal > 0
          ? math.max(((maxVal * 1.15) / unit).ceil() * unit, unit)
          : 5000000.0;

      final lastVal = values.isNotEmpty ? values.last : 0.0;
      final prevVal = values.length >= 2 ? values[values.length - 2] : 0.0;
      final yoyPct = prevVal > 0
          ? ((lastVal - prevVal) / prevVal) * 100
          : (lastVal > 0 ? 100.0 : 0.0);
      final yoyLabel = '${yoyPct >= 0 ? '+' : ''}${yoyPct.toStringAsFixed(1)}% YoY';

      return (
        yAxis: [
          _formatAxisRp(yMax),
          _formatAxisRp(yMax * 0.8),
          _formatAxisRp(yMax * 0.6),
          _formatAxisRp(yMax * 0.4),
          _formatAxisRp(yMax * 0.2),
          '0',
        ],
        bars: List.generate(years.length, (i) {
          final val = values[i];
          return (
            label: '${years[i]}',
            heightPct: (yMax > 0 && val > 0)
                ? (math.max(((val / yMax) * 92).round(), 8) / 100.0)
                : 0.0,
            value: _formatRp(val.round()),
            isPeak: i == years.length - 1,
            growth: yoyLabel,
          );
        }),
      );
    }

    // Mode "members": hitung anggota aktif riil berdasarkan tanggal aktivasi / pendaftaran
    final activeMemberDates = <({String ym, int year})>[];
    var totalPending = 0;
    for (final m in _members) {
      final st = (m['status_keanggotaan'] ?? m['status'] ?? '')
          .toString()
          .toLowerCase()
          .trim();
      if (st == 'active' || st == 'aktif') {
        final dStr = (m['diaktifkan_pada'] ??
                m['tanggal_daftar'] ??
                m['joinedDate'] ??
                m['created_at'] ??
                '2025-01-02')
            .toString();
        if (dStr.length >= 7) {
          activeMemberDates.add((
            ym: dStr.substring(0, 7),
            year: int.tryParse(dStr.substring(0, 4)) ?? currentYear,
          ));
        }
      } else if (st == 'pending_verification' ||
          st == 'menunggu_verifikasi' ||
          st == 'payment_pending' ||
          st == 'menunggu_sp') {
        totalPending++;
      }
    }

    if (_dashboardChartPeriod == 'monthly') {
      final latestCashYm = cashEvents.isNotEmpty
          ? cashEvents.map((e) => e.ym).reduce((a, b) => a.compareTo(b) > 0 ? a : b)
          : '';
      final latestMemberYm = activeMemberDates.isNotEmpty
          ? activeMemberDates
              .map((m) => m.ym)
              .reduce((a, b) => a.compareTo(b) > 0 ? a : b)
          : nowYm;
      final anchorYm = latestCashYm.compareTo(latestMemberYm) > 0
          ? latestCashYm
          : latestMemberYm;
      final months = _buildTrailingMonths(anchorYm, 6);
      final counts = months.map((ym) {
        if (activeMemberDates.isEmpty) return activeMembersCount;
        return activeMemberDates.where((m) => m.ym.compareTo(ym) <= 0).length;
      }).toList();

      final maxMem = [...counts, activeMembersCount, 1].reduce(math.max);
      final ceilMem = math.max(((maxMem + 5) / 10).ceil() * 10, 10);
      final growthBadge = totalPending > 0
          ? '+$totalPending Calon'
          : '$activeMembersCount Aktif';

      return (
        yAxis: [
          '$ceilMem',
          '${(ceilMem * 0.8).round()}',
          '${(ceilMem * 0.6).round()}',
          '${(ceilMem * 0.4).round()}',
          '${(ceilMem * 0.2).round()}',
          '0',
        ],
        bars: List.generate(months.length, (i) {
          final val = counts[i];
          return (
            label: _formatChartMonthLabel(months[i]),
            heightPct: val > 0
                ? (math.max(((val / ceilMem) * 92).round(), 8) / 100.0)
                : 0.0,
            value: '$val Anggota Aktif',
            isPeak: i == months.length - 1,
            growth: growthBadge,
          );
        }),
      );
    }

    // Members Tahunan
    final yearSet = <int>{...activeMemberDates.map((m) => m.year), currentYear};
    final sortedYears = yearSet.toList()..sort();
    final years = sortedYears.length >= 2
        ? sortedYears.sublist(math.max(0, sortedYears.length - 4))
        : [currentYear - 1, currentYear];
    final counts = years.map((yr) {
      if (activeMemberDates.isEmpty) return activeMembersCount;
      return activeMemberDates.where((m) => m.year <= yr).length;
    }).toList();

    final maxMem = [...counts, activeMembersCount, 1].reduce(math.max);
    final ceilMem = math.max(((maxMem + 5) / 10).ceil() * 10, 10);
    final lastMem = counts.isNotEmpty ? counts.last : 0;
    final prevMem = counts.length >= 2 ? counts[counts.length - 2] : 0;
    final yoyMemPct = prevMem > 0
        ? ((lastMem - prevMem) / prevMem) * 100
        : (lastMem > 0 ? 100.0 : 0.0);
    final yoyMemLabel =
        '${yoyMemPct >= 0 ? '+' : ''}${yoyMemPct.toStringAsFixed(1)}% YoY';

    return (
      yAxis: [
        '$ceilMem',
        '${(ceilMem * 0.8).round()}',
        '${(ceilMem * 0.6).round()}',
        '${(ceilMem * 0.4).round()}',
        '${(ceilMem * 0.2).round()}',
        '0',
      ],
      bars: List.generate(years.length, (i) {
        final val = counts[i];
        return (
          label: '${years[i]}',
          heightPct: val > 0
              ? (math.max(((val / ceilMem) * 92).round(), 8) / 100.0)
              : 0.0,
          value: '$val Anggota Aktif',
          isPeak: i == years.length - 1,
          growth: yoyMemLabel,
        );
      }),
    );
  }

  Widget _buildDashboardPillChart({
    required int activeMembersCount,
    required int displayYear,
  }) {
    final isFinance = _dashboardChartMetric == 'finance';
    final isMonthly = _dashboardChartPeriod == 'monthly';
    final chart = _computeWebsiteSyncedChartData(
      activeMembersCount: activeMembersCount,
    );
    final bars = chart.bars;
    final yAxis = chart.yAxis;
    final selectedIdx = (_selectedChartBarIndex != null &&
            _selectedChartBarIndex! >= 0 &&
            _selectedChartBarIndex! < bars.length)
        ? _selectedChartBarIndex!
        : (bars.isNotEmpty ? bars.length - 1 : 0);
    final selectedBar = bars.isNotEmpty ? bars[selectedIdx] : null;

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4EDE8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F6F4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isFinance ? Icons.credit_card_rounded : Icons.groups_rounded,
                  size: 17,
                  color: isFinance ? const Color(0xFF111827) : const Color(0xFF09A46E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFinance
                          ? 'Pertumbuhan Kas & Aset'
                          : 'Pertumbuhan Anggota Koperasi',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      isFinance
                          ? 'Komparasi likuiditas tahun buku $displayYear'
                          : 'Akumulasi $activeMembersCount anggota aktif',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Dual Toggle Switches matching Website (Keuangan|Anggota & Bulanan|Tahunan)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F6F4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildChartToggleChip(
                      label: 'Keuangan',
                      selected: isFinance,
                      onTap: () => setState(() {
                        _dashboardChartMetric = 'finance';
                        _selectedChartBarIndex = null;
                      }),
                    ),
                    _buildChartToggleChip(
                      label: 'Anggota',
                      selected: !isFinance,
                      onTap: () => setState(() {
                        _dashboardChartMetric = 'members';
                        _selectedChartBarIndex = null;
                      }),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F6F4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildChartToggleChip(
                      label: 'Bulanan',
                      selected: isMonthly,
                      onTap: () => setState(() {
                        _dashboardChartPeriod = 'monthly';
                        _selectedChartBarIndex = null;
                      }),
                    ),
                    _buildChartToggleChip(
                      label: 'Tahunan',
                      selected: !isMonthly,
                      onTap: () => setState(() {
                        _dashboardChartPeriod = 'annually';
                        _selectedChartBarIndex = null;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (selectedBar != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FBF9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE4EDE8)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF09A46E),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${selectedBar.label}: ${selectedBar.value}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    selectedBar.growth,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF09A46E),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Y-Axis + Pill Bars matching Website DashboardParts.tsx
          SizedBox(
            height: 156,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Y-Axis Scale Labels
                SizedBox(
                  width: 38,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 22),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: yAxis
                          .map(
                            (yLabel) => Text(
                              yLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF9CA3AF),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Bars Area + Subtle Grid Lines
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        top: 24,
                        bottom: 22,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            6,
                            (_) => Divider(
                              height: 1,
                              thickness: 1,
                              color: const Color(0xFFE4EDE8).withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(bars.length, (i) {
                          final b = bars[i];
                          final isSelected = i == selectedIdx;
                          final barHeight = 110.0 * b.heightPct;

                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedChartBarIndex = i),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    SizedBox(
                                      height: 20,
                                      child: b.isPeak
                                          ? Align(
                                              alignment: Alignment.bottomCenter,
                                              child: Container(
                                                margin: const EdgeInsets.only(bottom: 3),
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF09A46E),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    b.growth,
                                                    maxLines: 1,
                                                    style: const TextStyle(
                                                      fontSize: 8,
                                                      fontWeight: FontWeight.w800,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                    SizedBox(
                                      height: 110,
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 300),
                                          width: 26,
                                          height: barHeight,
                                          decoration: BoxDecoration(
                                            color: (b.isPeak || isSelected)
                                                ? const Color(0xFF09A46E)
                                                : const Color(0xFF86BFA7).withValues(alpha: 0.85),
                                            borderRadius: BorderRadius.circular(13),
                                            gradient: b.isPeak
                                                ? const LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      Color(0xFF31B285),
                                                      Color(0xFF09A46E),
                                                    ],
                                                  )
                                                : null,
                                          ),
                                          child: (b.isPeak && barHeight >= 16)
                                              ? Align(
                                                  alignment: Alignment.topCenter,
                                                  child: Container(
                                                    width: 8,
                                                    height: 8,
                                                    margin: const EdgeInsets.only(top: 5),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF09A46E),
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: Colors.white,
                                                        width: 1.5,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SizedBox(
                                      height: 16,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          b.label,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: (b.isPeak || isSelected)
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: (b.isPeak || isSelected)
                                                ? const Color(0xFF09A46E)
                                                : const Color(0xFF6B7280),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartToggleChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF09A46E) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }

  Widget _buildLoanPortfolioCard(int totalPiutang, int activeLoansCount) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4EDE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text(
                  'Portofolio Pinjaman & Kolektibilitas',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                fit: FlexFit.loose,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F7F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Kolektibilitas 1 (Lancar)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF09A46E),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sisa Piutang Berjalan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _formatRp(totalPiutang),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Tingkat NPL / Macet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '0.0% (Aman RAT)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF09A46E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLatestCashSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Mutasi Kas & Transaksi Terakhir',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ),
            TextButton(
              onPressed: () => _navigateToModule(tab: 2, subTab: 1),
              child: const Text(
                'Buku Kas',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF09A46E),
                ),
              ),
            ),
          ],
        ),
        if (_cashList.isEmpty)
          _buildEmptyBox('Belum ada transaksi kas yang dicatat.')
        else
          ..._cashList.take(3).map((c) {
            final type = c['type']?.toString().toUpperCase() ?? 'INCOME';
            final isTransfer = type == 'TRANSFER' || type == 'MUTASI';
            final isIncome = type == 'INCOME' || type == 'IN';
            final ref = c['referenceNumber']?.toString() ?? c['reference_number']?.toString() ?? '-';
            final desc = c['description']?.toString() ?? 'Transaksi Kas';
            final date = c['transactionDate']?.toString() ?? c['transaction_date']?.toString() ?? '-';
            final amount = _toInt(c['amount']);
            final source = c['source']?.toString() ?? 'KAS_TUNAI';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE4EDE8)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isTransfer
                          ? const Color(0xFFFEF3C7)
                          : (isIncome ? const Color(0xFFE8F7F1) : const Color(0xFFFFEBEB)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isTransfer
                          ? Icons.swap_horiz_rounded
                          : (isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded),
                      size: 17,
                      color: isTransfer
                          ? const Color(0xFFD97706)
                          : (isIncome ? const Color(0xFF09A46E) : const Color(0xFFE11D48)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$date • $ref • ${source == 'BANK' ? 'Bank' : 'Kas Tunai'}',
                          style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isTransfer ? '⇄ ' : (isIncome ? '+' : '-')}${_formatRp(amount)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isTransfer
                          ? const Color(0xFFD97706)
                          : (isIncome ? const Color(0xFF09A46E) : const Color(0xFFE11D48)),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildHeroMetricItem({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: const Color(0xFFA7F3D0)),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color: Colors.white.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildStatPill({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: const Color(0xFFE5C158)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueCard({
    required String title,
    required int count,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: count > 0 ? color : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: count > 0 ? Colors.white : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleIcon({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAB 2: MANAJEMEN ANGGOTA & VERIFIKASI SIMPANAN
  // ==========================================
  Widget _buildMembersAndSavingsTab({
    bool showBack = false,
    BuildContext? routeContext,
  }) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: Color(0xFF0F172A),
                ),
                onPressed: () => Navigator.of(routeContext ?? context).pop(),
              )
            : null,
        title: const Text(
          'Manajemen Anggota & Simpanan',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadAllOfficerData,
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF09A46E)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: _buildSegmentBtn(
                    label: 'Anggota (${_members.length})',
                    selected: _memberSavingSubTab == 0,
                    onTap: () => setState(() => _memberSavingSubTab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildSegmentBtn(
                    label: 'Simpanan (${_savings.length})',
                    selected: _memberSavingSubTab == 1,
                    onTap: () => setState(() => _memberSavingSubTab = 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFF09A46E),
        onRefresh: _loadAllOfficerData,
        child: _memberSavingSubTab == 0
            ? _buildMembersListBody()
            : _buildSavingsVerificationBody(),
      ),
    );
  }

  Widget _buildMembersListBody() {
    final filtered = _members.where((m) {
      final status = (m['status']?.toString().toUpperCase() ?? '');
      final isPokokPaid = m['isSimpananPokokPaid'] == true;
      if (_memberFilter == 'PENDING' && (status == 'ACTIVE' && isPokokPaid)) {
        return false;
      }
      if (_memberFilter == 'ACTIVE' && status != 'ACTIVE') {
        return false;
      }
      if (_memberSearch.isNotEmpty) {
        final q = _memberSearch.toLowerCase();
        final name = (m['fullName'] ?? '').toString().toLowerCase();
        final nik = (m['nik'] ?? '').toString().toLowerCase();
        final num = (m['memberNumber'] ?? '').toString().toLowerCase();
        return name.contains(q) || nik.contains(q) || num.contains(q);
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Search & Filter Bar
        TextField(
          onChanged: (v) => setState(() => _memberSearch = v),
          decoration: InputDecoration(
            hintText: 'Cari nama anggota, NIK, atau nomor anggota...',
            hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
            prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip(
                label: 'Semua',
                selected: _memberFilter == 'ALL',
                onTap: () => setState(() => _memberFilter = 'ALL'),
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Perlu Tindakan (${_pendingMembers.length})',
                selected: _memberFilter == 'PENDING',
                onTap: () => setState(() => _memberFilter = 'PENDING'),
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Aktif Resmi',
                selected: _memberFilter == 'ACTIVE',
                onTap: () => setState(() => _memberFilter = 'ACTIVE'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          _buildEmptyBox('Tidak ada anggota yang sesuai filter.')
        else
          ...filtered.map((m) {
            final id = m['id']?.toString() ?? '';
            final name = m['fullName']?.toString() ?? 'Anggota';
            final memberNo = m['memberNumber']?.toString() ?? 'CALON ANGGOTA';
            final nik = m['nik']?.toString() ?? '-';
            final phone = m['phone']?.toString() ?? '-';
            final address = m['address']?.toString() ?? '-';
            final occupation = m['occupation']?.toString() ?? 'Purna PMI';
            final status = (m['status']?.toString().toUpperCase() ?? 'PENDING_VERIFICATION');
            final isVerified = status == 'ACTIVE';
            final isPokokPaid = m['isSimpananPokokPaid'] == true;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFE8F7F1),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'A',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF09A46E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '$memberNo • NIK: $nik',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isVerified
                              ? const Color(0xFFE8F7F1)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isVerified ? 'AKTIF' : 'MENUNGGU VERIFIKASI',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: isVerified
                                ? const Color(0xFF09A46E)
                                : const Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$occupation • $address • Telp: $phone',
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        isPokokPaid ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                        size: 15,
                        color: isPokokPaid ? const Color(0xFF059669) : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isPokokPaid
                            ? 'Tier Akses: Aktif (Pokok+Wajib: ${_formatRp(_toInt(m['totalPokokWajib'] ?? m['simpananPokokPaidAmount']))})'
                            : 'Aktivasi Awal Minimal Rp 100.000 (Belum Aktif)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isPokokPaid ? const Color(0xFF059669) : const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!isVerified &&
                          ['ketua', 'sekretaris', 'admin']
                              .contains(widget.appState.userRole.toLowerCase()))
                        ElevatedButton.icon(
                          onPressed: () async {
                            final res = await _api.verifyMemberAccount(id);
                            if (!mounted) return;
                            if (res['success'] == true) {
                              TopNotification.success(context, res['message']);
                              _loadAllOfficerData();
                            } else {
                              TopNotification.error(context, res['message']);
                            }
                          },
                          icon: const Icon(Icons.verified_rounded, size: 15),
                          label: const Text(
                            'Verifikasi KTP',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF09A46E),
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                        ),
                      if ((!isPokokPaid ||
                              _toInt(m['totalPokokWajib'] ?? m['simpananPokokPaidAmount']) < 1000000) &&
                          ['ketua', 'bendahara', 'admin']
                              .contains(widget.appState.userRole.toLowerCase()))
                        OutlinedButton.icon(
                          onPressed: () async {
                            await _showActivationTierDialog(id, name);
                          },
                          icon: const Icon(Icons.paid_rounded, size: 15),
                          label: Text(
                            isPokokPaid ? 'Tambah Pokok/Tier' : 'Aktivasi (≥100rb)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF09A46E),
                            side: const BorderSide(color: Color(0xFF09A46E)),
                          ),
                        ),
                      if (['ketua', 'bendahara', 'sekretaris', 'admin'].contains(widget.appState.userRole.toLowerCase()))
                        OutlinedButton.icon(
                          onPressed: () => _showDeleteMemberDialog(id, name),
                          icon: const Icon(Icons.person_remove_outlined, size: 15),
                          label: const Text(
                            'Hapus',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFE11D48),
                            side: const BorderSide(color: Color(0xFFFDA4AF)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showActivationTierDialog(String memberId, String memberName) async {
    int selectedAmount = 100000;
    String selectedSource = 'BANK';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Aktivasi / Setor Pokok\n$memberName', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pilih Tier Nominal:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('100rb (Simwa)'),
                    selected: selectedAmount == 100000,
                    onSelected: (_) => setS(() => selectedAmount = 100000),
                  ),
                  ChoiceChip(
                    label: const Text('500rb (Pinjaman)'),
                    selected: selectedAmount == 500000,
                    onSelected: (_) => setS(() => selectedAmount = 500000),
                  ),
                  ChoiceChip(
                    label: const Text('1Jt (Semua Fitur)'),
                    selected: selectedAmount == 1000000,
                    onSelected: (_) => setS(() => selectedAmount = 1000000),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Bank / Transfer'),
                    selected: selectedSource == 'BANK',
                    onSelected: (_) => setS(() => selectedSource = 'BANK'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Kas Tunai'),
                    selected: selectedSource == 'KAS_TUNAI',
                    onSelected: (_) => setS(() => selectedSource = 'KAS_TUNAI'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF09A46E), foregroundColor: Colors.white),
              child: const Text('Konfirmasi'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final res = await _api.confirmMemberSimpananPokok(memberId, amount: selectedAmount, source: selectedSource);
    if (!mounted) return;
    if (res['success'] == true) {
      TopNotification.success(context, res['message']);
      _loadAllOfficerData();
    } else {
      TopNotification.error(context, res['message']);
    }
  }

  Future<void> _showDeleteMemberDialog(String memberId, String memberName) async {
    final reasonCtrl = TextEditingController(text: 'Anggota keluar / mengundurkan diri');
    String selectedSource = 'BANK';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Keluarkan / Hapus Anggota', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mengeluarkan $memberName akan mengembalikan Simpanan Pokok & Wajib miliknya dan mengurangi saldo kas koperasi.',
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Alasan Keluar', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Bank'),
                    selected: selectedSource == 'BANK',
                    onSelected: (_) => setS(() => selectedSource = 'BANK'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Kas Tunai'),
                    selected: selectedSource == 'KAS_TUNAI',
                    onSelected: (_) => setS(() => selectedSource = 'KAS_TUNAI'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE11D48), foregroundColor: Colors.white),
              child: const Text('Hapus & Kembalikan'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final res = await _api.deleteMember(memberId, source: selectedSource, reason: reasonCtrl.text.trim());
    if (!mounted) return;
    if (res['success'] == true) {
      TopNotification.success(context, res['message']);
      _loadAllOfficerData();
    } else {
      TopNotification.error(context, res['message']);
    }
  }

  Future<void> _showCreateOrEditSavingDialog({Map<String, dynamic>? existing}) async {
    final canCrud = ['ketua', 'bendahara', 'admin'].contains(widget.appState.userRole.toLowerCase());
    if (!canCrud) {
      TopNotification.warning(context, 'Hanya Bendahara atau Ketua yang dapat mengubah simpanan anggota.');
      return;
    }
    String selectedMemberId = _members.isNotEmpty ? (_members.first['id']?.toString() ?? '') : '';
    String selectedType = (existing?['type']?.toString().toUpperCase() ?? 'WAJIB');
    if (!['POKOK', 'WAJIB', 'SUKARELA'].contains(selectedType)) selectedType = 'WAJIB';
    final amountCtrl = TextEditingController(text: existing != null ? _toInt(existing['amount']).toString() : '500000');
    final notesCtrl = TextEditingController(text: existing?['notes']?.toString() ?? '');
    String selectedSource = 'BANK';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null ? 'Catat Simpanan Anggota (Bendahara)' : 'Edit Simpanan Anggota',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (existing == null && _members.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    value: selectedMemberId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Pilih Anggota', border: OutlineInputBorder()),
                    items: _members
                        .map((m) => DropdownMenuItem(
                              value: m['id'].toString(),
                              child: Text('${m['fullName'] ?? m['full_name']}', overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => selectedMemberId = v ?? selectedMemberId),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 6,
                  children: ['POKOK', 'WAJIB', 'SUKARELA']
                      .map((tp) => ChoiceChip(
                            label: Text(tp),
                            selected: selectedType == tp,
                            onSelected: (_) => setS(() => selectedType = tp),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nominal (Rp)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Catatan (mis. situasional 500rb)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Bank'),
                      selected: selectedSource == 'BANK',
                      onSelected: (_) => setS(() => selectedSource = 'BANK'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Kas Tunai'),
                      selected: selectedSource == 'KAS_TUNAI',
                      onSelected: (_) => setS(() => selectedSource = 'KAS_TUNAI'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF09A46E), foregroundColor: Colors.white),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final nominal = int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (nominal < 1000) {
      TopNotification.warning(context, 'Minimal nominal Rp 1.000');
      return;
    }
    final res = existing == null
        ? await _api.createAdminSaving(
            memberId: selectedMemberId,
            type: selectedType,
            amount: nominal,
            source: selectedSource,
            notes: notesCtrl.text.trim(),
          )
        : await _api.updateAdminSaving(
            existing['id'].toString(),
            type: selectedType,
            amount: nominal,
            source: selectedSource,
            notes: notesCtrl.text.trim(),
          );
    if (!mounted) return;
    if (res['success'] == true) {
      TopNotification.success(context, res['message']);
      _loadAllOfficerData();
    } else {
      TopNotification.error(context, res['message']);
    }
  }

  Widget _buildSavingsVerificationBody() {
    final canCrud = ['ketua', 'bendahara', 'admin'].contains(widget.appState.userRole.toLowerCase());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (canCrud) ...[
          ElevatedButton.icon(
            onPressed: () => _showCreateOrEditSavingDialog(),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            label: const Text('Catat Simpanan Anggota (Bendahara CRUD)', style: TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF09A46E),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_savings.isEmpty)
          _buildEmptyBox('Belum ada mutasi atau setoran simpanan anggota.')
        else
          ..._savings.map((s) {
            final id = s['id']?.toString() ?? '';
            final memberName = s['memberName']?.toString() ?? 'Anggota';
            final memberNo = s['memberNumber']?.toString() ?? '-';
            final type = s['type']?.toString().toUpperCase() ?? 'SUKARELA';
            final amount = _toInt(s['amount']);
            final status = s['status']?.toString().toUpperCase() ?? 'CONFIRMED';
            final date = s['transactionDate']?.toString() ?? '-';
            final notes = s['notes']?.toString() ?? '';
            final isPending = status == 'PENDING' || status == 'PENDING_VERIFIKASI';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isPending ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F7F1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'SIMPANAN $type',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF09A46E),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isPending
                              ? const Color(0xFFFEF3C7)
                              : (status == 'CONFIRMED'
                                  ? const Color(0xFFE8F7F1)
                                  : const Color(0xFFFFE4E6)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: isPending
                                ? const Color(0xFFD97706)
                                : (status == 'CONFIRMED'
                                    ? const Color(0xFF059669)
                                    : const Color(0xFFE11D48)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              memberName,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '$memberNo • $date',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _formatRp(amount),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF09A46E),
                        ),
                      ),
                    ],
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      notes,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                    ),
                  ],
                  if (!isPending && canCrud && ['POKOK', 'WAJIB', 'SUKARELA'].contains(type)) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _showCreateOrEditSavingDialog(existing: s),
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text('Edit', style: TextStyle(fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF075D20),
                            side: const BorderSide(color: Color(0xFF075D20)),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (isPending && canCrud) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final res = await _api.verifySavingTransaction(
                                id,
                                isApproved: true,
                              );
                              if (!mounted) return;
                              if (res['success'] == true) {
                                TopNotification.success(context, res['message']);
                                _loadAllOfficerData();
                              } else {
                                TopNotification.error(context, res['message']);
                              }
                            },
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                            label: const Text(
                              'Setujui Setoran',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF09A46E),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () async {
                            final res = await _api.verifySavingTransaction(
                              id,
                              isApproved: false,
                              rejectionReason: 'Bukti transfer belum sesuai.',
                            );
                            if (!mounted) return;
                            if (res['success'] == true) {
                              TopNotification.info(context, 'Setoran ditolak.');
                              _loadAllOfficerData();
                            } else {
                              TopNotification.error(context, res['message']);
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFE11D48),
                            side: const BorderSide(color: Color(0xFFE11D48)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Tolak',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  // ==========================================
  // TAB 3: PINJAMAN, BUKU KAS & INVENTARIS
  // ==========================================
  Widget _buildLoansAndCashTab({
    bool showBack = false,
    BuildContext? routeContext,
  }) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: Color(0xFF0F172A),
                ),
                onPressed: () => Navigator.of(routeContext ?? context).pop(),
              )
            : null,
        title: const Text(
          'Pinjaman, Buku Kas & Inventaris',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          if (_loanCashSubTab == 1 &&
              ['ketua', 'bendahara', 'admin']
                  .contains(widget.appState.userRole.toLowerCase()))
            TextButton.icon(
              onPressed: _showAddCashDialog,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 17, color: Color(0xFF09A46E)),
              label: const Text(
                'Catat Kas',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
              ),
            ),
          if (_loanCashSubTab == 2 &&
              ['ketua', 'bendahara', 'admin']
                  .contains(widget.appState.userRole.toLowerCase()))
            TextButton.icon(
              onPressed: _showAddInventoryDialog,
              icon: const Icon(Icons.add_box_outlined, size: 17, color: Color(0xFF09A46E)),
              label: const Text(
                'Tambah Aset',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: _buildSegmentBtn(
                    label: 'Pinjaman (${_loans.length})',
                    selected: _loanCashSubTab == 0,
                    onTap: () => setState(() => _loanCashSubTab = 0),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildSegmentBtn(
                    label: 'Buku Kas (${_cashList.length})',
                    selected: _loanCashSubTab == 1,
                    onTap: () => setState(() => _loanCashSubTab = 1),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildSegmentBtn(
                    label: 'Inventaris (${_inventoryList.length})',
                    selected: _loanCashSubTab == 2,
                    onTap: () => setState(() => _loanCashSubTab = 2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFF09A46E),
        onRefresh: _loadAllOfficerData,
        child: _loanCashSubTab == 0
            ? _buildLoansApprovalBody()
            : (_loanCashSubTab == 1 ? _buildCashBookBody() : _buildInventoryBody()),
      ),
    );
  }

  Widget _buildLoansApprovalBody() {
    final filteredLoans = _loans.where((l) {
      final st = (l['status']?.toString().toUpperCase() ?? '');
      if (_loanFilter == 'PENDING') {
        return st == 'SUBMITTED' ||
            st == 'PENDING' ||
            st == 'VERIFIED_BENDAHARA' ||
            st == 'APPROVED';
      }
      if (_loanFilter == 'ACTIVE') {
        return st == 'ACTIVE';
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip(
                label: 'Semua Pinjaman',
                selected: _loanFilter == 'ALL',
                onTap: () => setState(() => _loanFilter = 'ALL'),
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Butuh Keputusan (${_pendingLoans.length})',
                selected: _loanFilter == 'PENDING',
                onTap: () => setState(() => _loanFilter = 'PENDING'),
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Berjalan',
                selected: _loanFilter == 'ACTIVE',
                onTap: () => setState(() => _loanFilter = 'ACTIVE'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filteredLoans.isEmpty)
          _buildEmptyBox('Tidak ada data pinjaman pada kategori ini.')
        else
          ...filteredLoans.map((loan) => _buildLoanItemCard(loan)),

        if (_pendingPayments.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Verifikasi Bukti Pembayaran Angsuran',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          ..._pendingPayments.map((p) {
            final payId = p['id']?.toString() ?? '';
            final memberName = p['memberName']?.toString() ?? 'Anggota';
            final amount = _toInt(p['amount']);
            final monthNo = p['monthNumber']?.toString() ?? '1';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD97706)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$memberName (Cicilan Ke-$monthNo)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          _formatRp(amount),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF09A46E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (['ketua', 'bendahara', 'admin']
                      .contains(widget.appState.userRole.toLowerCase()))
                    ElevatedButton(
                      onPressed: () async {
                        final res = await _api.verifyLoanPayment(payId, isApproved: true);
                        if (!mounted) return;
                        if (res['success'] == true) {
                          TopNotification.success(context, res['message']);
                          _loadAllOfficerData();
                        } else {
                          TopNotification.error(context, res['message']);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF09A46E),
                        foregroundColor: Colors.white,
                        elevation: 0,
                      ),
                      child: const Text('Setujui', style: TextStyle(fontSize: 11.5)),
                    ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildLoanItemCard(Map<String, dynamic> loan) {
    final id = loan['id']?.toString() ?? '';
    final memberName = loan['memberName']?.toString() ?? 'Anggota';
    final loanNo = loan['loanNumber']?.toString() ?? '-';
    final purpose = loan['purpose']?.toString() ?? 'Modal Usaha Mikro';
    final amount = _toInt(loan['amount']);
    final tenor = loan['tenorMonths']?.toString() ?? '3';
    final monthly = _toInt(loan['monthlyInstallment']);
    final status = (loan['status']?.toString().toUpperCase() ?? 'SUBMITTED');
    final aiRec = loan['aiRecommendation'] as Map<String, dynamic>?;
    final aiScore = aiRec?['feasibilityScore']?.toString();

    final isSubmitted = status == 'SUBMITTED' || status == 'PENDING';
    final isVerifiedBendahara = status == 'VERIFIED_BENDAHARA';
    final isApprovedKetua = status == 'APPROVED';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                loanNo,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: status == 'ACTIVE'
                      ? const Color(0xFFE8F7F1)
                      : (status == 'REJECTED'
                          ? const Color(0xFFFFE4E6)
                          : const Color(0xFFFEF3C7)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: status == 'ACTIVE'
                        ? const Color(0xFF09A46E)
                        : (status == 'REJECTED'
                            ? const Color(0xFFE11D48)
                            : const Color(0xFFD97706)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            memberName,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          Text(
            purpose,
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pokok Pinjaman', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                    Text(
                      _formatRp(amount),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tenor & Cicilan', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                    Text(
                      '$tenor Bln • ${_formatRp(monthly)}/bln',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
                if (aiScore != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F7F1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'AI: $aiScore/100',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF09A46E),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Action buttons for Ketua / Bendahara / Admin (Pengawas read-only)
          if (['ketua', 'bendahara', 'admin']
                  .contains(widget.appState.userRole.toLowerCase()) &&
              (isSubmitted ||
                  isVerifiedBendahara ||
                  isApprovedKetua ||
                  status == 'ACTIVE' ||
                  status == 'EXTENDED')) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (isSubmitted)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await _api.verifyLoanByBendahara(id);
                      if (!mounted) return;
                      if (res['success'] == true) {
                        TopNotification.success(context, res['message']);
                        _loadAllOfficerData();
                      } else {
                        TopNotification.error(context, res['message']);
                      }
                    },
                    icon: const Icon(Icons.fact_check_outlined, size: 15),
                    label: const Text('Setujui Tahap 1', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0284C7),
                      side: const BorderSide(color: Color(0xFF0284C7)),
                    ),
                  ),
                if (isVerifiedBendahara &&
                    (widget.appState.currentUserId == null ||
                        (loan['idPenyetujuSatu'] != widget.appState.currentUserId &&
                            loan['idPenyetujuDua'] != widget.appState.currentUserId)))
                  ElevatedButton.icon(
                    onPressed: () async {
                      final res = await _api.approveLoanByKetua(id, decision: 'APPROVE');
                      if (!mounted) return;
                      if (res['success'] == true) {
                        TopNotification.success(context, res['message']);
                        _loadAllOfficerData();
                      } else {
                        TopNotification.error(context, res['message']);
                      }
                    },
                    icon: const Icon(Icons.gavel_rounded, size: 15),
                    label: const Text('Setujui Final (Tahap 2)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF09A46E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                  ),
                if (isSubmitted || isVerifiedBendahara)
                  OutlinedButton(
                    onPressed: () async {
                      final res = await _api.approveLoanByKetua(
                        id,
                        decision: 'REJECT',
                        rejectionReason: 'Belum memenuhi syarat kelayakan kas koperasi.',
                      );
                      if (!mounted) return;
                      if (res['success'] == true) {
                        TopNotification.info(context, 'Pengajuan pinjaman ditolak.');
                        _loadAllOfficerData();
                      } else {
                        TopNotification.error(context, res['message']);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE11D48),
                      side: const BorderSide(color: Color(0xFFE11D48)),
                    ),
                    child: const Text('Tolak', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                if (isApprovedKetua)
                  ElevatedButton.icon(
                    onPressed: () async {
                      final res = await _api.disburseApprovedLoan(id, nominal: amount);
                      if (!mounted) return;
                      if (res['success'] == true) {
                        TopNotification.success(context, res['message']);
                        _loadAllOfficerData();
                      } else {
                        TopNotification.error(context, res['message']);
                      }
                    },
                    icon: const Icon(Icons.send_and_archive_rounded, size: 15),
                    label: const Text('Cairkan Dana Sekarang', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                  ),
                if (status == 'ACTIVE' || status == 'EXTENDED')
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await _api.extendLoan(id);
                      if (!mounted) return;
                      if (res['success'] == true) {
                        TopNotification.success(context, res['message']);
                        _loadAllOfficerData();
                      } else {
                        TopNotification.error(context, res['message']);
                      }
                    },
                    icon: const Icon(Icons.autorenew_rounded, size: 15),
                    label: const Text(
                      'Perpanjang +3 Bln (+30rb SHU)',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF075D20),
                      side: const BorderSide(color: Color(0xFF075D20)),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCashBookBody() {
    final saldoKas = _toInt(_overview['saldoKas']);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF09A46E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SALDO BUKU KAS KOPERASI',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFFA7F3D0)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatRp(saldoKas),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ],
              ),
              if (['ketua', 'bendahara', 'admin']
                  .contains(widget.appState.userRole.toLowerCase()))
                ElevatedButton.icon(
                  onPressed: _showAddCashDialog,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Jurnal Baru', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE5C158),
                    foregroundColor: const Color(0xFF0F172A),
                    iconColor: const Color(0xFF0F172A),
                    elevation: 0,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_cashList.isEmpty)
          _buildEmptyBox('Belum ada mutasi buku kas.')
        else
          ..._cashList.map((c) {
            final isIn = (c['type']?.toString().toUpperCase() ?? 'IN') == 'IN';
            final amount = _toInt(c['amount']);
            final desc = c['description']?.toString() ?? '-';
            final cat = c['category']?.toString() ?? 'OPERASIONAL';
            final date = c['transactionDate']?.toString() ?? '-';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isIn ? const Color(0xFFE8F7F1) : const Color(0xFFFFE4E6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
                      color: isIn ? const Color(0xFF059669) : const Color(0xFFE11D48),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          desc,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '$cat • $date',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isIn ? "+" : "-"}${_formatRp(amount)}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isIn ? const Color(0xFF059669) : const Color(0xFFE11D48),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildInventoryBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_inventoryList.isEmpty)
          _buildEmptyBox('Belum ada data aset inventaris koperasi.')
        else
          ..._inventoryList.map((item) {
            final name = item['name']?.toString() ?? 'Aset';
            final code = item['code']?.toString() ?? '-';
            final cat = item['category']?.toString() ?? 'Inventaris';
            final qty = item['quantity']?.toString() ?? '1';
            final totalVal = _toInt(item['totalValue'] ?? item['unitValue']);
            final condition = item['condition']?.toString() ?? 'BAIK';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.inventory_2_rounded, color: Color(0xFF4F46E5), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '$code • $cat • $qty Unit ($condition)',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatRp(totalVal),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF09A46E),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ==========================================
  // TAB 2 (NAVBAR): PROFIL, PENGATURAN AKUN & KELUAR SESI
  // ==========================================
  Widget _buildOfficerProfileTab() {
    final officerName = widget.appState.member?.fullName ?? 'Pengurus Koperasi';
    final officerTitle = widget.appState.officerTitle;
    final avatarUrl = widget.appState.member?.avatarUrl ?? '';
    final email = (widget.appState.member?.email ?? '').isNotEmpty
        ? widget.appState.member!.email
        : '-';
    final phone = (widget.appState.member?.phone ?? '').isNotEmpty
        ? widget.appState.member!.phone
        : '-';
    final address = (widget.appState.member?.address ?? '').isNotEmpty
        ? widget.appState.member!.address
        : '-';
    final skNumber = widget.appState.officerData?['skNumber']?.toString() ??
        'SK-KOP-PMI/2024/001';

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Profil & Pengaturan Akun',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan Akun',
            icon: const Icon(
              Icons.manage_accounts_outlined,
              color: Color(0xFF09A46E),
            ),
            onPressed: () => showOfficerProfileSettingsSheet(
              context,
              appState: widget.appState,
              initialTab: 0,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Kartu Profil & Mandat Jabatan Pengurus Resmi
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF09A46E), Color(0xFF089664), Color(0xFF31B285)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'MANDAT EKSEKUTIF PENGURUS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFE5C158),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'AKTIF RESMI',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1.5,
                        ),
                      ),
                      child: buildOfficerAvatarPreview(
                        avatarUrl: avatarUrl,
                        fullName: officerName,
                        size: 54,
                        borderRadius: 14,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            officerName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            officerTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFA7F3D0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'NOMOR SK PENGANGKATAN',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFFA7F3D0),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  skNumber,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'NO. WHATSAPP / HP',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFFA7F3D0),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  phone,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'EMAIL RESMI',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFFA7F3D0),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'DOMISILI',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFFA7F3D0),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => showOfficerProfileSettingsSheet(
                          context,
                          appState: widget.appState,
                          initialTab: 0,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text(
                          'Edit Profil',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF09A46E),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showOfficerProfileSettingsSheet(
                          context,
                          appState: widget.appState,
                          initialTab: 1,
                        ),
                        icon: const Icon(Icons.key_rounded, size: 15),
                        label: const Text(
                          'Ubah Sandi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Pengaturan Profil & Keamanan (Selaras Website Pengurus)
          const Text(
            'Pengaturan Akun Pengurus',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  ListTile(
                    onTap: () => showOfficerProfileSettingsSheet(
                      context,
                      appState: widget.appState,
                      initialTab: 0,
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F7F1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: Color(0xFF09A46E),
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Profil & Kontak',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Ubah foto profil, nama, email, telepon, & domisili',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    onTap: () => showOfficerProfileSettingsSheet(
                      context,
                      appState: widget.appState,
                      initialTab: 1,
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.key_rounded,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Keamanan & Kata Sandi',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Ganti kata sandi akun & cek tingkat kekuatan sandi',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    onTap: _showRatReportSheet,
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.assessment_rounded,
                        color: Color(0xFF0284C7),
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Laporan Keuangan & RAT Tahunan',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Ikhtisar neraca, SHU, & unduh dokumen PNG resmi',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Penautan Akun Sosial (Google, Apple ID, Facebook)
          SocialAccountsSettingsCard(appState: widget.appState),

          const SizedBox(height: 18),

          // Keamanan Akun Spesifik Per-User (PIN & Biometrik Opsional)
          const Text(
            'Keamanan Perangkat (Opsional Per-Akun)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'PIN & Sidik Jari/Face ID disimpan khusus untuk akun ini saja. Jika tidak diaktifkan, Anda langsung masuk tanpa diminta PIN.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  SwitchListTile(
                    value: widget.appState.isPinEnabled && widget.appState.hasPinSet,
                    activeThumbColor: const Color(0xFF09A46E),
                    onChanged: (val) {
                      if (val && !widget.appState.hasPinSet) {
                        _showSetupPinDialog();
                      } else {
                        widget.appState.togglePinSecurity(val);
                      }
                    },
                    secondary: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F7F1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.dialpad_rounded,
                        color: Color(0xFF09A46E),
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Kunci PIN 6-Digit Saat Buka Aplikasi',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      widget.appState.hasPinSet
                          ? (widget.appState.isPinEnabled
                              ? 'Aktif untuk akun ini'
                              : 'Tersimpan (Nonaktif)')
                          : 'Belum diatur (Tidak wajib)',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ),
                  if (widget.appState.isBiometricSupported) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      value: widget.appState.isBiometricEnabled &&
                          widget.appState.hasPinSet,
                      activeThumbColor: const Color(0xFF09A46E),
                      onChanged: (val) {
                        if (val && !widget.appState.hasPinSet) {
                          TopNotification.info(
                            context,
                            'Buat PIN 6-Digit terlebih dahulu sebelum mengaktifkan biometrik.',
                          );
                          _showSetupPinDialog();
                        } else {
                          widget.appState.toggleBiometricSecurity(val);
                        }
                      },
                      secondary: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F7F1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.fingerprint_rounded,
                          color: Color(0xFF09A46E),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        widget.appState.biometricLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        widget.appState.isBiometricEnabled
                            ? 'Aktif untuk akun ini'
                            : 'Nonaktif untuk akun ini',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // Tombol Keluar Sesi / Logout
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () {
                LogoutConfirmationDialog.show(
                  context,
                  subtitle:
                      'Sesi kerja kepengurusan Anda akan ditutup. Anda perlu login kembali dengan kredensial pengurus untuk mengakses panel ini.',
                  onConfirm: () async {
                    await widget.appState.logout();
                    if (!mounted) return;
                    TopNotification.info(
                      context,
                      'Berhasil keluar dari sesi pengurus.',
                    );
                  },
                );
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text(
                'Keluar Sesi (Logout)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFE11D48),
                side: const BorderSide(color: Color(0xFFFECDD3)),
                backgroundColor: const Color(0xFFFFF1F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ==========================================
  // HALAMAN SUB-MODUL DARI HOME: STRUKTUR PENGURUS & AUDIT RAT
  // ==========================================
  Widget _buildOfficersStructurePage({BuildContext? routeContext}) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF0F172A),
          ),
          onPressed: () => Navigator.of(routeContext ?? context).pop(),
        ),
        title: const Text(
          'Struktur Pengurus & Pengawas',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadAllOfficerData,
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF09A46E)),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF09A46E),
        onRefresh: _loadAllOfficerData,
        child: _buildOfficersStructureList(),
      ),
    );
  }

  Widget _buildAuditAndRatPage({BuildContext? routeContext}) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF0F172A),
          ),
          onPressed: () => Navigator.of(routeContext ?? context).pop(),
        ),
        title: const Text(
          'RAT & Jejak Rekam Audit',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _showRatReportSheet,
            icon: const Icon(
              Icons.assessment_rounded,
              size: 17,
              color: Color(0xFF09A46E),
            ),
            label: const Text(
              'Laporan RAT',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF09A46E),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF09A46E),
        onRefresh: _loadAllOfficerData,
        child: _buildAuditTrailList(),
      ),
    );
  }

  Widget _buildOfficersStructureList() {
    final fallbackOfficers = [
      {'fullName': 'Ashen Kuraesin', 'role': 'KETUA', 'skNumber': 'SK-01/KOP-PMI/V/2023', 'email': 'ashen_kuraesin@koperasi.id'},
      {'fullName': 'Nurliawati', 'role': 'SEKRETARIS', 'skNumber': 'SK-02/KOP-PMI/V/2023', 'email': 'nurliawati@koperasi.id'},
      {'fullName': 'Wiwin C', 'role': 'BENDAHARA', 'skNumber': 'SK-03/KOP-PMI/V/2023', 'email': 'wiwin_c@koperasi.id'},
      {'fullName': 'Laely Khiyaroh', 'role': 'PENGAWAS', 'skNumber': 'SK-04/KOP-PMI/V/2023', 'email': 'laely_khiyaroh@koperasi.id'},
      {'fullName': 'Winda Meylani', 'role': 'PENGAWAS', 'skNumber': 'SK-05/KOP-PMI/V/2023', 'email': 'winda_meylani@koperasi.id'},
    ];
    final displayList = _officersList.isNotEmpty ? _officersList : fallbackOfficers;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Susunan Pengurus & Pengawas Koperasi',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 4),
        const Text(
          'Daftar pejabat pengurus resmi yang memiliki hak akses sesuai mandat AD/ART.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        ...displayList.map((o) {
          final name = o['fullName']?.toString() ?? o['username']?.toString() ?? 'Pengurus';
          final role = (o['role']?.toString() ?? 'pengurus').toUpperCase();
          final sk = o['skNumber']?.toString() ?? '-';
          final email = o['email']?.toString() ?? '-';
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFE8F7F1),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'P',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      Text(
                        'SK: $sk • $email',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F7F1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    role,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAuditTrailList() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Jejak Rekam Audit Trail Transparansi',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 4),
        const Text(
          'Seluruh tindakan persetujuan ketua, verifikasi bendahara, dan mutasi kas tercatat otomatis.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        if (_auditLogs.isEmpty)
          _buildEmptyBox('Belum ada catatan audit trail.')
        else
          ..._auditLogs.map((log) {
            final action = log['action']?.toString() ?? 'ACTION';
            final entity = log['entity']?.toString() ?? '-';
            final details = log['details']?.toString() ?? '-';
            final userName = log['userName']?.toString() ?? 'Pengurus';
            final userRole = (log['userRole']?.toString() ?? '').toUpperCase();
            final ts = log['timestamp']?.toString() ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F7F1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$action • $entity',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF09A46E),
                          ),
                        ),
                      ),
                      Text(
                        ts.length > 16 ? ts.substring(0, 16) : ts,
                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    details,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Oleh: $userName ($userRole)',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ==========================================
  // DIALOGS: CATAT KAS, TAMBAH INVENTARIS, SETUP PIN
  // ==========================================
  void _showAddCashDialog() {
    if (!['ketua', 'bendahara', 'admin']
        .contains(widget.appState.userRole.toLowerCase())) {
      TopNotification.warning(context, 'Hanya Bendahara atau Ketua yang dapat mencatat transaksi kas.');
      return;
    }
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String type = 'IN';
    String source = 'BANK';
    int? selectedCatId;

    List<Map<String, dynamic>> filteredCatsFor(String dir) {
      final wanted = dir == 'OUT' ? 'keluar' : 'masuk';
      return _financeCategories
          .where((c) => (c['arah_transaksi'] ?? '').toString().toLowerCase().trim() == wanted)
          .toList();
    }

    final initialCats = filteredCatsFor(type);
    if (initialCats.isNotEmpty) {
      selectedCatId = int.tryParse(initialCats.first['id_kategori_transaksi'].toString());
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cats = filteredCatsFor(type);
          if (cats.isNotEmpty && !cats.any((c) => int.tryParse(c['id_kategori_transaksi'].toString()) == selectedCatId)) {
            selectedCatId = int.tryParse(cats.first['id_kategori_transaksi'].toString());
          }
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Catat Jurnal Buku Kas Koperasi',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSegmentBtn(
                          label: 'Kas Masuk (IN)',
                          selected: type == 'IN',
                          onTap: () => setModalState(() {
                            type = 'IN';
                            final nextCats = filteredCatsFor('IN');
                            selectedCatId = nextCats.isNotEmpty
                                ? int.tryParse(nextCats.first['id_kategori_transaksi'].toString())
                                : null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSegmentBtn(
                          label: 'Kas Keluar (OUT)',
                          selected: type == 'OUT',
                          onTap: () => setModalState(() {
                            type = 'OUT';
                            final nextCats = filteredCatsFor('OUT');
                            selectedCatId = nextCats.isNotEmpty
                                ? int.tryParse(nextCats.first['id_kategori_transaksi'].toString())
                                : null;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (cats.isNotEmpty) ...[
                    DropdownButtonFormField<int>(
                      value: selectedCatId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Kategori Transaksi',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: cats
                          .map((c) => DropdownMenuItem<int>(
                                value: int.tryParse(c['id_kategori_transaksi'].toString()),
                                child: Text(
                                  (c['nama'] ?? c['kode'] ?? '-').toString(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setModalState(() => selectedCatId = v),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Bank'),
                        selected: source == 'BANK',
                        onSelected: (_) => setModalState(() => source = 'BANK'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Kas Tunai'),
                        selected: source == 'KAS_TUNAI',
                        onSelected: (_) => setModalState(() => source = 'KAS_TUNAI'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Nominal (Rp)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    decoration: InputDecoration(
                      labelText: 'Keterangan Transaksi Kas',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final amt = int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                        if (amt <= 0 || descCtrl.text.trim().isEmpty) return;
                        Navigator.pop(ctx);
                        final res = await _api.postCashTransaction(
                          type: type,
                          categoryId: selectedCatId,
                          category: type == 'OUT' ? 'BEBAN_LAINNYA' : 'PENDAPATAN_LAIN',
                          amount: amt,
                          description: descCtrl.text.trim(),
                          source: source,
                          recordedBy: widget.appState.currentUserId,
                        );
                        if (!mounted) return;
                        if (res['success'] == true) {
                          TopNotification.success(context, res['message']);
                          _loadAllOfficerData();
                        } else {
                          TopNotification.error(context, res['message']);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF09A46E),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Simpan ke Buku Kas', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddInventoryDialog() {
    if (!['ketua', 'bendahara', 'admin']
        .contains(widget.appState.userRole.toLowerCase())) {
      TopNotification.warning(context, 'Hanya Bendahara atau Ketua yang dapat menambah aset inventaris.');
      return;
    }
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final valCtrl = TextEditingController();
    final lifeCtrl = TextEditingController(text: '4');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tambah Aset Inventaris Koperasi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Barang / Aset',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Jumlah Unit',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: valCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Harga Satuan (Rp)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: lifeCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Umur Manfaat (Tahun)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  final qty = int.tryParse(qtyCtrl.text) ?? 1;
                  final val = int.tryParse(valCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                  final life = int.tryParse(lifeCtrl.text) ?? 4;
                  if (nameCtrl.text.trim().isEmpty || val <= 0) return;
                  Navigator.pop(ctx);
                  final res = await _api.postInventoryItem(
                    name: nameCtrl.text.trim(),
                    category: 'Peralatan Kantor',
                    quantity: qty,
                    unitValue: val,
                    usefulLifeYears: life < 1 ? 4 : life,
                    condition: 'aktif',
                  );
                  if (!mounted) return;
                  if (res['success'] == true) {
                    TopNotification.success(context, res['message']);
                    _loadAllOfficerData();
                  } else {
                    TopNotification.error(context, res['message']);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF09A46E),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Simpan Inventaris', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRatReportSheet() {
    final totalAset = _toInt(_overview['totalAset']);
    final saldoKas = _toInt(_overview['saldoKas']);
    final kasTunai = _toInt(_overview['kasTunai']);
    final kasBank = _toInt(_overview['kasBank']);
    final totalSimpanan = _toInt(_overview['totalSimpanan']);
    final totalPiutang = _toInt(_overview['totalPiutang']);
    final totalNilaiInventaris = _toInt(_overview['totalNilaiInventaris']);
    final shuSummary = _shuReport['summary'] is Map ? Map<String, dynamic>.from(_shuReport['summary'] as Map) : {};
    final pendapatanAdmin = _toInt(
      _overview['totalBiayaAdminMasukShu'] ??
          shuSummary['totalBiayaAdminMasukShu'] ??
          _overview['pendapatanAdmin'],
    );
    final activeMembersCount = _overview['activeMembersCount'] != null
        ? _toInt(_overview['activeMembersCount'])
        : _members
            .where((m) => (m['status']?.toString().toUpperCase() ?? '') == 'ACTIVE')
            .length;
    final activeLoansCount = _toInt(_overview['activeLoansCount']);
    final ratBoundaryKey = GlobalKey();
    bool isDownloading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.80,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              RepaintBoundary(
                key: ratBoundaryKey,
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ikhtisar Laporan Keuangan & RAT Koperasi',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Koperasi Konsumen Peduli Buruh Migran Indramayu • Data Real-time',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 16),
                      _buildRatRow('Kas, Bank & Piutang Likuid', _formatRp(totalAset), isHighlight: true),
                      _buildRatRow('Saldo Kas & Bank (Simpok + Simwa)', _formatRp(saldoKas)),
                      _buildRatRow('  - Kas Tunai Operasional', _formatRp(kasTunai)),
                      _buildRatRow('  - Saldo Rekening Bank', _formatRp(kasBank)),
                      _buildRatRow('Total Simpanan Anggota (Pokok/Wajib/Sukarela)', _formatRp(totalSimpanan)),
                      _buildRatRow('Total Piutang Pinjaman Berjalan', _formatRp(totalPiutang)),
                      _buildRatRow('Aset & Inventaris Fisik (Buku Terpisah)', _formatRp(totalNilaiInventaris)),
                      _buildRatRow('Biaya Admin Pinjaman Masuk SHU (100%)', _formatRp(pendapatanAdmin)),
                      _buildRatRow('Jumlah Anggota Terdaftar', '$activeMembersCount Anggota'),
                      _buildRatRow('Jumlah Pinjaman Usaha Aktif', '$activeLoansCount Kontrak'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: isDownloading
                      ? null
                      : () async {
                          setModalState(() => isDownloading = true);
                          try {
                            await WidgetsBinding.instance.endOfFrame;
                            await Future.delayed(const Duration(milliseconds: 60));
                            final boundary = ratBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                            if (boundary != null) {
                              if (kDebugMode && boundary.debugNeedsPaint) {
                                await WidgetsBinding.instance.endOfFrame;
                                await Future.delayed(const Duration(milliseconds: 40));
                              }
                              final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
                              final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
                              final bytes = byteData?.buffer.asUint8List();
                              if (bytes != null) {
                                const fileName = 'Laporan_RAT_Koperasi_Indramayu.png';
                                final ok = await FileDownloader.downloadBytes(
                                  bytes: bytes,
                                  fileName: fileName,
                                  mimeType: 'image/png',
                                );
                                if (!ctx.mounted) return;
                                if (ok) {
                                  Navigator.pop(ctx);
                                  TopNotification.success(
                                    context,
                                    'Dokumen $fileName berhasil disimpan ke folder Download & Galeri perangkat!',
                                  );
                                  return;
                                }
                              }
                            }
                          } catch (_) {}
                          if (ctx.mounted) {
                            setModalState(() => isDownloading = false);
                            TopNotification.error(context, 'Gagal menyimpan Laporan RAT ke perangkat.');
                          }
                        },
                  icon: isDownloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.download_rounded, size: 19),
                  label: Text(
                    isDownloading ? 'Menyimpan Laporan RAT...' : 'Unduh Laporan RAT & Keuangan (.PNG)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF09A46E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Tutup Laporan', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatRow(String label, String value, {bool isHighlight = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isHighlight ? const Color(0xFFE8F7F1) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlight ? const Color(0xFF09A46E).withValues(alpha: 0.25) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
                color: const Color(0xFF334155),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: isHighlight ? const Color(0xFF09A46E) : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  void _showSetupPinDialog() {
    final pinCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Atur PIN 6-Digit Khusus Akun Ini',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'PIN ini hanya berlaku untuk akun Anda saat ini dan tidak memengaruhi akun lain di perangkat ini.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Masukkan 6 Digit Angka',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  final p = pinCtrl.text.trim();
                  if (p.length != 6) return;
                  Navigator.pop(ctx);
                  await widget.appState.saveSecurityPin(p, enable: true);
                  if (!mounted) return;
                  TopNotification.success(context, 'PIN 6-Digit berhasil disimpan untuk akun ini.');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF09A46E),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Simpan PIN', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // REUSABLE UI HELPERS
  // ==========================================
  Widget _buildSegmentBtn({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF09A46E) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF09A46E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF09A46E) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 32, color: Color(0xFF94A3B8)),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}
