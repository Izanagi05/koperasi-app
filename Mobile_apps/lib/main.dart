import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'providers/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/bottom_nav_bar.dart';

// Screens
import 'screens/splash/splash_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/pin_lock_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/loans/loans_screen.dart';
import 'screens/loans/apply_loan_screen.dart';
import 'screens/loans/pay_installment_screen.dart';
import 'screens/savings/savings_screen.dart';
import 'screens/savings/deposit_screen.dart';
import 'screens/ai/ai_consultant_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/admin/officer_main_scaffold.dart';
import 'widgets/app_loading_screen.dart';
import 'widgets/top_notification.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  TopNotification.navigatorKey = appNavigatorKey;
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const KoperasiApp());
}

class KoperasiApp extends StatefulWidget {
  const KoperasiApp({super.key});

  @override
  State<KoperasiApp> createState() => _KoperasiAppState();
}

class _KoperasiAppState extends State<KoperasiApp> with WidgetsBindingObserver {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appState.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appState.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _appState.isAuthenticated) {
      _appState.fetchUserDataFromApi();
    }
  }

  Widget _buildCurrentScreen() {
    // 0. Placeholder tenang selama beberapa milidetik sebelum SharedPreferences terbaca
    if (!_appState.isSessionLoaded) {
      return const Scaffold(
        key: ValueKey('session-boot'),
        backgroundColor: AppColors.primaryDark,
        body: SizedBox.shrink(),
      );
    }

    // 1. Jika sesi login aktif di perangkat, cek apakah kunci PIN 6-Digit diaktifkan khusus akun tersebut
    if (_appState.isAuthenticated) {
      if (_appState.isPinRequired) {
        return PinLockScreen(
          key: const ValueKey('pin-lock'),
          appState: _appState,
        );
      }
      // Jika login sebagai Pengurus (Ketua, Sekretaris, Bendahara, Pengawas, Admin),
      // tampilkan Portal Eksekutif Pengurus (sama seperti Website Admin, tanpa halaman anggota)
      if (_appState.isOfficer) {
        return OfficerMainScaffold(
          key: const ValueKey('officer-portal'),
          appState: _appState,
        );
      }
      return MainNavigationScaffold(
        key: const ValueKey('member-portal'),
        appState: _appState,
      );
    }

    // 2. Tampilkan Splash Screen hanya jika belum pernah dibuka atau belum login
    if (!_appState.hasSeenSplash) {
      return SplashScreen(
        key: const ValueKey('splash'),
        onFinish: () => _appState.completeSplash(),
      );
    }

    // 3. Tampilkan Onboarding hanya untuk pengguna baru
    if (!_appState.hasSeenOnboarding) {
      return OnboardingScreen(
        key: const ValueKey('onboarding'),
        onFinish: () => _appState.completeOnboarding(),
        onGetStarted: () {
          _appState.completeOnboarding();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            appNavigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => RegisterScreen(appState: _appState),
              ),
            );
          });
        },
      );
    }

    // 4. Form Login jika belum memiliki sesi aktif
    return LoginScreen(
      key: const ValueKey('login'),
      onLoginSuccess: () {},
      onLoginWithCredentials: (u, p) => _appState.login(u, p),
      appState: _appState,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Migrant Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final clampedMediaQuery = mediaQuery.copyWith(
          textScaler: mediaQuery.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.05,
          ),
        );
        final isTransitioning =
            _appState.authTransition != AuthTransitionState.none;
        final contentWithOverlay = Stack(
          children: [
            child ?? const SizedBox(),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !isTransitioning,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: isTransitioning
                      ? MigrantCareLoadingScreen(
                          key: ValueKey(_appState.authTransition.name),
                          mode: _appState.authTransition ==
                                  AuthTransitionState.loggingOut
                              ? LoadingTransitionMode.logout
                              : LoadingTransitionMode.login,
                          memberName: _appState.authTransitionName,
                        )
                      : const SizedBox.shrink(key: ValueKey('no-transition')),
                ),
              ),
            ),
          ],
        );
        return MediaQuery(
          data: clampedMediaQuery,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 500) {
                return Container(
                  color: const Color(0xFFF4F2EC),
                  alignment: Alignment.center,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: ClipRect(child: contentWithOverlay),
                  ),
                );
              }
              return contentWithOverlay;
            },
          ),
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 360),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _buildCurrentScreen(),
      ),
    );
  }
}

class MainNavigationScaffold extends StatefulWidget {
  final AppState appState;

  const MainNavigationScaffold({super.key, required this.appState});

  @override
  State<MainNavigationScaffold> createState() => _MainNavigationScaffoldState();
}

class _MainNavigationScaffoldState extends State<MainNavigationScaffold> {
  void _openApplyLoan(BuildContext context) {
    if (widget.appState.isCalon) {
      _showCalonLockedSheet(
        context,
        title: 'Pengajuan Pinjaman Modal',
        description:
            'Layanan pinjaman modal usaha produktif hanya dapat diajukan oleh Anggota Aktif yang berkas pendaftarannya telah diverifikasi oleh Sekretariat dan menyetorkan Simpanan Pokok di kantor Koperasi.',
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ApplyLoanScreen(appState: widget.appState),
      ),
    );
  }

  void _openPayInstallment(BuildContext context) {
    if (widget.appState.isCalon) {
      _showCalonLockedSheet(
        context,
        title: 'Pembayaran Angsuran',
        description:
            'Anda belum memiliki pinjaman aktif karena status keanggotaan Anda masih dalam proses verifikasi berkas oleh Pengurus.',
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PayInstallmentScreen(appState: widget.appState),
      ),
    );
  }

  void _openDeposit(BuildContext context) {
    if (widget.appState.isCalon) {
      _showCalonLockedSheet(
        context,
        title: 'Setoran Simpanan Koperasi',
        description:
            'Aktivasi setoran awal Simpanan Pokok (Rp 1.000.000 atau minimal Rp 500.000) disetorkan di kasir Bendahara kantor Koperasi saat verifikasi berkas fisik.',
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DepositScreen(appState: widget.appState),
      ),
    );
  }

  void _showCalonLockedSheet(
    BuildContext context, {
    required String title,
    required String description,
  }) {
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
                child: const Icon(Icons.lock_clock_rounded, color: Color(0xFFB45309), size: 32),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'STATUS: MENUNGGU VERIFIKASI PENGURUS',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AppColors.mutedText, height: 1.5),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.location_on_outlined, color: AppColors.primary, size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kantor Koperasi: Desa Karanganyar Blok C No. 12, Pasekan, Indramayu (Bawa e-KTP fisik asli)',
                        style: TextStyle(fontSize: 11, color: AppColors.dark, height: 1.4, fontWeight: FontWeight.w600),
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
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.appState.setTab(0);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: const Text('Lihat Alur Aktivasi di Beranda', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCalonLockedTabBody({
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
  }) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        title: Text(
          title,
          style: iOSTypography.headline(
            color: AppColors.dark,
            weight: FontWeight.w700,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.cardBorder),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.accentBorder, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.dark.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: AppColors.accentDark, size: 40),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.accentBorder),
                  ),
                  child: const Text(
                    'STATUS: MENUNGGU VERIFIKASI PENGURUS',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.accentDark),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.dark),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.mutedText, height: 1.5),
                ),
                const SizedBox(height: 24),

                // Card Alur Singkat
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Syarat Membuka Akses Fitur Penuh:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.dark),
                      ),
                      const SizedBox(height: 10),
                      _buildRequirementStep('1', 'Verifikasi Berkas Fisik', 'Tunjukkan e-KTP asli kepada Sekretariat di kantor Koperasi.'),
                      const SizedBox(height: 8),
                      _buildRequirementStep('2', 'Setoran Simpanan Pokok', 'Setor Rp 1.000.000 (atau minimal Rp 500.000) di kasir Bendahara.'),
                      const SizedBox(height: 8),
                      _buildRequirementStep('3', 'Penerbitan Akun Penuh', 'Nomor Anggota resmi terbit dan seluruh fasilitas langsung aktif.'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => widget.appState.setTab(0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    child: const Text('Cek Progres di Beranda', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => widget.appState.setTab(3),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primaryBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    child: const Text('Tanya Syarat ke Sahabat AI', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequirementStep(String num, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            num,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.primary),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.dark)),
              const SizedBox(height: 2),
              Text(desc, style: const TextStyle(fontSize: 10.5, color: AppColors.mutedText, height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.appState.member;
    final activeLoan = widget.appState.activeLoan;
    final isCalon = widget.appState.isCalon;

    Widget body;
    switch (widget.appState.currentTab) {
      case 0:
        body = member != null
            ? HomeScreen(
                member: member,
                activeLoan: activeLoan,
                onOpenApplyLoan: () => _openApplyLoan(context),
                onOpenPayInstallment: () => _openPayInstallment(context),
                onOpenDeposit: () => _openDeposit(context),
                onNavigateTab: (tabIndex) => widget.appState.setTab(tabIndex),
                onRefresh: () => widget.appState.refreshAllData(),
                appState: widget.appState,
              )
            : const SizedBox();
        break;
      case 1:
        if (isCalon || (member != null && !member.hasLoanUnlocked)) {
          body = _buildCalonLockedTabBody(
            title: 'Layanan Pinjaman Modal',
            subtitle: 'Fasilitas Pinjaman Terkunci (< Rp 500rb)',
            description:
                'Ketentuan Keanggotaan Bertingkat: minimal Rp 100.000 membuka keanggotaan & Simpanan Wajib, minimal total Simpanan Pokok + Wajib Rp 500.000 membuka fasilitas Pinjaman, dan Rp 1.000.000 membuka seluruh fitur penuh.',
            icon: Icons.lock_outline_rounded,
          );
        } else {
          body = LoansScreen(
            activeLoan: activeLoan,
            loanHistory: widget.appState.loanHistory,
            onOpenApplyLoan: () => _openApplyLoan(context),
            onOpenPayInstallment: () => _openPayInstallment(context),
            onRefresh: () => widget.appState.refreshAllData(),
          );
        }
        break;
      case 2:
        if (isCalon && !(member?.hasWajibUnlocked ?? false)) {
          body = _buildCalonLockedTabBody(
            title: 'Rekening Simpanan Koperasi',
            subtitle: 'Aktivasi Minimal Rp 100.000 Diperlukan',
            description:
                'Buku rekening simpanan resmi dan Simpanan Wajib Anda aktif sejak resmi menjadi anggota (verifikasi Sekretaris + setoran aktivasi awal minimal Rp 100.000 di Bendahara).',
            icon: Icons.account_balance_wallet_outlined,
          );
        } else {
          body = member != null
              ? SavingsScreen(
                  member: member,
                  savingsHistory: widget.appState.savingsHistory,
                  onOpenDeposit: () => _openDeposit(context),
                  onRefresh: () => widget.appState.refreshAllData(),
                  appState: widget.appState,
                )
              : const SizedBox();
        }
        break;
      case 3:
        body = AiConsultantScreen(appState: widget.appState);
        break;
      case 4:
        body = member != null
            ? ProfileScreen(
                member: member,
                appState: widget.appState,
              )
            : const SizedBox();
        break;
      default:
        body = const SizedBox();
    }

    return Scaffold(
      extendBody: false,
      body: body,
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: widget.appState.currentTab,
        onTap: (index) => widget.appState.setTab(index),
        hasDueInstallment: activeLoan?.hasDueInstallment ?? false,
      ),
    );
  }
}
