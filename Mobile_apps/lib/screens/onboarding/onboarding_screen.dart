import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const OnboardingScreen({super.key, required this.onFinish});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingItem> _slides = [
    const _OnboardingItem(
      category: 'KOPERASI RESMI DESA',
      title: 'Kemandirian Ekonomi\nPurna PMI & Keluarga',
      subtitle:
          'Wadah gotong royong ekonomi terpercaya di Indramayu untuk membangun masa depan finansial yang mandiri dan berkesinambungan.',
      icon: Icons.volunteer_activism_rounded,
      secondaryIcon: Icons.handshake_rounded,
      accentColor: AppColors.primary,
      accentBg: AppColors.primaryLight,
      badges: [
        'Resmi & Berbadan Hukum Kemenkop UKM',
        'Transparansi Pembagian SHU Tiap Tahun',
        'Pendampingan Usaha Nyata di Lapangan',
      ],
    ),
    const _OnboardingItem(
      category: 'PINJAMAN MODAL USAHA',
      title: 'Modal Usaha s/d 25 Juta\nBunga Rendah 0.8% Flat',
      subtitle:
          'Kembangkan rintisan usaha warung sembako, kuliner mangga, peternakan, hingga perikanan desa dengan proses cepat tanpa ribet.',
      icon: Icons.storefront_rounded,
      secondaryIcon: Icons.trending_up_rounded,
      accentColor: AppColors.accent,
      accentBg: AppColors.accentLight,
      badges: [
        'Bunga Flat Ringan 0.8% Tanpa Biaya Tersembunyi',
        'Pilihan Tenor Fleksibel 3 hingga 12 Bulan',
        'Pembayaran Mudah via Agen BRILink & Transfer',
      ],
    ),
    const _OnboardingItem(
      category: 'INOVASI SAHABAT AI',
      title: 'Konsultasi Usaha Pintar\n& AI Scoring 24/7',
      subtitle:
          'Konsultasikan ide bisnis, hitung margin laba, dan verifikasi bukti pembayaran struk angsuran otomatis dengan teknologi kecerdasan buatan.',
      icon: Icons.auto_awesome_rounded,
      secondaryIcon: Icons.psychology_rounded,
      accentColor: Color(0xFF0F766E),
      accentBg: Color(0xFFCCFBF1),
      badges: [
        'AI Scoring Kelayakan Usaha Instan',
        'Verifikasi Pembayaran via AI OCR Struk',
        'Catatan Simpanan & Pinjaman Realtime',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // App Brand Logo & Name
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.cardBorder,
                            width: 1,
                          ),
                        ),
                        child: Image.asset(
                          'assets/images/logo.png',
                          height: 22,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.diversity_3_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Migrant Care',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // PageView Content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 10),

                        // Visual Hero Card
                        Container(
                          width: double.infinity,
                          height: 230,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: AppColors.cardBorder,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: slide.accentColor.withValues(alpha: 0.08),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Decorative Background Circles
                              Positioned(
                                top: -20,
                                right: -20,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: slide.accentBg,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: -30,
                                left: -30,
                                child: Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.surfaceMuted,
                                  ),
                                ),
                              ),

                              // Central Hero Icons
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      color: slide.accentBg,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: slide.accentColor.withValues(alpha: 0.25),
                                        width: 2.5,
                                      ),
                                    ),
                                    child: Icon(
                                      slide.icon,
                                      size: 42,
                                      color: slide.accentColor,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        slide.secondaryIcon,
                                        size: 14,
                                        color: slide.accentColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        slide.category,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          color: slide.accentColor,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Title
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                            height: 1.25,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Subtitle
                        Text(
                          slide.subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: AppColors.mutedText,
                            height: 1.45,
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Value Badges List
                        Column(
                          children: slide.badges.map((badge) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.cardBorder,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: slide.accentBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 12,
                                      color: slide.accentColor,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      badge,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.dark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation Footer (Mockup Style with Centered Dots & Two Capsule Action Buttons)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: const BoxDecoration(
                color: Colors.white,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Centered Page Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primary
                              : const Color(0xFFD1D5DB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),

                  // Capsule Buttons: [Lewati] [Lanjut / Mulai Sekarang]
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: widget.onFinish,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.mutedText,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(
                              color: Color(0xFFE5E7EB),
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            'Lewati',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _handleNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _currentPage == _slides.length - 1
                                    ? 'Mulai Sekarang'
                                    : 'Lanjut',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                _currentPage == _slides.length - 1
                                    ? Icons.check_circle_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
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
}

class _OnboardingItem {
  final String category;
  final String title;
  final String subtitle;
  final IconData icon;
  final IconData secondaryIcon;
  final Color accentColor;
  final Color accentBg;
  final List<String> badges;

  const _OnboardingItem({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.secondaryIcon,
    required this.accentColor,
    required this.accentBg,
    required this.badges,
  });
}
