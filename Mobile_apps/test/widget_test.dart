import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi_pmi_mobile/main.dart';
import 'package:koperasi_pmi_mobile/providers/app_state.dart';
import 'package:koperasi_pmi_mobile/screens/loans/loans_screen.dart';
import 'package:koperasi_pmi_mobile/screens/home/home_screen.dart';
import 'package:koperasi_pmi_mobile/theme/app_theme.dart';

import 'package:koperasi_pmi_mobile/screens/splash/splash_screen.dart';
import 'package:koperasi_pmi_mobile/screens/onboarding/onboarding_screen.dart';
import 'package:koperasi_pmi_mobile/screens/auth/login_screen.dart';
import 'package:koperasi_pmi_mobile/screens/auth/register_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('KoperasiApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KoperasiApp());
    expect(find.byType(KoperasiApp), findsOneWidget);
    // Initially should show SplashScreen
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Migrant Care'), findsOneWidget);
  });

  testWidgets('SplashScreen auto transition test', (WidgetTester tester) async {
    bool finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: SplashScreen(onFinish: () => finished = true),
      ),
    );

    expect(find.text('Migrant Care'), findsOneWidget);
    expect(finished, isFalse);

    await tester.pump(const Duration(milliseconds: 2500));
    expect(finished, isTrue);
  });

  testWidgets('OnboardingScreen navigation and flow test', (WidgetTester tester) async {
    bool finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: OnboardingScreen(onFinish: () => finished = true),
      ),
    );

    expect(find.text('Migrant Care'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('KOPERASI RESMI DESA'), findsOneWidget);

    // Tap next
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('PINJAMAN MODAL USAHA'), findsOneWidget);

    // Tap next again
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Mulai Sekarang'), findsOneWidget);

    // Tap Mulai Sekarang
    await tester.tap(find.text('Mulai Sekarang'));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
  });

  testWidgets('LoansScreen responsive test on narrow screen (360x780)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: LoansScreen(
            activeLoan: appState.activeLoan,
            loanHistory: appState.loanHistory,
            onOpenApplyLoan: () {},
            onOpenPayInstallment: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify installment schedule is present without any overflow errors
    expect(find.text('Jadwal Angsuran & Pelunasan'), findsOneWidget);
    expect(find.text('Bulan ke-1'), findsOneWidget);
    expect(find.text('Bulan ke-2'), findsOneWidget);
    expect(find.text('Bulan ke-3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen responsive test on narrow screen (360x780)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeScreen(
            member: appState.member!,
            activeLoan: appState.activeLoan,
            onOpenApplyLoan: () {},
            onOpenPayInstallment: () {},
            onOpenDeposit: () {},
            onNavigateTab: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Layanan Unggulan Digital'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LoginScreen validation and credential handling test', (WidgetTester tester) async {
    bool loginSuccessCalled = false;
    String? passedUser;
    String? passedPass;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LoginScreen(
          onLoginSuccess: () => loginSuccessCalled = true,
          onLoginWithCredentials: (u, p) async {
            passedUser = u;
            passedPass = p;
            return u == 'anggota@koperasi.id' && p == 'password123';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun Koperasi'), findsOneWidget);
    expect(find.text('DEMO LOGIN ANGGOTA AKTIF'), findsOneWidget);

    // Tap demo login button
    await tester.tap(find.text('DEMO LOGIN ANGGOTA AKTIF'));
    await tester.pumpAndSettle();

    expect(passedUser, equals('anggota@koperasi.id'));
    expect(passedPass, equals('password123'));
    expect(loginSuccessCalled, isTrue);
  });

  testWidgets('RegisterScreen rendering and multi-step flow test', (WidgetTester tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: RegisterScreen(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daftar Anggota Baru'), findsOneWidget);
    expect(find.text('Buat Akun Anggota Koperasi'), findsOneWidget);
    expect(find.text('Alamat Email Aktif *'), findsOneWidget);
    expect(find.text('Kata Sandi (Minimal 6 Karakter) *'), findsOneWidget);
    expect(find.text('Lanjut ke Data KTP & Profil'), findsOneWidget);
  });

  testWidgets('Saved session skips splash screen and login form test', (WidgetTester tester) async {
    // Simulasi session yang sudah tersimpan di device
    SharedPreferences.setMockInitialValues({
      'auth_token': 'dummy_jwt_sanctum_token',
      'is_logged_in': true,
      'has_seen_splash': true,
      'has_seen_onboarding': true,
    });

    final appState = AppState();
    await appState.restoreSession();

    expect(appState.isAuthenticated, isTrue);
    expect(appState.hasSeenSplash, isTrue);
    expect(appState.hasSeenOnboarding, isTrue);

    // Saat widget dirender dengan state terautentikasi, langsung masuk ke MainNavigationScaffold
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MainNavigationScaffold(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    // Pastikan tidak ada halaman splash atau form login yang muncul
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    // Menu utama langsung tampil
    expect(find.byType(MainNavigationScaffold), findsOneWidget);
  });
}
