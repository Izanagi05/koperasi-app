import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../models/loan_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kiko_mascot.dart';
import '../notifications/notification_screen.dart';
import '../admin/admin_management_screen.dart';

class HomeScreen extends StatefulWidget {
  final MemberProfile member;
  final LoanRecord? activeLoan;
  final VoidCallback onOpenApplyLoan;
  final VoidCallback onOpenPayInstallment;
  final VoidCallback onOpenDeposit;
  final ValueChanged<int> onNavigateTab;
  final Future<void> Function()? onRefresh;
  final AppState? appState;

  const HomeScreen({
    super.key,
    required this.member,
    required this.activeLoan,
    required this.onOpenApplyLoan,
    required this.onOpenPayInstallment,
    required this.onOpenDeposit,
    required this.onNavigateTab,
    this.onRefresh,
    this.appState,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _localBalanceVisible = true;
  bool get _isBalanceVisible => widget.appState != null
      ? !widget.appState!.isBalanceSensorActive
      : _localBalanceVisible;

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final activeLoan = widget.activeLoan;
    final dueInstallment = activeLoan?.currentDueInstallment;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: widget.onRefresh ?? () async {},
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. HERO EMERALD HEADER & BALANCE (Ref: Image 2)
              _buildHeroHeader(member),

              // 2. BODY CONTENT
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),

                    // 0. Banner Alur Verifikasi Calon Anggota (Matching Website Calon View)
                    if (member.isCalon) ...[
                      _buildCalonVerificationTimelineCard(member),
                      const SizedBox(height: 16),
                    ],

                    // Tagihan Angsuran Jatuh Tempo (Jika Ada)
                    if (!member.isCalon && activeLoan != null && dueInstallment != null) ...[
                      _buildDueLoanAlert(activeLoan, dueInstallment),
                      const SizedBox(height: 16),
                    ],

                    // Portal Manajemen Pengurus (Tampil Khusus Pengurus Koperasi)
                    if (widget.appState?.isOfficer == true)
                      _buildOfficerHomeBanner(),

                    // 1. DANA Quick Services Grid (8 Menu Pintar Koperasi)
                    _buildDanaQuickServicesGrid(),
                    const SizedBox(height: 18),

                    // 2. DANA Feed: Aktivitas & Transaksi Terkini
                    _buildDanaRecentActivity(),
                    const SizedBox(height: 18),

                    // 3. DANA Deals / Kabar & Info Terkini Koperasi
                    _buildDanaNewsAndDeals(),
                    const SizedBox(height: 18),

                    // Sahabat AI Usaha Koperasi Section
                    _buildAiInsightCard(),

                    // Spacing bawah yang rapi
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // WIDGET: HERO CLEAN HEADER WITH OBSIDIAN/SAGE GRADIENT CARD
  // =========================================================
  Widget _buildHeroHeader(MemberProfile member) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar: Clean Whitespace Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xFFE8F7F1),
                          child: ClipOval(
                            child: (member.avatarUrl.isNotEmpty &&
                                    (member.avatarUrl.startsWith('http://') ||
                                     member.avatarUrl.startsWith('https://') ||
                                     member.avatarUrl.startsWith('data:image')))
                                ? Image.network(
                                    member.avatarUrl,
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (_, __, ___) => const Icon(
                                          Icons.person_rounded,
                                          color: Color(0xFF09A46E),
                                          size: 24,
                                        ),
                                  )
                                : const Icon(
                                    Icons.person_rounded,
                                    color: Color(0xFF09A46E),
                                    size: 24,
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: member.isCalon ? const Color(0xFFFEF3C7) : AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: member.isCalon ? const Color(0xFFFDE68A) : AppColors.primaryBorder,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    member.isCalon ? 'CALON ANGGOTA' : member.categoryLabel.toUpperCase(),
                                    style: iOSTypography.caption2(
                                      color: member.isCalon ? const Color(0xFF92400E) : AppColors.primaryMedium,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    member.memberNumber,
                                    style: iOSTypography.caption2(
                                      color: AppColors.mutedText,
                                      weight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Sampurasun, ${member.fullName.split(' ')[0]} ${member.fullName.split(' ').length > 1 ? member.fullName.split(' ')[1] : ''}',
                              style: iOSTypography.headline(
                                color: AppColors.dark,
                                weight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildHeaderIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: 'Notifikasi',
                  hasBadge: true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationScreen(appState: widget.appState),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Floating Gradient Balance & Quick Actions Hero Card
            Container(
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.22),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total Balance Card Area
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Total Simpanan & Aset',
                                    style: iOSTypography.footnote(
                                      color: Colors.white70,
                                      weight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    if (widget.appState != null) {
                                      widget.appState!.toggleBalanceSensor();
                                    } else {
                                      setState(() => _localBalanceVisible = !_localBalanceVisible);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: Icon(
                                      _isBalanceVisible
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 16,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _isBalanceVisible
                                  ? _formatRupiah(member.totalSimpanan)
                                  : 'Rp ••••••••••',
                              style: iOSTypography.heroBalance(color: Colors.white),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: member.isCalon ? const Color(0xFFFEF3C7) : Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: member.isCalon ? const Color(0xFFFDE68A) : Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                member.isCalon ? Icons.hourglass_top_rounded : Icons.trending_up_rounded,
                                size: 13,
                                color: member.isCalon ? const Color(0xFF92400E) : const Color(0xFFD4E8DC),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  member.isCalon
                                      ? (member.isStep3PaymentPending
                                          ? 'Menunggu Setoran'
                                          : 'Menunggu Verifikasi')
                                      : '+8.5% SHU',
                                  style: iOSTypography.pill(
                                    color: member.isCalon ? const Color(0xFF92400E) : Colors.white,
                                    fontSize: 10.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Struktur 3 Pilar Simpanan Koperasi (Pengganti tombol fitur yang sudah ada di 8-grid)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Pilar 1: Simpanan Pokok
                        Expanded(
                          child: InkWell(
                            onTap: widget.onOpenDeposit,
                            borderRadius: BorderRadius.circular(10),
                            child: _buildHeroSavingsPillar(
                              title: 'Pokok + Wajib',
                              status: member.hasAllFeaturesUnlocked
                                  ? 'Full 1Jt'
                                  : (member.hasLoanUnlocked
                                      ? 'Pinjaman OK'
                                      : (member.hasWajibUnlocked ? 'Simwa Aktif' : 'Belum')),
                              amount: _isBalanceVisible ? _formatRupiah(member.totalPokokWajib) : 'Rp ••••••',
                              accentColor: const Color(0xFF6EE7B7),
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 38,
                          color: Colors.white.withValues(alpha: 0.15),
                        ),

                        // Pilar 2: Simpanan Wajib
                        Expanded(
                          child: InkWell(
                            onTap: widget.onOpenDeposit,
                            borderRadius: BorderRadius.circular(10),
                            child: _buildHeroSavingsPillar(
                              title: 'Wajib',
                              status: member.simpananWajib > 0 ? 'Rutin' : 'Belum',
                              amount: _isBalanceVisible ? _formatRupiah(member.simpananWajib) : 'Rp ••••••',
                              accentColor: const Color(0xFF93C5FD),
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 38,
                          color: Colors.white.withValues(alpha: 0.15),
                        ),

                        // Pilar 3: Simpanan Sukarela
                        Expanded(
                          child: InkWell(
                            onTap: widget.onOpenDeposit,
                            borderRadius: BorderRadius.circular(10),
                            child: _buildHeroSavingsPillar(
                              title: 'Sukarela',
                              status: 'Bisa Tarik',
                              amount: _isBalanceVisible ? _formatRupiah(member.simpananSukarela) : 'Rp ••••••',
                              accentColor: const Color(0xFFFDE68A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool hasBadge = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.cardBorder,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: AppColors.primaryDark, size: 20),
            if (hasBadge)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSavingsPillar({
    required String title,
    required String status,
    required String amount,
    required Color accentColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            status,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: accentColor.withValues(alpha: 0.95),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // WIDGET: JATUH TEMPO ANGSURAN ALERT
  // =========================================================
  Widget _buildDueLoanAlert(
    LoanRecord activeLoan,
    LoanInstallment dueInstallment,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFECDD3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE11D48).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: Color(0xFFE11D48),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Jatuh Tempo Angsuran',
                        style: iOSTypography.subhead(
                          color: const Color(0xFF9F1239),
                          weight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  dueInstallment.dueDate,
                  style: iOSTypography.caption2(
                    color: const Color(0xFFBE123C),
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Tagihan Bulan ke-${dueInstallment.monthIndex}: ${_formatRupiah(dueInstallment.nominal)}',
            style: iOSTypography.headline(
              color: const Color(0xFF881337),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Unit Usaha: ${activeLoan.businessName}',
            style: iOSTypography.footnote(color: const Color(0xFF9F1239)),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: widget.onOpenPayInstallment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE11D48),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: EdgeInsets.zero,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: const [
                  Icon(Icons.bolt_rounded, size: 18, color: Colors.white),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Bayar Angsuran Sekarang (Verifikasi AI)',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // WIDGET: DANA QUICK SERVICES GRID (8 Menu Pintar Koperasi)
  // =========================================================
  // WIDGET: PORTAL PENGURUS QUICK BANNER (KHUSUS PENGURUS)
  // =========================================================
  Widget _buildOfficerHomeBanner() {
    final title = widget.appState?.officerTitle ?? 'Pengurus Koperasi';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF09A46E).withValues(alpha: 0.2), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF09A46E).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F8F1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF0F4E3A), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Portal Pengurus Aktif',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF09A46E),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            title.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Kelola Notifikasi Siaran, Berita & CMS Website',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF0F4E3A)),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AdminManagementScreen(appState: widget.appState)),
                  );
                },
                tooltip: 'Buka Portal Pengurus',
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 3 Quick Action Chips
          Row(
            children: [
              Expanded(
                child: _buildOfficerQuickActionChip(
                  icon: Icons.campaign_rounded,
                  label: 'Siarkan Notif',
                  color: const Color(0xFF09A46E),
                  bgColor: const Color(0xFFE8F7F1),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AdminManagementScreen(appState: widget.appState, initialTab: 0)),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildOfficerQuickActionChip(
                  icon: Icons.newspaper_rounded,
                  label: 'Kabar/Berita',
                  color: const Color(0xFF0284C7),
                  bgColor: const Color(0xFFE0F2FE),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AdminManagementScreen(appState: widget.appState, initialTab: 1)),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildOfficerQuickActionChip(
                  icon: Icons.web_rounded,
                  label: 'CMS Web',
                  color: const Color(0xFFD97706),
                  bgColor: const Color(0xFFFEF3C7),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AdminManagementScreen(appState: widget.appState, initialTab: 2)),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfficerQuickActionChip({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 0.8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  Widget _buildDanaQuickServicesGrid() {
    final isCalon = widget.member.isCalon;

    final items = [
      _QuickServiceItem(
        icon: Icons.savings_rounded,
        label: 'Setoran',
        color: AppColors.primary,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: isCalon && !(widget.member.isStep3PaymentPending)
            ? () => _showCalonAccessRestrictionSheet(context, 'Setoran Simpanan')
            : widget.onOpenDeposit,
      ),
      _QuickServiceItem(
        icon: Icons.storefront_rounded,
        label: 'Pinjaman',
        color: AppColors.primaryDark,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Pengajuan Pinjaman') : widget.onOpenApplyLoan,
      ),
      _QuickServiceItem(
        icon: Icons.payments_rounded,
        label: 'Cicilan',
        color: AppColors.primaryMedium,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Pembayaran Angsuran') : widget.onOpenPayInstallment,
      ),
      _QuickServiceItem(
        icon: Icons.auto_awesome_rounded,
        label: 'Sahabat AI',
        color: AppColors.primary,
        bgColor: AppColors.primaryLight,
        gradientColors: const [AppColors.primaryDark, AppColors.primary, AppColors.secondary],
        isFeatured: true,
        onTap: () => widget.onNavigateTab(3),
      ),
      _QuickServiceItem(
        icon: Icons.account_balance_wallet_rounded,
        label: 'Simpanan',
        color: AppColors.primary,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Buku Simpanan') : () => widget.onNavigateTab(2),
      ),
      _QuickServiceItem(
        icon: Icons.receipt_long_rounded,
        label: 'Tagihan',
        color: AppColors.primaryDark,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Rincian Tagihan') : () => widget.onNavigateTab(1),
      ),
      _QuickServiceItem(
        icon: Icons.calculate_rounded,
        label: 'Simulasi',
        color: AppColors.primaryMedium,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Simulasi Pinjaman') : widget.onOpenApplyLoan,
      ),
      _QuickServiceItem(
        icon: Icons.support_agent_rounded,
        label: 'Tim Desa',
        color: AppColors.primary,
        bgColor: AppColors.primaryLight,
        gradientColors: const [Color(0xFFEFFBF6), Color(0xFFD9F7EB)],
        onTap: () => widget.onNavigateTab(4),
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: items.sublist(0, 4).map((it) => _buildQuickServiceTile(it)).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: items.sublist(4, 8).map((it) => _buildQuickServiceTile(it)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickServiceTile(_QuickServiceItem item) {
    return Expanded(
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: item.gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: item.isFeatured
                          ? null
                          : Border.all(color: AppColors.primaryBorder, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: item.isFeatured ? 0.28 : 0.08),
                          blurRadius: item.isFeatured ? 10 : 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      item.icon,
                      color: item.isFeatured ? Colors.white : item.color,
                      size: 24,
                    ),
                  ),
                  if (item.isFeatured)
                    Positioned(
                      top: -3,
                      right: -3,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.8),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          size: 8,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: item.isFeatured ? FontWeight.w800 : FontWeight.w700,
                  color: item.isFeatured ? const Color(0xFF0F4E3A) : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // WIDGET: DANA FEED - AKTIVITAS & TRANSAKSI TERKINI
  // =========================================================
  Widget _buildDanaRecentActivity() {
    final savingsHistory = widget.appState?.savingsHistory ?? [];
    final displayHistory = savingsHistory.take(4).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 16,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'Aktivitas Terkini',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => widget.onNavigateTab(2),
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Riwayat',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // List Aktivitas (Menggunakan Column langsung tanpa ListView agar tidak ada gap/padding liar di Android)
          if (displayHistory.isNotEmpty)
            Column(
              children: List.generate(displayHistory.length, (idx) {
                final tx = displayHistory[idx];
                final isLast = idx == displayHistory.length - 1;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Color(0xFFE8F8F1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_downward_rounded,
                              color: AppColors.primary,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Setoran Simpanan ${tx.typeLabel}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${tx.date} • ${tx.referenceNumber}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '+${_formatRupiah(tx.amount)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F8F1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Berhasil',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      const Divider(height: 1, indent: 68, color: Color(0xFFF1F5F9)),
                  ],
                );
              }),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_outlined,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Belum Ada Aktivitas Transaksi',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Mulai setoran simpanan atau ajukan pinjaman modal usaha. Semua mutasi akan tercatat otomatis di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF94A3B8),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: widget.onOpenDeposit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Setor Simpanan Sekarang',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // WIDGET: DANA DEALS & KABAR TERKINI KOPERASI
  // =========================================================
  Widget _buildDanaNewsAndDeals() {
    final deals = <_NewsDealItem>[];

    // 1. Ambil berita & kegiatan terkini dari CMS backend (yang dikelola pengurus)
    final cmsGallery = widget.appState?.cmsData?.gallery ?? [];
    for (final g in cmsGallery) {
      deals.add(
        _NewsDealItem(
          category: g.category.isNotEmpty ? g.category : 'KABAR KOPERASI',
          title: g.title,
          subtitle: g.description.isNotEmpty ? g.description : '${g.date} • ${g.location}',
          badgeColor: const Color(0xFF0F4E3A),
          icon: Icons.newspaper_rounded,
        ),
      );
    }

    // 2. Berita & Info bawaan sebagai pelengkap
    deals.addAll([
      const _NewsDealItem(
        category: 'Bagi Hasil',
        title: 'Bagi Hasil SHU Periode 2026 Segera Cair',
        subtitle: 'Seluruh anggota aktif berhak menerima dividen berdasarkan simpanan dan keaktifan modal.',
        badgeColor: Color(0xFF09A46E),
        icon: Icons.card_giftcard_rounded,
      ),
      const _NewsDealItem(
        category: 'Pinjaman UMKM',
        title: 'Bunga Ringan 0.8% untuk Modal Warung & Tani',
        subtitle: 'Fasilitas modal usaha produktif bagi purna buruh migran dan keluarga di Indramayu.',
        badgeColor: Color(0xFF0284C7),
        icon: Icons.trending_up_rounded,
      ),
      const _NewsDealItem(
        category: 'Pelatihan',
        title: 'Pendampingan Manajemen Keuangan & Bisnis',
        subtitle: 'Bimbingan berkala bersama tim pendamping lapangan desa dan asisten digital Kiko AI.',
        badgeColor: Color(0xFFD97706),
        icon: Icons.lightbulb_outline_rounded,
      ),
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'Kabar Koperasi & Info Desa',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Info Resmi',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: deals.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (ctx, idx) {
              final it = deals[idx];
              return Container(
                width: 270,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: it.badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            it.category,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: it.badgeColor,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(it.icon, size: 18, color: it.badgeColor),
                      ],
                    ),
                    Text(
                      it.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      it.subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  // =========================================================
  // WIDGET: SAHABAT AI INSIGHT CARD
  // =========================================================
  Widget _buildAiInsightCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Content Card Atas
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KikoMascotAvatar(
                  state: KikoState.aiConsultant,
                  size: 46,
                  borderRadius: 14,
                  onTap: () => showKikoMascotSheet(
                    context,
                    initialState: KikoState.aiConsultant,
                    memberName: widget.member.fullName.split(' ').first,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Sahabat AI Usaha',
                              style: iOSTypography.subhead(
                                color: AppColors.dark,
                                weight: FontWeight.w800,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.auto_awesome_rounded, size: 10, color: Colors.white),
                                SizedBox(width: 3),
                                Text(
                                  'AI AKTIF',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.activeLoan != null
                            ? '"Halo ${widget.member.fullName}, pinjaman usaha ${widget.activeLoan!.businessName} Anda berjalan lancar dengan sisa pokok ${_formatRupiah(widget.activeLoan!.remainingBalance)}. Sisihkan sebagian laba harian ke Simpanan Sukarela untuk pelunasan tepat waktu."'
                            : '"Halo ${widget.member.fullName}, total simpanan Anda saat ini ${_formatRupiah(widget.member.totalSimpanan)}. Anda dapat mengajukan fasilitas Pinjaman Modal Usaha Produktif dengan analisis kelayakan AI instan."',
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppColors.mutedText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Button Footer yang Menyatu Sempurna dengan Card (Integrated Footer Action)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => widget.onNavigateTab(3),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(21)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(21)),
                  border: Border(
                    top: BorderSide(color: AppColors.primaryBorder, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Tanya Lebih Lanjut ke Sahabat AI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CALON ANGGOTA VERIFICATION TIMELINE CARD & DIALOG
  // =========================================================
  Widget _buildCalonVerificationTimelineCard(MemberProfile member) {
    final isStep2Pending = member.isStep2PhysicalPending;
    final isStep2Done = member.isStep2PhysicalDone;
    final isStep3Pending = member.isStep3PaymentPending;
    final isStep3Done = member.isStep3PaymentDone;

    final badgeText = isStep3Pending
        ? 'Tahap 2 Selesai • Menunggu Setoran Pokok'
        : 'Tahap 1 Selesai • Menunggu Verifikasi Berkas';
    final badgeColor = isStep3Pending ? const Color(0xFF1E40AF) : const Color(0xFF92400E);
    final badgeBg = isStep3Pending ? const Color(0xFFDBEAFE) : const Color(0xFFFEF3C7);
    final badgeBorder = isStep3Pending ? const Color(0xFFBFDBFE) : const Color(0xFFFDE68A);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isStep3Pending ? Icons.account_balance_wallet_outlined : Icons.hourglass_empty_rounded,
                        size: 12,
                        color: badgeColor,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 9.0,
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'ID: ${member.memberNumber}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedText),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Alur Aktivasi Keanggotaan Koperasi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.dark),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ikuti tahapan berikut untuk mengaktifkan keanggotaan penuh dan membuka fasilitas pinjaman modal:',
            style: TextStyle(fontSize: 11.5, color: AppColors.mutedText, height: 1.4),
          ),
          const SizedBox(height: 16),

          // 4 Tahap Timeline Dinamis Sesuai Database
          _buildActivationTimelineStep(
            stepNum: '01',
            title: 'Daftar Akun Online',
            desc: 'Biodata & akun digital telah berhasil tersimpan di sistem.',
            isDone: true,
            isCurrent: false,
          ),
          _buildActivationTimelineStep(
            stepNum: '02',
            title: 'Verifikasi Berkas Fisik',
            desc: isStep2Done
                ? 'e-KTP fisik asli telah berhasil divalidasi dan diverifikasi oleh Sekretariat.'
                : 'Kunjungi kantor koperasi membawa e-KTP fisik asli untuk divalidasi Sekretariat.',
            isDone: isStep2Done,
            isCurrent: isStep2Pending,
          ),
          _buildActivationTimelineStep(
            stepNum: '03',
            title: 'Aktivasi Simpanan Awal',
            desc: isStep3Done
                ? 'Simpanan Pokok ${_formatRupiah(member.simpananPokok)} telah disetor & Simpanan Wajib langsung berlaku.'
                : (isStep3Pending
                    ? 'Sekretariat telah memverifikasi berkas! Setor minimal Rp 100.000 untuk aktif & buka Simpanan Wajib (Rp 500.000 Pinjaman, Rp 1.000.000 Penuh).'
                    : 'Dapat dilakukan setelah berkas fisik diverifikasi oleh Sekretariat.'),
            isDone: isStep3Done,
            isCurrent: isStep3Pending,
          ),
          _buildActivationTimelineStep(
            stepNum: '04',
            title: 'Aktivasi Layanan Penuh',
            desc: isStep3Done
                ? 'Status keanggotaan aktif resmi! Seluruh fasilitas pinjaman modal & simpanan telah terbuka.'
                : 'Buku Anggota & e-KTA digital resmi terbit setelah Simpanan Pokok diterima.',
            isDone: isStep3Done,
            isCurrent: false,
            isLast: true,
          ),
          const SizedBox(height: 14),

          // Tombol Sinkronisasi Cepat & Info Realtime
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (widget.appState != null) {
                      widget.appState!.syncCalonStatusNow();
                    } else if (widget.onRefresh != null) {
                      widget.onRefresh!();
                    }
                  },
                  icon: const Icon(Icons.sync_rounded, size: 16, color: AppColors.primary),
                  label: const Text(
                    'Periksa Status Verifikasi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary, width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Info Box Kantor
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Kantor Koperasi: Desa Karanganyar Blok C No. 12, Pasekan, Indramayu (Senin - Jumat 08:00 - 16:00 WIB)',
                    style: TextStyle(fontSize: 10.5, color: AppColors.dark, height: 1.4, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivationTimelineStep({
    required String stepNum,
    required String title,
    required String desc,
    required bool isDone,
    required bool isCurrent,
    bool isLast = false,
  }) {
    final activeColor = isDone
        ? const Color(0xFF09A46E)
        : (isCurrent ? const Color(0xFFD97706) : const Color(0xFF9CA3AF));
    final bgColor = isDone
        ? const Color(0xFFE8F7F1)
        : (isCurrent ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                border: Border.all(color: activeColor, width: 1.5),
              ),
              alignment: Alignment.center,
              child: isDone
                  ? const Icon(Icons.check, size: 16, color: Color(0xFF09A46E))
                  : Text(
                      stepNum,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: activeColor,
                      ),
                    ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 38,
                color: isDone ? const Color(0xFF09A46E) : const Color(0xFFE5E7EB),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isCurrent ? const Color(0xFFB45309) : AppColors.dark,
                      ),
                    ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: const Text(
                          'Tahap Sekarang',
                          style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 11, color: AppColors.mutedText, height: 1.35),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCalonAccessRestrictionSheet(BuildContext context, String featureName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFDE68A), width: 2),
                ),
                child: const Icon(Icons.lock_person_rounded, color: Color(0xFFB45309), size: 32),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'AKSES DIBATASI • CALON ANGGOTA',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Fitur $featureName Terkunci',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark),
              ),
              const SizedBox(height: 8),
              Text(
                'Aturan Akses Bertingkat: Rp 100.000 membuka keanggotaan & Simpanan Wajib, Rp 500.000 membuka fasilitas Pinjaman, dan Rp 1.000.000 membuka seluruh layanan koperasi secara penuh.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AppColors.mutedText, height: 1.5),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Silakan kunjungi kantor koperasi di Desa Karanganyar, Pasekan dengan membawa e-KTP fisik asli untuk verifikasi.',
                        style: TextStyle(fontSize: 11, color: AppColors.dark, height: 1.35, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: const Text('Mengerti', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickServiceItem {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final List<Color> gradientColors;
  final bool isFeatured;
  final VoidCallback onTap;

  const _QuickServiceItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.gradientColors,
    this.isFeatured = false,
    required this.onTap,
  });
}

class _NewsDealItem {
  final String category;
  final String title;
  final String subtitle;
  final Color badgeColor;
  final IconData icon;

  const _NewsDealItem({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.badgeColor,
    required this.icon,
  });
}