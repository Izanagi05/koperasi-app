import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final VoidCallback? onGetStarted;

  const OnboardingScreen({
    super.key,
    required this.onFinish,
    this.onGetStarted,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  static const int _totalPages = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _goToPage(_currentPage + 1);
    }
  }

  void _skipToFinalSlide() {
    _goToPage(_totalPages - 1);
  }

  @override
  Widget build(BuildContext context) {
    final isFinalBirdSlide = _currentPage == _totalPages - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Area yang hanya ikut bergeser saat di-swipe (Hero + Teks tiap tahap)
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  children: [
                    _buildIntroPageContent(
                      badgeText: 'SIMPANAN DIGITAL',
                      title: 'Simpanan Tercatat Rapi\n& Transparan.',
                      subtitle:
                          'Pantau Simpanan Pokok, Wajib, dan Sukarela kapan saja lengkap dengan bukti mutasi digital yang diverifikasi Bendahara.',
                      heroVisual: _buildSavingsHeroVisual(),
                    ),
                    _buildIntroPageContent(
                      badgeText: 'PEMBIAYAAN UMKM',
                      title: 'Modal Usaha Produktif\nBunga Ringan.',
                      subtitle:
                          'Kembangkan warung, pertanian, dan usaha desa bersama Koperasi dengan jadwal cicilan jelas serta pembayaran QRIS & BRILink.',
                      heroVisual: _buildLoanHeroVisual(),
                    ),
                    _buildIntroPageContent(
                      badgeText: 'SAHABAT AI KOPERASI',
                      title: 'Didampingi Sahabat AI\nSiaga 24 Jam.',
                      subtitle:
                          'Hitung estimasi modal usaha, catat kas harian warung, hingga cek sisa angsuran langsung lewat konsultan cerdas di aplikasi.',
                      heroVisual: _buildAiHeroVisual(),
                    ),
                    _buildFinalBirdPageContent(),
                  ],
                ),
              ),

              // 2. Indikator Bulet-Bulet (Ikut Animasi Real-Time Saat Swipe) + 1 Tombol Tetap di Bawah
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSmoothPageIndicators(),
                      const SizedBox(height: 18),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SizeTransition(
                            sizeFactor: anim,
                            alignment: Alignment.topCenter,
                            child: child,
                          ),
                        ),
                        child: isFinalBirdSlide
                            ? Column(
                                key: const ValueKey('final-actions'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    height: 52,
                                    child: ElevatedButton(
                                      onPressed:
                                          widget.onGetStarted ?? widget.onFinish,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF111827),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: const Text(
                                        'Mulai Sekarang',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 52,
                                    child: TextButton(
                                      onPressed: widget.onFinish,
                                      style: TextButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFF1F5F9),
                                        foregroundColor: AppColors.dark,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: const Text(
                                        'Saya Sudah Punya Akun',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'Dengan melanjutkan, Anda menyetujui Syarat & Ketentuan\nserta Kebijakan Privasi Koperasi Migrant Care.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.lightText,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              )
                            : SizedBox(
                                key: const ValueKey('single-next-action'),
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _nextPage,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF111827),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Lanjut',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Icon(Icons.arrow_forward_rounded,
                                          size: 18),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // 3. Top Brand Header Tetap Stabil di Atas + Tombol Lewati (Slide 1-3)
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SizedBox(
                height: 36,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedOpacity(
                        opacity: (_currentPage > 0 && !isFinalBirdSlide)
                            ? 1.0
                            : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: !(_currentPage > 0 && !isFinalBirdSlide),
                          child: InkWell(
                            onTap: () => _goToPage(_currentPage - 1),
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.diversity_3_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Migrant Care',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AnimatedOpacity(
                        opacity: isFinalBirdSlide ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 220),
                        child: IgnorePointer(
                          ignoring: isFinalBirdSlide,
                          child: InkWell(
                            onTap: _skipToFinalSlide,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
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
  // KONTEN SLIDE 1–3 (HANYA HERO + TEKS YANG IKUT SLIDE)
  // =========================================================
  Widget _buildIntroPageContent({
    required String badgeText,
    required String title,
    required String subtitle,
    required Widget heroVisual,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF016E49),
                      AppColors.primary,
                      Color(0xFFA7E8CE),
                      Colors.white,
                    ],
                    stops: [0.0, 0.44, 0.80, 1.0],
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 62, 24, 16),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: heroVisual,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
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
                  badgeText,
                  style: iOSTypography.pill(
                    color: AppColors.primaryDark,
                    fontSize: 10.5,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dark,
                  height: 1.22,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.mutedText,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // KONTEN SLIDE 4 (FINAL): DESAIN BURUNG MINIMALIS & ESTETIK ASLI
  // =========================================================
  Widget _buildFinalBirdPageContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF016E49),
                      AppColors.primary,
                      Colors.white,
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
              ),
              Positioned.fill(
                child: Image.asset(
                  'assets/images/onboarding_hero_3d.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.0, 0.12),
                  errorBuilder: (_, __, ___) => Center(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.savings_rounded,
                        size: 54,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 110,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF016E49).withValues(alpha: 0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 64,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00FFFFFF),
                        Colors.white,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, 10),
          child: Text(
            'Kelola Koperasi Mudah,\nAman & Transparan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
              height: 1.22,
              letterSpacing: -0.6,
            ),
          ),
        ),
      ],
    );
  }

  /// Indikator titik animasi mulus yang mengikuti posisi geser (page progress) secara real-time.
  Widget _buildSmoothPageIndicators() {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, _) {
        final double page = _pageController.hasClients &&
                _pageController.position.hasContentDimensions
            ? (_pageController.page ?? _currentPage.toDouble())
            : _currentPage.toDouble();

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_totalPages, (idx) {
            final distance = (page - idx).abs().clamp(0.0, 1.0);
            final weight = 1.0 - distance; // 1.0 saat aktif, 0.0 saat nonaktif
            final width = 8.0 + (18.0 * weight); // 8px -> 26px kapsul mulus
            final color = Color.lerp(
              const Color(0xFFCBD5E1),
              AppColors.primary,
              weight,
            )!;

            return GestureDetector(
              onTap: () => _goToPage(idx),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Container(
                  width: width,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  // =========================================================
  // VISUAL HERO SLIDE 1: SIMPANAN DIGITAL TRANSPARAN
  // =========================================================
  Widget _buildSavingsHeroVisual() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF064E3B).withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buku Simpanan Digital',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      Text(
                        'Terverifikasi Realtime',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'SHU Aktif',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildMiniSavingsRow(
              icon: Icons.verified_rounded,
              label: 'Simpanan Pokok',
              sub: 'Akses Level 1 – 3',
              amount: 'Rp 1.000.000',
              color: AppColors.primary,
            ),
            const SizedBox(height: 10),
            _buildMiniSavingsRow(
              icon: Icons.calendar_month_rounded,
              label: 'Simpanan Wajib',
              sub: 'Rutin Rp 5.000 / bln',
              amount: 'Aktif',
              color: const Color(0xFF0284C7),
            ),
            const SizedBox(height: 10),
            _buildMiniSavingsRow(
              icon: Icons.savings_rounded,
              label: 'Simpanan Sukarela',
              sub: 'Setor & tarik fleksibel',
              amount: 'Bebas',
              color: AppColors.accentDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniSavingsRow({
    required IconData icon,
    required String label,
    required String sub,
    required String amount,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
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
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // VISUAL HERO SLIDE 2: MODAL USAHA PRODUKTIF UMKM
  // =========================================================
  Widget _buildLoanHeroVisual() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF064E3B).withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(25),
              ),
              child: SizedBox(
                height: 158,
                width: double.infinity,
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
                            Colors.black.withValues(alpha: 0.15),
                            Colors.black.withValues(alpha: 0.42),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      bottom: 12,
                      right: 14,
                      child: Row(
                        children: [
                          Flexible(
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
                                  SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Jasa Ringan mulai 0,5%/bln',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDark,
                                      ),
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
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                children: [
                  _buildMiniStatPill(
                    icon: Icons.storefront_rounded,
                    label: 'Warung & Tani',
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  _buildMiniStatPill(
                    icon: Icons.qr_code_2_rounded,
                    label: 'QRIS & BRILink',
                    color: const Color(0xFF0284C7),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStatPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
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
                  fontSize: 11,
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

  // =========================================================
  // VISUAL HERO SLIDE 3: SAHABAT AI USAHA 24 JAM
  // =========================================================
  Widget _buildAiHeroVisual() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF064E3B).withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/sahabat_ai_orb.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.auto_awesome_rounded,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Sahabat AI Koperasi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Asisten Cerdas Usaha & Keuangan Mikro',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.mutedText,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              alignment: WrapAlignment.center,
              children: [
                _buildAiChip(Icons.analytics_rounded, 'Hitung Modal'),
                _buildAiChip(Icons.point_of_sale_rounded, 'Catat Kas Warung'),
                _buildAiChip(Icons.credit_score_rounded, 'Cek Angsuran'),
                _buildAiChip(Icons.document_scanner_rounded, 'Scan Struk OCR'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primaryDark),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}
