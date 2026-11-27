import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/loan_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/top_notification.dart';

class LoansScreen extends StatefulWidget {
  final LoanRecord? activeLoan;
  final List<LoanRecord> loanHistory;
  final VoidCallback onOpenApplyLoan;
  final VoidCallback onOpenPayInstallment;
  final Future<void> Function()? onRefresh;

  const LoansScreen({
    super.key,
    required this.activeLoan,
    required this.loanHistory,
    required this.onOpenApplyLoan,
    required this.onOpenPayInstallment,
    this.onRefresh,
  });

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  int _selectedTab = 0; // 0: Aktif, 1: Riwayat

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  BoxDecoration _heroCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.cardBorder),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF064E3B).withValues(alpha: 0.12),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }

  BoxDecoration _sectionCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.cardBorder),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Future<void> _handleRefresh() async {
    if (widget.onRefresh == null) return;
    await widget.onRefresh!();
    if (mounted) {
      TopNotification.success(
        context,
        'Data pinjaman berhasil disinkronkan!',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loan = widget.activeLoan;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: widget.onRefresh ?? () async {},
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. HERO EMERALD-TO-CANVAS HEADER (Selaras Onboarding & Splash)
                    _buildHeroHeader(loan),

                    // 2. KONTEN UTAMA DI ATAS KANVAS BERSIH
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Segmented Switcher Pill (Ala Profile / Onboarding)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0)
                                  .withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _buildSegmentButton(
                                    index: 0,
                                    label:
                                        'Pinjaman Aktif (${loan != null ? 1 : 0})',
                                  ),
                                ),
                                Expanded(
                                  child: _buildSegmentButton(
                                    index: 1,
                                    label:
                                        'Riwayat Lunas (${widget.loanHistory.length})',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (_selectedTab == 0) ...[
                            if (loan != null) ...[
                              // AI Kelayakan Card (jika ada analisis AI)
                              if (loan.aiProposalSummary != null) ...[
                                _buildAiScoreBanner(loan.aiProposalSummary!),
                                const SizedBox(height: 14),
                              ],

                              // Jadwal Angsuran Card (Gaya Onboarding _buildMiniSavingsRow)
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: _sectionCardDecoration(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: _buildSectionTitle(
                                            'Jadwal Angsuran',
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryLight,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: AppColors.primaryBorder,
                                            ),
                                          ),
                                          child: Text(
                                            '${loan.paidInstallmentsCount}/${loan.installments.length} Lunas',
                                            style: iOSTypography.pill(
                                              color: AppColors.primaryDark,
                                              fontSize: 10,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    ...loan.installments.map(
                                      (inst) => _buildInstallmentTile(inst),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Info SHU & Rollover Banner (Gaya Trust Banner)
                              _buildShuTrustBanner(loan),
                            ] else ...[
                              // Empty State Card Ringkas jika belum punya pinjaman
                              _buildEmptyFeatureBenefitsCard(),
                            ],
                          ] else ...[
                            if (widget.loanHistory.isEmpty)
                              _buildEmptyHistoryCard()
                            else
                              ...widget.loanHistory.map(
                                (lh) => _buildHistoryCard(lh),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. ONE FIXED FULL-WIDTH CTA BAR (Konsisten & Stabil, Tidak Berubah-Ubah)
          _buildFixedBottomActionBar(loan),
        ],
      ),
    );
  }

  Widget _buildHeroHeader(LoanRecord? loan) {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Brand Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Migrant Care • Pembiayaan UMKM',
                          style: iOSTypography.caption1(
                            color: Colors.white.withValues(alpha: 0.88),
                            weight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pinjaman Modal Usaha',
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
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.onRefresh != null) ...[
                        _buildHeaderIconButton(
                          icon: Icons.sync_rounded,
                          tooltip: 'Sinkronisasi Data',
                          onTap: _handleRefresh,
                        ),
                        const SizedBox(width: 8),
                      ],
                      _buildHeaderIconButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Ajukan Pinjaman Baru',
                        onTap: widget.onOpenApplyLoan,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Floating Crisp Hero Card
              if (loan != null)
                _buildActiveLoanHeroCard(loan)
              else
                _buildEmptyLoanHeroCard(),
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
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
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
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildActiveLoanHeroCard(LoanRecord loan) {
    final totalCount = loan.installments.isNotEmpty
        ? loan.installments.length
        : (loan.tenureMonths > 0 ? loan.tenureMonths : 1);
    final paidCount = loan.paidInstallmentsCount;
    final hasDue = loan.hasDueInstallment;

    return Container(
      decoration: _heroCardDecoration(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Business Row + Status Pill
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.businessName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: iOSTypography.subhead(
                        color: AppColors.dark,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${loan.businessSector} • ${loan.loanNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: iOSTypography.caption2(
                        color: AppColors.mutedText,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'BERJALAN',
                      style: iOSTypography.pill(
                        color: AppColors.primaryDark,
                        fontSize: 9.5,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hero Balance Metric
          Text(
            'Sisa Kewajiban Pelunasan',
            style: iOSTypography.footnote(
              color: AppColors.mutedText,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatRupiah(loan.remainingBalance),
            style: iOSTypography.heroBalance(
              color: AppColors.dark,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),

          // Indikator Progres Kapsul Bergaya Onboarding
          _buildCapsuleProgressRow(
            paidCount: paidCount,
            totalCount: totalCount,
            hasDue: hasDue,
          ),
          const SizedBox(height: 14),

          // Strip 3 Metrik di Dalam Hero Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder, width: 0.9),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildHeroMetricCol(
                    label: 'Pokok Pinjaman',
                    value: _formatRupiah(loan.principalAmount),
                    dotColor: AppColors.primary,
                  ),
                ),
                Container(width: 1, height: 30, color: AppColors.cardBorder),
                Expanded(
                  child: _buildHeroMetricCol(
                    label: 'Tenor',
                    value: '${loan.tenureMonths} Bulan',
                    dotColor: const Color(0xFF0284C7),
                  ),
                ),
                Container(width: 1, height: 30, color: AppColors.cardBorder),
                Expanded(
                  child: _buildHeroMetricCol(
                    label: 'Admin SHU',
                    value: _formatRupiah(loan.adminFee),
                    dotColor: AppColors.accentDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFixedBottomActionBar(LoanRecord? loan) {
    final hasActiveLoan = loan != null;
    final label =
        hasActiveLoan ? 'Bayar Angsuran Aktif' : 'Ajukan Modal Usaha';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            if (hasActiveLoan) {
              widget.onOpenPayInstallment();
            } else {
              widget.onOpenApplyLoan();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF111827),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  /// Empty Hero Card terinspirasi langsung dari Slide 2 OnboardingScreen (_buildLoanHeroVisual).
  Widget _buildEmptyLoanHeroCard() {
    return Container(
      decoration: _heroCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
            child: SizedBox(
              height: 142,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/news_umkm.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.primaryLight,
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.12),
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.trending_up_rounded,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Jasa Ringan mulai 0,5%/bln',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Text(
                      'PEMBIAYAAN UMKM PRODUKTIF',
                      style: iOSTypography.pill(
                        color: AppColors.primaryDark,
                        fontSize: 10,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Modal Usaha Produktif,\nTransparan & Bunga Ringan.',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                    height: 1.24,
                    letterSpacing: -0.45,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kembangkan warung, pertanian, dan usaha keluarga desa dengan simulasi Sahabat AI serta cicilan QRIS & BRILink.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.mutedText,
                    height: 1.48,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _buildMiniOnboardingPill(
                      icon: Icons.storefront_rounded,
                      label: 'Warung & Tani',
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    _buildMiniOnboardingPill(
                      icon: Icons.qr_code_2_rounded,
                      label: 'QRIS & BRILink',
                      color: const Color(0xFF0284C7),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniOnboardingPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCapsuleProgressRow({
    required int paidCount,
    required int totalCount,
    required bool hasDue,
  }) {
    final safeTotal = totalCount < 1 ? 1 : totalCount;
    final segments = safeTotal > 8 ? 8 : safeTotal;
    final filledSegments = ((paidCount / safeTotal) * segments).round().clamp(
      0,
      segments,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Progres Pelunasan ($paidCount dari $safeTotal Cicilan)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: iOSTypography.caption2(
                  color: AppColors.mutedText,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${((paidCount / safeTotal) * 100).round()}%',
              style: iOSTypography.caption2(
                color: AppColors.primaryDark,
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: List.generate(segments, (i) {
            final isPaid = i < filledSegments;
            final isNextDue = !isPaid && i == filledSegments && hasDue;
            return Expanded(
              child: Container(
                height: 7,
                margin: EdgeInsets.only(right: i == segments - 1 ? 0 : 5),
                decoration: BoxDecoration(
                  color: isPaid
                      ? AppColors.primary
                      : (isNextDue
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildHeroMetricCol({
    required String label,
    required String value,
    required Color dotColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiScoreBanner(Map<String, dynamic> aiSummary) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _sectionCardDecoration(),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(2.5),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/sahabat_ai_orb.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 18,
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
                  'Skor Kelayakan Sahabat AI: ${aiSummary['feasibilityScore']}/100',
                  style: iOSTypography.footnote(
                    color: AppColors.primaryDark,
                    weight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${aiSummary['recommendation'] ?? 'Layak dibiayai sesuai profil usaha'}',
                  style: iOSTypography.caption2(
                    color: AppColors.mutedText,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShuTrustBanner(LoanRecord loan) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transparansi SHU & Perpanjangan',
                  style: iOSTypography.footnote(
                    color: AppColors.primaryDark,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Admin awal ${_formatRupiah(loan.adminFee)} masuk 100% ke SHU anggota. Perpanjangan siklus otomatis (+Rp 30.000/3 bulan) juga dicatat transparan ke SHU.',
                  style: iOSTypography.caption2(
                    color: AppColors.mutedText,
                    weight: FontWeight.w500,
                  ).copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFeatureBenefitsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Keunggulan Pembiayaan Koperasi'),
          const SizedBox(height: 14),
          _buildFeatureBenefitRow(
            icon: Icons.verified_rounded,
            title: 'Bunga & Jasa Transparan',
            sub: 'Mulai 0,5%–1,5%/bulan tanpa biaya tersembunyi',
            color: AppColors.primary,
          ),
          const SizedBox(height: 10),
          _buildFeatureBenefitRow(
            icon: Icons.auto_awesome_rounded,
            title: 'Simulasi Usaha dengan Sahabat AI',
            sub: 'Hitung proyeksi laba & cicilan aman sebelum mengajukan',
            color: const Color(0xFF0284C7),
          ),
          const SizedBox(height: 10),
          _buildFeatureBenefitRow(
            icon: Icons.card_giftcard_rounded,
            title: 'Berpartisipasi Langsung di SHU',
            sub: 'Setiap cicilan berkontribusi pada pembagian SHU tahunan',
            color: AppColors.accentDark,
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureBenefitRow({
    required IconData icon,
    required String title,
    required String sub,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: _sectionCardDecoration(),
      alignment: Alignment.center,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.history_edu_rounded,
              size: 26,
              color: AppColors.lightText,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum Ada Riwayat Pinjaman',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pinjaman modal usaha yang telah lunas 100% akan otomatis tersimpan di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.mutedText,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(LoanRecord lh) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: _sectionCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showLoanDetailSheet(lh),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lh.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lh.loanNumber} • Lunas 100%',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatRupiah(lh.principalAmount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Rincian >',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.lightText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 15,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: iOSTypography.subhead(
              color: AppColors.dark,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentButton({required int index, required String label}) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppColors.primaryDark : AppColors.mutedText,
          ),
        ),
      ),
    );
  }

  Widget _buildInstallmentTile(LoanInstallment inst) {
    Color statusColor;
    Color statusBg;
    String statusLabel;
    IconData statusIcon;

    switch (inst.status) {
      case InstallmentStatus.paid:
        statusColor = AppColors.primary;
        statusBg = AppColors.primaryLight;
        statusLabel = 'Lunas';
        statusIcon = Icons.check_circle_rounded;
        break;
      case InstallmentStatus.due:
        statusColor = AppColors.alertRed;
        statusBg = const Color(0xFFFFF1F2);
        statusLabel = 'Jatuh Tempo';
        statusIcon = Icons.error_outline_rounded;
        break;
      case InstallmentStatus.upcoming:
        statusColor = AppColors.mutedText;
        statusBg = const Color(0xFFF1F5F9);
        statusLabel = 'Mendatang';
        statusIcon = Icons.schedule_rounded;
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: inst.status == InstallmentStatus.due
            ? const Color(0xFFFFF8F9)
            : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {
            if (inst.status == InstallmentStatus.due) {
              widget.onOpenPayInstallment();
            } else if (inst.status == InstallmentStatus.paid) {
              _showPaidReceiptSheet(inst);
            } else {
              TopNotification.info(
                context,
                'Angsuran Bulan ke-${inst.monthIndex} jatuh tempo pada ${inst.dueDate}.',
              );
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: inst.status == InstallmentStatus.due
                    ? const Color(0xFFFECDD3)
                    : AppColors.cardBorder,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(statusIcon, size: 17, color: statusColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bulan ke-${inst.monthIndex}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        inst.status == InstallmentStatus.paid
                            ? 'Ketuk untuk bukti bayar'
                            : (inst.status == InstallmentStatus.due
                                ? 'Jatuh tempo • Bayar sekarang'
                                : inst.dueDate),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: inst.status == InstallmentStatus.paid
                              ? AppColors.primaryDark
                              : (inst.status == InstallmentStatus.due
                                  ? AppColors.alertRed
                                  : AppColors.mutedText),
                        ),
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
                      _formatRupiah(inst.nominal),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: inst.status == InstallmentStatus.paid
                            ? AppColors.primaryDark
                            : AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPaidReceiptSheet(LoanInstallment inst) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bukti Angsuran ke-${inst.monthIndex}',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      const Text(
                        'Terverifikasi Bendahara Koperasi',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _buildReceiptRow(
                    'Nominal Dibayar',
                    _formatRupiah(inst.nominal),
                    isBold: true,
                  ),
                  const Divider(height: 18, color: AppColors.cardBorder),
                  _buildReceiptRow('Jatuh Tempo', inst.dueDate),
                  const SizedBox(height: 8),
                  _buildReceiptRow(
                    'Tanggal Terbayar',
                    inst.paidAt ?? inst.dueDate,
                  ),
                  const SizedBox(height: 8),
                  _buildReceiptRow(
                    'No. Referensi Struk',
                    inst.receiptNumber ?? 'REC-2026-PMI-${inst.monthIndex}88',
                  ),
                  const SizedBox(height: 8),
                  _buildReceiptRow(
                    'Status Verifikasi',
                    'Lunas Terverifikasi',
                    statusColor: AppColors.primaryDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoanDetailSheet(LoanRecord lh) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lh.businessName,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      Text(
                        '${lh.loanNumber} • Lunas 100%',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _buildReceiptRow(
                    'Plafon Pokok',
                    _formatRupiah(lh.principalAmount),
                    isBold: true,
                  ),
                  const Divider(height: 18, color: AppColors.cardBorder),
                  _buildReceiptRow('Sektor Usaha', lh.businessSector),
                  const SizedBox(height: 8),
                  _buildReceiptRow('Tenor', '${lh.tenureMonths} Bulan'),
                  const SizedBox(height: 8),
                  _buildReceiptRow(
                    'Sisa Pelunasan',
                    'Rp 0 (Lunas Total)',
                    statusColor: AppColors.primaryDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Rincian Cicilan Terselesaikan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 8),
            ...lh.installments.map(
              (inst) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Bulan ke-${inst.monthIndex} • Lunas',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(
                      _formatRupiah(inst.nominal),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(
    String label,
    String value, {
    bool isBold = false,
    Color? statusColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.mutedText),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: statusColor ?? AppColors.dark,
          ),
        ),
      ],
    );
  }
}
