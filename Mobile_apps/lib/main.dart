import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'providers/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/bottom_nav_bar.dart';

// Screens
import 'screens/splash/splash_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/pin_lock_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/loans/loans_screen.dart';
import 'screens/loans/apply_loan_screen.dart';
import 'screens/loans/pay_installment_screen.dart';
import 'screens/savings/savings_screen.dart';
import 'screens/savings/deposit_screen.dart';
import 'screens/ai/ai_consultant_screen.dart';
import 'screens/profile/profile_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

class _KoperasiAppState extends State<KoperasiApp> {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    _appState.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  Widget _buildCurrentScreen() {
    // 1. Jika sesi login aktif di perangkat, cek apakah kunci PIN 6-Digit diaktifkan
    if (_appState.isAuthenticated) {
      if (_appState.isPinRequired) {
        return PinLockScreen(appState: _appState);
      }
      return MainNavigationScaffold(appState: _appState);
    }

    // 2. Tampilkan Splash Screen hanya jika belum pernah dibuka atau belum login
    if (!_appState.hasSeenSplash) {
      return SplashScreen(
        onFinish: () => _appState.completeSplash(),
      );
    }

    // 3. Tampilkan Onboarding hanya untuk pengguna baru
    if (!_appState.hasSeenOnboarding) {
      return OnboardingScreen(
        onFinish: () => _appState.completeOnboarding(),
      );
    }

    // 4. Form Login jika belum memiliki sesi aktif
    return LoginScreen(
      onLoginSuccess: () {},
      onLoginWithCredentials: (u, p) => _appState.login(u, p),
      appState: _appState,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Migrant Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 500) {
              return Container(
                color: const Color(0xFFF4F2EC),
                alignment: Alignment.center,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ClipRect(child: child ?? const SizedBox()),
                ),
              );
            }
            return child ?? const SizedBox();
          },
        );
      },
      home: _buildCurrentScreen(),
    );
  }
}

class MainNavigationScaffold extends StatelessWidget {
  final AppState appState;

  const MainNavigationScaffold({super.key, required this.appState});

  void _openApplyLoan(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ApplyLoanScreen(appState: appState),
      ),
    );
  }

  void _openPayInstallment(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PayInstallmentScreen(appState: appState),
      ),
    );
  }

  void _openDeposit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DepositScreen(appState: appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = appState.member;
    final activeLoan = appState.activeLoan;

    Widget body;
    switch (appState.currentTab) {
      case 0:
        body = member != null
            ? HomeScreen(
                member: member,
                activeLoan: activeLoan,
                onOpenApplyLoan: () => _openApplyLoan(context),
                onOpenPayInstallment: () => _openPayInstallment(context),
                onOpenDeposit: () => _openDeposit(context),
                onNavigateTab: (tabIndex) => appState.setTab(tabIndex),
                onRefresh: () => appState.refreshAllData(),
                appState: appState,
              )
            : const SizedBox();
        break;
      case 1:
        body = LoansScreen(
          activeLoan: activeLoan,
          loanHistory: appState.loanHistory,
          onOpenApplyLoan: () => _openApplyLoan(context),
          onOpenPayInstallment: () => _openPayInstallment(context),
          onRefresh: () => appState.refreshAllData(),
        );
        break;
      case 2:
        body = member != null
            ? SavingsScreen(
                member: member,
                savingsHistory: appState.savingsHistory,
                onOpenDeposit: () => _openDeposit(context),
                onRefresh: () => appState.refreshAllData(),
                appState: appState,
              )
            : const SizedBox();
        break;
      case 3:
        body = AiConsultantScreen(appState: appState);
        break;
      case 4:
        body = member != null
            ? ProfileScreen(
                member: member,
                appState: appState,
              )
            : const SizedBox();
        break;
      default:
        body = const SizedBox();
    }

    return Scaffold(
      extendBody: true,
      body: body,
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: appState.currentTab,
        onTap: (index) => appState.setTab(index),
        hasDueInstallment: activeLoan?.hasDueInstallment ?? false,
      ),
    );
  }
}
