import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../models/loan_model.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kiko_mascot.dart';
import '../../widgets/tim_desa_sheet.dart';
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

                    // Portal Manajemen Pengurus (Tampil Khusus Pengurus Koperasi)
                    if (widget.appState?.isOfficer == true)
                      _buildOfficerHomeBanner(),

                    // 1. Quick Services Grid (8 Menu Pintar Koperasi) — tampil utama di atas lipatan
                    _buildDanaQuickServicesGrid(),
                    const SizedBox(height: 16),

                    // 2. Pengingat Angsuran Jatuh Tempo (Strip Ringkas)
                    if (!member.isCalon && activeLoan != null && dueInstallment != null) ...[
                      _buildDueLoanAlert(activeLoan, dueInstallment),
                      const SizedBox(height: 16),
                    ],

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

  String _resolveGreetingEyebrow() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) {
      return 'Sampurasun • Selamat Pagi';
    }
    if (hour >= 11 && hour < 15) {
      return 'Sampurasun • Selamat Siang';
    }
    if (hour >= 15 && hour < 18) {
      return 'Sampurasun • Selamat Sore';
    }
    return 'Sampurasun • Selamat Malam';
  }

  // =========================================================
  // WIDGET: HERO HEADER DENGAN GRADASI EMERALD-TO-WHITE ALA SPLASH SCREEN
  // =========================================================
  Widget _buildHeroHeader(MemberProfile member) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            AppColors.secondary,
            Color(0xFFA7E8CE),
            AppColors.background,
          ],
          stops: [0.0, 0.28, 0.56, 0.80, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Crisp White Greeting di atas Gradasi Emerald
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
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 1.8,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white.withValues(alpha: 0.22),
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
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.person_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person_rounded,
                                      color: Colors.white,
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
                              Text(
                                _resolveGreetingEyebrow(),
                                style: iOSTypography.caption1(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  weight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                member.fullName,
                                style: iOSTypography.headline(
                                  color: Colors.white,
                                  weight: FontWeight.w700,
                                ),
                                maxLines: 1,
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
              const SizedBox(height: 16),

              // Floating Crisp White Balance Card di atas Transisi Gradasi Emerald -> Putih
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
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
                                        color: AppColors.mutedText,
                                        weight: FontWeight.w600,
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
                                        color: AppColors.lightText,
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
                                style: iOSTypography.heroBalance(color: AppColors.dark),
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
                              color: member.isCalon ? const Color(0xFFFEF3C7) : AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: member.isCalon ? const Color(0xFFFDE68A) : AppColors.primaryBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  member.isCalon ? Icons.hourglass_top_rounded : Icons.trending_up_rounded,
                                  size: 13,
                                  color: member.isCalon ? const Color(0xFF92400E) : AppColors.primaryDark,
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
                                      color: member.isCalon ? const Color(0xFF92400E) : AppColors.primaryDark,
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

                    // Struktur 3 Pilar Simpanan Koperasi
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.cardBorder,
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        children: [
                          // Pilar 1: Pokok + Wajib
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
                                accentColor: AppColors.primary,
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 38,
                            color: AppColors.cardBorder,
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
                                accentColor: const Color(0xFF0284C7),
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 38,
                            color: AppColors.cardBorder,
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
                                accentColor: AppColors.accentDark,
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
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.28),
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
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
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedText,
                    letterSpacing: 0.1,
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
                color: AppColors.dark,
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
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // WIDGET: PENGINGAT JATUH TEMPO RINGKAS (STRIP COMPACT)
  // =========================================================
  Widget _buildDueLoanAlert(
    LoanRecord activeLoan,
    LoanInstallment dueInstallment,
  ) {
    final rawDue = dueInstallment.dueDate.trim();
    final dt = DateTime.tryParse(rawDue);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final shortDue = dt != null
        ? '${dt.day} ${months[dt.month - 1]} ${dt.year}'
        : (rawDue.length >= 10 && rawDue.contains('-') ? rawDue.substring(0, 10) : rawDue);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: widget.onOpenPayInstallment,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFEE2E2), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.event_note_rounded,
                  size: 20,
                  color: AppColors.alertRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Cicilan Bulan ke-${dueInstallment.monthIndex}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.mutedText,
                            ),
                          ),
                          if (shortDue.isNotEmpty) ...[
                            const TextSpan(
                              text: ' • ',
                              style: TextStyle(fontSize: 11, color: AppColors.lightText),
                            ),
                            TextSpan(
                              text: 'Jatuh tempo $shortDue',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.alertRed,
                              ),
                            ),
                          ],
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatRupiah(dueInstallment.nominal),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      activeLoan.businessName,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.lightText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.alertRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Bayar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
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
                        const Flexible(
                          child: Text(
                            'Portal Pengurus Aktif',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            title.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 9.5,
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
        color: const Color(0xFF09A46E),
        bgColor: const Color(0xFFE8F7F1),
        onTap: isCalon && !(widget.member.isStep3PaymentPending)
            ? () => _showCalonAccessRestrictionSheet(context, 'Setoran Simpanan')
            : widget.onOpenDeposit,
      ),
      _QuickServiceItem(
        icon: Icons.storefront_rounded,
        label: 'Pinjaman',
        color: const Color(0xFF0284C7),
        bgColor: const Color(0xFFE0F2FE),
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Pengajuan Pinjaman') : widget.onOpenApplyLoan,
      ),
      _QuickServiceItem(
        icon: Icons.payments_rounded,
        label: 'Cicilan',
        color: const Color(0xFFD97706),
        bgColor: const Color(0xFFFEF3C7),
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Pembayaran Angsuran') : widget.onOpenPayInstallment,
      ),
      _QuickServiceItem(
        icon: Icons.auto_awesome_rounded,
        label: 'Sahabat AI',
        color: const Color(0xFF8B5CF6),
        bgColor: const Color(0xFFEDE9FE),
        onTap: () => widget.onNavigateTab(3),
      ),
      _QuickServiceItem(
        icon: Icons.account_balance_wallet_rounded,
        label: 'Simpanan',
        color: const Color(0xFF059669),
        bgColor: const Color(0xFFD1FAE5),
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Buku Simpanan') : () => widget.onNavigateTab(2),
      ),
      _QuickServiceItem(
        icon: Icons.receipt_long_rounded,
        label: 'Tagihan',
        color: const Color(0xFFEA580C),
        bgColor: const Color(0xFFFFEDD5),
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Rincian Tagihan') : () => widget.onNavigateTab(1),
      ),
      _QuickServiceItem(
        icon: Icons.calculate_rounded,
        label: 'Simulasi',
        color: const Color(0xFF4F46E5),
        bgColor: const Color(0xFFEEF2FF),
        onTap: isCalon ? () => _showCalonAccessRestrictionSheet(context, 'Simulasi Pinjaman') : widget.onOpenApplyLoan,
      ),
      _QuickServiceItem(
        icon: Icons.support_agent_rounded,
        label: 'Tim Desa',
        color: const Color(0xFF10B981),
        bgColor: const Color(0xFFECFDF5),
        onTap: () => showTimDesaSupportSheet(
          context,
          member: widget.member,
          appState: widget.appState,
        ),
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
          const SizedBox(height: 14),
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
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: item.bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                item.icon,
                color: item.color,
                size: 23,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ],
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
                              color: Color(0xFFF1F5F9),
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
                      color: Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_outlined,
                      color: AppColors.mutedText,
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
  String? _resolveCmsImageUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:image')) {
      return trimmed;
    }
    final apiBase = ApiService().baseUrl;
    final hostBase = apiBase.endsWith('/api')
        ? apiBase.substring(0, apiBase.length - 4)
        : apiBase;
    if (trimmed.startsWith('/')) {
      return '$hostBase$trimmed';
    }
    return '$hostBase/$trimmed';
  }

  List<_NewsDealItem> _buildNewsDealItems() {
    final deals = <_NewsDealItem>[];

    // 1. Ambil kabar & info desa khusus Mobile dari CMS backend (`mobileNews`)
    final cmsMobileNews = widget.appState?.cmsData?.mobileNews ?? [];
    const fallbackCovers = [
      'assets/images/news_pelatihan.jpg',
      'assets/images/news_umkm.jpg',
      'assets/images/news_shu.jpg',
    ];
    for (var i = 0; i < cmsMobileNews.length; i++) {
      final g = cmsMobileNews[i];
      final hasDesc = g.description.trim().isNotEmpty;
      final metaSummary = [
        if (g.date.trim().isNotEmpty) g.date.trim(),
        if (g.location.trim().isNotEmpty) g.location.trim(),
      ].join(' • ');
      deals.add(
        _NewsDealItem(
          category: g.category.isNotEmpty ? g.category : 'KABAR KOPERASI',
          title: g.title,
          subtitle: hasDesc
              ? g.description
              : (metaSummary.isNotEmpty
                    ? metaSummary
                    : 'Informasi kegiatan resmi koperasi dan desa.'),
          fullContent: hasDesc
              ? g.description
              : 'Kegiatan "${g.title}" merupakan agenda resmi Koperasi Jasa Buruh Migran Indramayu yang tercatat pada portal informasi desa.',
          date: g.date.trim().isNotEmpty ? g.date.trim() : null,
          location: g.location.trim().isNotEmpty ? g.location.trim() : null,
          imageUrl: _resolveCmsImageUrl(g.imageUrl),
          assetImage: fallbackCovers[i % fallbackCovers.length],
          badgeColor: AppColors.primaryDark,
          icon: Icons.newspaper_rounded,
          isOfficialCms: true,
        ),
      );
    }

    // 2. Berita & Info bawaan sebagai pelengkap
    deals.addAll([
      _NewsDealItem(
        category: 'Bagi Hasil',
        title: 'Bagi Hasil SHU Periode 2026 Segera Cair',
        subtitle:
            'Seluruh anggota aktif berhak menerima dividen berdasarkan simpanan dan keaktifan modal.',
        fullContent:
            'Pembagian Sisa Hasil Usaha (SHU) Periode 2026 dihitung secara transparan berdasarkan akumulasi Simpanan Pokok, Simpanan Wajib, serta kontribusi partisipasi usaha anggota sepanjang tahun buku.\n\nPastikan status keanggotaan Anda aktif dan simpanan wajib rutin terpenuhi agar pencairan SHU langsung masuk ke rekening atau saldo simpanan sukarela Anda.',
        date: 'Periode Tahun Buku 2026',
        location: 'Kantor Koperasi, Karanganyar',
        assetImage: 'assets/images/news_shu.jpg',
        badgeColor: AppColors.primary,
        icon: Icons.card_giftcard_rounded,
        actionLabel: 'Lihat Simpanan',
        onActionTap: () => widget.onNavigateTab(2),
      ),
      _NewsDealItem(
        category: 'Pinjaman UMKM',
        title: 'Bunga Ringan 0.8% untuk Modal Warung & Tani',
        subtitle:
            'Fasilitas modal usaha produktif bagi purna buruh migran dan keluarga di Indramayu.',
        fullContent:
            'Program pembiayaan produktif Koperasi Jasa Buruh Migran hadir dengan margin ringan 0.8% flat per bulan untuk membantu keluarga dan purna PMI mengembangkan usaha warung, pertanian, perikanan, dan UMKM desa.\n\nPengajuan dapat dilakukan langsung melalui aplikasi dengan proses verifikasi cepat oleh pengurus serta pilihan tenor cicilan yang fleksibel.',
        date: 'Program Berjalan 2026',
        location: 'Kec. Pasekan, Kab. Indramayu',
        assetImage: 'assets/images/news_umkm.jpg',
        badgeColor: const Color(0xFF0284C7),
        icon: Icons.trending_up_rounded,
        actionLabel: 'Ajukan Pinjaman',
        onActionTap: widget.onOpenApplyLoan,
      ),
      _NewsDealItem(
        category: 'Pelatihan',
        title: 'Pendampingan Manajemen Keuangan & Bisnis',
        subtitle:
            'Bimbingan berkala bersama tim pendamping lapangan desa dan asisten digital Kiko AI.',
        fullContent:
            'Koperasi secara rutin mengadakan pendampingan literasi keuangan keluarga, pencatatan arus kas UMKM, dan strategi pengembangan usaha desa bagi anggota maupun calon anggota.\n\nAnda juga dapat berkonsultasi kapan saja selama 24 jam melalui fitur Konsultan Kiko AI untuk simulasi angsuran, perencanaan modal, dan informasi layanan koperasi.',
        date: 'Jadwal Rutin Bulanan',
        location: 'Balai Desa & Online (Kiko AI)',
        assetImage: 'assets/images/news_pelatihan.jpg',
        badgeColor: AppColors.accentDark,
        icon: Icons.lightbulb_outline_rounded,
        actionLabel: 'Tanya Kiko AI',
        onActionTap: () => showKikoMascotSheet(
          context,
          initialState: KikoState.aiConsultant,
          memberName: widget.member.fullName.split(' ').first,
        ),
      ),
    ]);

    return deals;
  }

  Widget _buildDanaNewsAndDeals() {
    final deals = _buildNewsDealItems();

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
                        color: AppColors.textMain,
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
              onTap: () => _showAllNewsSheet(deals),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 236,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: deals.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (ctx, idx) {
              final it = deals[idx];
              return Container(
                width: 248,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _showNewsDetailSheet(it),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cover Foto di Atas Card
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(19),
                          ),
                          child: SizedBox(
                            height: 106,
                            width: double.infinity,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _buildNewsCoverPhoto(
                                  it,
                                  height: 106,
                                  width: double.infinity,
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.24),
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.14),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.94),
                                      borderRadius: BorderRadius.circular(8),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.08,
                                          ),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      it.category,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: it.badgeColor,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      it.icon,
                                      size: 14,
                                      color: it.badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Konten Teks Ringkas & Aksi Detail
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  it.title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.dark,
                                    height: 1.25,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  it.subtitle,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.mutedText,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const Spacer(),
                                Row(
                                  children: [
                                    if (it.date != null && it.date!.isNotEmpty) ...[
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 11.5,
                                        color: AppColors.lightText,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          it.date!,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.lightText,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ] else
                                      const Spacer(),
                                    Text(
                                      'Detail',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: it.badgeColor,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 10,
                                      color: it.badgeColor,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAllNewsSheet(List<_NewsDealItem> deals) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kabar Koperasi & Info Desa',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark,
                                ),
                              ),
                              Text(
                                'Ketuk salah satu info untuk membaca detail lengkap',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      itemCount: deals.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final it = deals[idx];
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                Navigator.pop(ctx);
                                _showNewsDetailSheet(it);
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: SizedBox(
                                        width: 78,
                                        height: 78,
                                        child: _buildNewsCoverPhoto(
                                          it,
                                          height: 78,
                                          width: 78,
                                          compactFallback: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: it.badgeColor.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              it.category,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: it.badgeColor,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            it.title,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.dark,
                                              height: 1.25,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            it.subtitle,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.mutedText,
                                              height: 1.35,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Padding(
                                      padding: EdgeInsets.only(top: 12),
                                      child: Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppColors.lightText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNewsCoverPhoto(
    _NewsDealItem item, {
    required double height,
    double? width,
    bool compactFallback = false,
  }) {
    Widget buildFallback() {
      if (item.assetImage != null && item.assetImage!.isNotEmpty) {
        return Image.asset(
          item.assetImage!,
          height: height,
          width: width,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => compactFallback
              ? Container(
                  height: height,
                  width: width,
                  color: item.badgeColor.withValues(alpha: 0.12),
                  child: Icon(item.icon, color: item.badgeColor, size: 24),
                )
              : _buildNewsBannerFallback(item),
        );
      }
      if (compactFallback) {
        return Container(
          height: height,
          width: width,
          color: item.badgeColor.withValues(alpha: 0.12),
          child: Icon(item.icon, color: item.badgeColor, size: 24),
        );
      }
      return _buildNewsBannerFallback(item);
    }

    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return Image.network(
        item.imageUrl!,
        height: height,
        width: width,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: height,
            width: width,
            color: AppColors.primaryLight,
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => buildFallback(),
      );
    }

    return buildFallback();
  }

  void _showNewsDetailSheet(_NewsDealItem item) {
    final hasAction = item.actionLabel != null && item.onActionTap != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.74,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: _buildNewsCoverPhoto(
                              item,
                              height: 196,
                              width: double.infinity,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4.5,
                                ),
                                decoration: BoxDecoration(
                                  color: item.badgeColor.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.category,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: item.badgeColor,
                                  ),
                                ),
                              ),
                              if (item.date != null && item.date!.isNotEmpty)
                                _buildMetaChip(
                                  Icons.calendar_today_rounded,
                                  item.date!,
                                ),
                              if (item.location != null &&
                                  item.location!.isNotEmpty)
                                _buildMetaChip(
                                  Icons.location_on_rounded,
                                  item.location!,
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                              height: 1.3,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1, color: AppColors.cardBorder),
                          const SizedBox(height: 14),
                          Text(
                            (item.fullContent != null &&
                                    item.fullContent!.trim().isNotEmpty)
                                ? item.fullContent!
                                : item.subtitle,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textMain,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.verified_rounded,
                                    color: AppColors.primary,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item.isOfficialCms
                                        ? 'Dipublikasikan resmi oleh Pengurus Koperasi Jasa Buruh Migran Indramayu.'
                                        : 'Informasi resmi layanan Koperasi Jasa Buruh Migran Indramayu.',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.mutedText,
                                      height: 1.35,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      22,
                      12,
                      22,
                      MediaQuery.of(ctx).padding.bottom + 16,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                        top: BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                    child: hasAction
                        ? Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.mutedText,
                                    side: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text(
                                    'Tutup',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    item.onActionTap!();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Text(
                                    item.actionLabel!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                'Tutup',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNewsBannerFallback(_NewsDealItem item) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            item.badgeColor.withValues(alpha: 0.14),
            AppColors.primaryLight,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: item.badgeColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: item.badgeColor.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(item.icon, color: item.badgeColor, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kabar Koperasi & Info Desa',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: item.badgeColor,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Informasi Resmi Koperasi Jasa Buruh Migran',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.mutedText),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedText,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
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
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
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
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.auto_awesome_rounded, size: 10, color: AppColors.primary),
                                SizedBox(width: 3),
                                Text(
                                  'AI',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.dark,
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
                            ? (widget.activeLoan!.hasDueInstallment
                                ? '"Halo ${widget.member.fullName}, pinjaman ${widget.activeLoan!.businessName} memiliki ${widget.activeLoan!.dueInstallmentsCount} angsuran jatuh tempo/terlambat dengan sisa pokok ${_formatRupiah(widget.activeLoan!.remainingBalance)}. Yuk cek detail jadwal di menu Tagihan atau tanya Sahabat AI."'
                                : '"Halo ${widget.member.fullName}, pinjaman usaha ${widget.activeLoan!.businessName} Anda berjalan lancar dengan sisa pokok ${_formatRupiah(widget.activeLoan!.remainingBalance)}. Sisihkan sebagian laba harian ke Simpanan Sukarela untuk pelunasan tepat waktu."')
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
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(21)),
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                      color: AppColors.mutedText,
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
                          color: AppColors.dark,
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
  final VoidCallback onTap;

  const _QuickServiceItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
}

class _NewsDealItem {
  final String category;
  final String title;
  final String subtitle;
  final String? fullContent;
  final String? date;
  final String? location;
  final String? imageUrl;
  final String? assetImage;
  final Color badgeColor;
  final IconData icon;
  final bool isOfficialCms;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const _NewsDealItem({
    required this.category,
    required this.title,
    required this.subtitle,
    this.fullContent,
    this.date,
    this.location,
    this.imageUrl,
    this.assetImage,
    required this.badgeColor,
    required this.icon,
    this.isOfficialCms = false,
    this.actionLabel,
    this.onActionTap,
  });
}