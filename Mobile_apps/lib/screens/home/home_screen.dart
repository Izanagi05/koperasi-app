import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../models/loan_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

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
  int _selectedFilterIndex = 0;

  final List<String> _filters = [
    'Semua',
    'Pinjaman Modal',
    'Simpanan',
    'Sahabat AI',
    'UMKM Indramayu',
  ];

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

                    // Tagihan Angsuran Jatuh Tempo (Jika Ada)
                    if (activeLoan != null && dueInstallment != null) ...[
                      _buildDueLoanAlert(activeLoan, dueInstallment),
                      const SizedBox(height: 16),
                    ],

                    // Featured Showcase Card (Ref: Image 2 "Future Assets" style)
                    _buildFeatureShowcaseCard(),
                    const SizedBox(height: 18),

                    // Category Filter Chips (Ref: Image 1 & 2)
                    _buildCategoryFilterChips(),
                    const SizedBox(height: 18),

                    // Bento Grid Section (Ref: Image 1)
                    _buildBentoSection(member),
                    const SizedBox(height: 18),

                    // Dynamic CMS Services from Website
                    _buildDynamicCmsServices(),
                    const SizedBox(height: 18),

                    // Sahabat AI Usaha Koperasi Section
                    _buildAiInsightCard(),
                    const SizedBox(height: 18),

                    // Rincian Simpanan Anggota Koperasi
                    _buildSavingsBreakdownCard(member),

                    // Extra spacing so floating bottom navigation doesn't block content
                    const SizedBox(height: 96),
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
                          backgroundColor: AppColors.primaryLight,
                          child: ClipOval(
                            child: Image.network(
                              member.avatarUrl,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) => const Icon(
                                    Icons.person_rounded,
                                    color: AppColors.primaryDark,
                                    size: 22,
                                  ),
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
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppColors.primaryBorder,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    member.categoryLabel.toUpperCase(),
                                    style: iOSTypography.caption2(
                                      color: AppColors.primaryMedium,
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Tidak ada notifikasi baru hari ini.',
                        ),
                        duration: Duration(seconds: 2),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.trending_up_rounded,
                              size: 14,
                              color: Color(0xFFD4E8DC),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '+8.5% SHU',
                              style: iOSTypography.pill(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Divider inside card
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 16),

                  // Quick Actions Bar: 4 Translucent Squircles
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSquircleAction(
                        icon: Icons.add_business_rounded,
                        label: 'Ajukan Modal',
                        onTap: widget.onOpenApplyLoan,
                      ),
                      _buildSquircleAction(
                        icon: Icons.savings_rounded,
                        label: 'Setor Simpanan',
                        onTap: widget.onOpenDeposit,
                      ),
                      _buildSquircleAction(
                        icon: Icons.receipt_long_rounded,
                        label: 'Bayar Cicilan',
                        onTap: widget.onOpenPayInstallment,
                      ),
                      _buildSquircleAction(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Sahabat AI',
                        isHighlight: true,
                        onTap: () => widget.onNavigateTab(3),
                      ),
                    ],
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

  Widget _buildSquircleAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isHighlight = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color:
                      isHighlight
                          ? AppColors.primary.withValues(alpha: 0.28)
                          : Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        isHighlight
                            ? AppColors.primary.withValues(alpha: 0.7)
                            : Colors.white.withValues(alpha: 0.22),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: isHighlight ? const Color(0xFFD4E8DC) : Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: iOSTypography.caption2(
                  color: Colors.white,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: Color(0xFFE11D48),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Jatuh Tempo Angsuran',
                        style: iOSTypography.subhead(
                          color: const Color(0xFF9F1239),
                          weight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  dueInstallment.dueDate,
                  style: iOSTypography.caption2(
                    color: const Color(0xFFBE123C),
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Tagihan Bulan ke-${dueInstallment.monthIndex}: ${_formatRupiah(dueInstallment.nominal)}',
            style: iOSTypography.headline(
              color: const Color(0xFF881337),
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Unit Usaha: ${activeLoan.businessName}',
            style: iOSTypography.footnote(color: const Color(0xFF9F1239)),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: widget.onOpenPayInstallment,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Center(
              child: Text(
                'Bayar Angsuran Sekarang (Verifikasi AI)',
                style: iOSTypography.button(fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // WIDGET: FEATURE SHOWCASE BANNER (Ref: Image 2 Future Assets)
  // =========================================================
  Widget _buildFeatureShowcaseCard() {
    final cmsHero = widget.appState?.cmsData?.hero;
    final badgeText =
        (cmsHero != null && cmsHero.badge.isNotEmpty)
            ? cmsHero.badge
            : 'PROGRAM KHUSUS PMI INDRAMAYU';
    final titleText =
        (cmsHero != null && cmsHero.titleHighlight.isNotEmpty)
            ? '${cmsHero.titleLine1.isNotEmpty ? "${cmsHero.titleLine1} " : ""}${cmsHero.titleHighlight}'
            : 'Modal Usaha Produktif PMI Purna';
    final descText =
        (cmsHero != null && cmsHero.description.isNotEmpty)
            ? cmsHero.description
            : 'Plafon s/d Rp 25 Juta dengan Bunga Rendah 0.8% flat. Verifikasi scoring kelayakan otomatis dengan Sahabat AI.';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 12,
                        color: AppColors.primaryMedium,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: iOSTypography.caption2(
                            color: AppColors.primaryMedium,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: AppColors.lightText,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            titleText,
            style: iOSTypography.title3(
              color: AppColors.dark,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            descText,
            style: iOSTypography.footnote(
              color: AppColors.mutedText,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onOpenApplyLoan,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Text(
                        'Ajukan Sekarang →',
                        style: iOSTypography.pill(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================
  // WIDGET: CATEGORY FILTER CHIPS (Ref: Image 1 & 2)
  // =========================================================
  Widget _buildCategoryFilterChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = _selectedFilterIndex == index;
          return InkWell(
            onTap: () {
              setState(() {
                _selectedFilterIndex = index;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryDark : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      isSelected
                          ? AppColors.primaryDark
                          : const Color(0xFFE5E7EB),
                ),
                boxShadow:
                    isSelected
                        ? [
                          BoxShadow(
                            color: const Color(
                              0xFF054919,
                            ).withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                        : [],
              ),
              child: Center(
                child: Text(
                  _filters[index],
                  style: iOSTypography.footnote(
                    weight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF4B5563),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  // WIDGET: BENTO GRID SECTION (Ref: Image 1 Bento style)
  // =========================================================
  Widget _buildBentoSection(MemberProfile member) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Layanan Unggulan Digital',
                style: iOSTypography.headline(
                  color: const Color(0xFF1F2937),
                  weight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Terverifikasi AI',
              style: iOSTypography.caption1(
                color: AppColors.primary,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Bento 1: Large card on left + 2 stacked cards on right
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Bento Card (Large) - AI Feasibility Score
            Expanded(
              flex: 5,
              child: InkWell(
                onTap: widget.onOpenApplyLoan,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  height: 180,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.insights_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF10B981,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '94% LAYAK',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: iOSTypography.caption2(
                                  color: AppColors.primary,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.activeLoan != null
                                ? 'Pinjaman Usaha Aktif'
                                : 'Skor Kelayakan AI',
                            style: iOSTypography.subhead(
                              color: const Color(0xFF111827),
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.activeLoan != null
                                ? widget.activeLoan!.businessName
                                : 'Usaha ${member.activeBusinessName} siap ekspansi modal.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: iOSTypography.caption1(
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Cek Detail Analisis',
                              style: iOSTypography.caption1(
                                color: AppColors.primary,
                                weight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 12,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Right Stacked Bento Cards (2 cards)
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  // Top Stacked Card: Scan Struk OCR
                  InkWell(
                    onTap: widget.onOpenPayInstallment,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      height: 84,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.accentLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.document_scanner_rounded,
                              size: 18,
                              color: AppColors.accentDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Scan Struk AI',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: iOSTypography.subhead(
                                    color: const Color(0xFF111827),
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Verifikasi bayar instan',
                                  style: iOSTypography.caption1(
                                    color: const Color(0xFF6B7280),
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
                  ),
                  const SizedBox(height: 12),

                  // Bottom Stacked Card: Sahabat AI Chat
                  InkWell(
                    onTap: () => widget.onNavigateTab(3),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      height: 84,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.smart_toy_rounded,
                              size: 18,
                              color: Color(0xFF9333EA),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Sahabat AI',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: iOSTypography.subhead(
                                    color: const Color(0xFF111827),
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Konsultan UMKM 24 Jam',
                                  style: iOSTypography.caption1(
                                    color: const Color(0xFF6B7280),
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
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // WIDGET: DYNAMIC CMS SERVICES (Live Sync from Website)
  // =========================================================
  Widget _buildDynamicCmsServices() {
    final services = widget.appState?.cmsData?.services ?? [];
    if (services.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Layanan Terintegrasi Website',
                style: iOSTypography.headline(
                  color: const Color(0xFF1F2937),
                  weight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'LIVE CMS SYNC',
                style: iOSTypography.caption2(
                  color: AppColors.primary,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 116,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: services.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final s = services[index];
              return InkWell(
                onTap: () {
                  if (s.title.toLowerCase().contains('pinjam') ||
                      s.title.toLowerCase().contains('modal')) {
                    widget.onOpenApplyLoan();
                  } else if (s.title.toLowerCase().contains('simpan')) {
                    widget.onOpenDeposit();
                  } else {
                    widget.onNavigateTab(3); // AI / konsultasi
                  }
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 195,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.hub_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ),
                          if (s.badge.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                s.badge.toUpperCase(),
                                style: iOSTypography.caption2(
                                  color: AppColors.accentDark,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: iOSTypography.subhead(
                          color: const Color(0xFF1F2937),
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        s.description.isNotEmpty
                            ? s.description
                            : 'Layanan resmi koperasi desa',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: iOSTypography.caption1(
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 18,
              color: Colors.white,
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
                        'Sahabat AI Usaha Koperasi',
                        style: iOSTypography.subhead(
                          color: AppColors.primaryDark,
                          weight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'INSIGHT HARI INI',
                      style: iOSTypography.caption2(
                        color: AppColors.primary,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  widget.activeLoan != null
                      ? '"Halo ${widget.member.fullName}, pinjaman usaha ${widget.activeLoan!.businessName} Anda berjalan lancar dengan sisa pokok ${_formatRupiah(widget.activeLoan!.remainingBalance)}. Sisihkan sebagian laba harian ke Simpanan Sukarela untuk pelunasan tepat waktu."'
                      : '"Halo ${widget.member.fullName}, total simpanan Anda saat ini ${_formatRupiah(widget.member.totalSimpanan)}. Anda dapat mengajukan fasilitas Pinjaman Modal Usaha Produktif dengan analisis kelayakan AI instan."',
                  style: iOSTypography.footnote(
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => widget.onNavigateTab(3),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Tanya Lebih Lanjut ke Sahabat AI',
                          style: iOSTypography.caption1(
                            color: AppColors.primary,
                            weight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 12,
                        color: AppColors.primary,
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

  // =========================================================
  // WIDGET: RINCIAN SIMPANAN 3 PILAR KOPERASI
  // =========================================================
  Widget _buildSavingsBreakdownCard(MemberProfile member) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Struktur Simpanan Koperasi',
                  style: iOSTypography.headline(
                    color: const Color(0xFF111827),
                    weight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: widget.onOpenDeposit,
                child: Text(
                  '+ Setor Simpanan',
                  style: iOSTypography.footnote(
                    color: AppColors.primary,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSavingsPillarItem(
                  title: 'Pokok',
                  status: member.simpananPokok >= 1000000
                      ? 'Lunas 100%'
                      : (member.simpananPokok > 0 ? 'Tahap 1' : 'Belum Setor'),
                  amount: _formatRupiah(member.simpananPokok),
                  color: AppColors.primary,
                ),
              ),
              Container(width: 1, height: 36, color: const Color(0xFFF3F4F6)),
              Expanded(
                child: _buildSavingsPillarItem(
                  title: 'Wajib',
                  status: member.simpananWajib > 0 ? 'Aktif Rutin' : 'Belum Setor',
                  amount: _formatRupiah(member.simpananWajib),
                  color: const Color(0xFF0284C7),
                ),
              ),
              Container(width: 1, height: 36, color: const Color(0xFFF3F4F6)),
              Expanded(
                child: _buildSavingsPillarItem(
                  title: 'Sukarela',
                  status: 'Bisa Ditarik',
                  amount: _formatRupiah(member.simpananSukarela),
                  color: const Color(0xFFD97706),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsPillarItem({
    required String title,
    required String status,
    required String amount,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: iOSTypography.caption1(
                    color: const Color(0xFF4B5563),
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: iOSTypography.callout(
              color: const Color(0xFF111827),
              weight: FontWeight.w600,
            ),
          ),
          Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: iOSTypography.caption2(
              color: color,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
