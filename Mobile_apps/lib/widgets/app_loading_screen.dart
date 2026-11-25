import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum LoadingTransitionMode { login, logout, session }

/// Layar transisi Login, Logout, dan Pemulihan Sesi yang selaras penuh dengan
/// bahasa visual OnboardingScreen Migrant Care: kanvas putih bersih, hero 3D
/// burung emerald-to-white, tipografi editorial, dan indikator kapsul minimalis.
class MigrantCareLoadingScreen extends StatefulWidget {
  final LoadingTransitionMode mode;
  final String? memberName;
  final List<String>? messages;

  const MigrantCareLoadingScreen({
    super.key,
    this.mode = LoadingTransitionMode.login,
    this.memberName,
    this.messages,
  });

  @override
  State<MigrantCareLoadingScreen> createState() =>
      _MigrantCareLoadingScreenState();
}

class _MigrantCareLoadingScreenState extends State<MigrantCareLoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _ambientController;
  late final Animation<double> _entryFade;
  late final Animation<Offset> _textSlide;
  Timer? _msgTimer;
  int _msgIndex = 0;

  List<String> get _resolvedMessages {
    if (widget.messages != null && widget.messages!.isNotEmpty) {
      return widget.messages!;
    }
    switch (widget.mode) {
      case LoadingTransitionMode.login:
        return const [
          'Memverifikasi akun Anda...',
          'Menyiapkan simpanan & pinjaman...',
          'Membuka beranda Migrant Care...',
        ];
      case LoadingTransitionMode.logout:
        return const [
          'Menyimpan keamanan sesi Anda...',
          'Menutup akses perangkat dengan aman...',
        ];
      case LoadingTransitionMode.session:
        return const [
          'Memulihkan sesi aman Anda...',
          'Menyinkronkan data koperasi...',
        ];
    }
  }

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _entryFade = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Curves.easeOutCubic,
      ),
    );
    _entryController.forward();

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    if (_resolvedMessages.length > 1) {
      _msgTimer = Timer.periodic(const Duration(milliseconds: 950), (_) {
        if (!mounted) return;
        setState(() {
          _msgIndex = (_msgIndex + 1) % _resolvedMessages.length;
        });
      });
    }
  }

  @override
  void dispose() {
    _msgTimer?.cancel();
    _entryController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLogout = widget.mode == LoadingTransitionMode.logout;
    final firstName = (widget.memberName ?? '').trim().split(' ').first;
    final activeMessage =
        _resolvedMessages[_msgIndex % _resolvedMessages.length];

    final badgeText = switch (widget.mode) {
      LoadingTransitionMode.login => 'MASUK PORTAL',
      LoadingTransitionMode.logout => 'KELUAR SESI',
      LoadingTransitionMode.session => 'MEMULIHKAN SESI',
    };

    final headlineText = switch (widget.mode) {
      LoadingTransitionMode.login => firstName.isNotEmpty
          ? 'Selamat Datang,\n$firstName.'
          : 'Selamat Datang\nKembali.',
      LoadingTransitionMode.logout => firstName.isNotEmpty
          ? 'Sampai Jumpa,\n$firstName.'
          : 'Sampai Jumpa\nLagi.',
      LoadingTransitionMode.session => 'Menyiapkan Portal\nMigrant Care.',
    };

    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _entryFade,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Area Hero 3D Burung Emerald-to-White (identik dengan Slide 4 Onboarding)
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
                        child: ClipRect(
                          child: AnimatedBuilder(
                            animation: _ambientController,
                            builder: (context, child) {
                              final floatWave = math.sin(
                                _ambientController.value * 2 * math.pi,
                              );
                              final scale = 1.032 + (floatWave * 0.012);
                              final dy = floatWave * (isLogout ? 3.5 : 4.5);
                              return Transform.translate(
                                offset: Offset(0, dy),
                                child: Transform.scale(
                                  scale: scale,
                                  child: child,
                                ),
                              );
                            },
                            child: Image.asset(
                              'assets/images/onboarding_hero_3d.jpg',
                              fit: BoxFit.cover,
                              alignment: const Alignment(0.0, 0.12),
                              gaplessPlayback: true,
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
                        ),
                      ),
                      // Scrim tipis di atas agar header brand selalu terbaca tegas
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
                      // Transisi halus ke kanvas putih bagian bawah
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 76,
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

                // 2. Konten Editorial Bersih di Atas Kanvas Putih
                SafeArea(
                  top: false,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 6, 28, 36),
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
                              border: Border.all(
                                color: AppColors.primaryBorder,
                              ),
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
                            headlineText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                              height: 1.22,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 22,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: Text(
                                activeMessage,
                                key: ValueKey(activeMessage),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.mutedText,
                                  height: 1.45,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Indikator kapsul bergerak yang senada dengan indikator halaman Onboarding
                          _buildOnboardingStyleProgressDots(isLogout: isLogout),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 3. Top Brand Header Stabil di Atas (konsisten dengan OnboardingScreen)
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SizedBox(
                  height: 36,
                  child: Center(
                    child: Row(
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
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Indikator 4 kapsul mulus (8px -> 24px, #CBD5E1 -> AppColors.primary)
  /// yang mengikuti bahasa visual titik halaman di OnboardingScreen.
  Widget _buildOnboardingStyleProgressDots({required bool isLogout}) {
    const int dotCount = 4;

    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, _) {
        final rawProgress = _ambientController.value * dotCount;
        final cursor = isLogout ? (dotCount - rawProgress) : rawProgress;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(dotCount, (idx) {
            // Hitung jarak siklik agar transisi kembali dari dot terakhir ke pertama mulus
            double diff = (cursor - idx).abs();
            if (diff > dotCount / 2) {
              diff = dotCount - diff;
            }
            final weight = (1.0 - diff).clamp(0.0, 1.0);
            final curvedWeight = Curves.easeInOutSine.transform(weight);
            final width = 8.0 + (16.0 * curvedWeight);
            final color = Color.lerp(
              const Color(0xFFCBD5E1),
              AppColors.primary,
              curvedWeight,
            )!;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(
                width: width,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
