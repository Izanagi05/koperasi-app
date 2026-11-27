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
import 'package:koperasi_pmi_mobile/screens/savings/savings_screen.dart';
import 'package:koperasi_pmi_mobile/screens/savings/deposit_screen.dart';
import 'package:koperasi_pmi_mobile/screens/ai/ai_consultant_screen.dart';
import 'package:koperasi_pmi_mobile/models/member_model.dart';
import 'package:koperasi_pmi_mobile/models/savings_model.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:koperasi_pmi_mobile/services/api_service.dart';

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.connectionTimeout = const Duration(milliseconds: 100);
    return client;
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = _TestHttpOverrides();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'canCheckBiometrics') return false;
        if (methodCall.method == 'isDeviceSupported') return false;
        if (methodCall.method == 'getAvailableBiometrics') return <String>[];
        return null;
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth_windows'),
      (MethodCall methodCall) async {
        return false;
      },
    );
  });

  setUp(() {
    ApiService().isOfflineMode = true;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('KoperasiApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KoperasiApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(KoperasiApp), findsOneWidget);
    // Initially should show SplashScreen after session check completes
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Migrant Care'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2600));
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
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: OnboardingScreen(onFinish: () => finished = true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Migrant Care'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('SIMPANAN DIGITAL'), findsOneWidget);

    // Slide 2
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('PEMBIAYAAN UMKM'), findsOneWidget);

    // Slide 3
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('SAHABAT AI KOPERASI'), findsOneWidget);

    // Slide 4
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
    expect(find.text('Jadwal Angsuran'), findsOneWidget);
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

    expect(find.text('Total Simpanan & Aset'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen calon member verification card responsive test on narrow screen (360x780)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final calonMember = MemberProfile(
      id: 'CALON-001',
      memberNumber: 'CALON-2026-001',
      fullName: 'Ahmad Subagja',
      nik: '3212015509880005',
      category: MemberCategory.pmiPurna,
      countryOrigin: 'Eks-PMI Malaysia',
      phone: '0812-3456-7890',
      email: 'ahmad@example.com',
      address: 'Desa Karanganyar Blok C No. 04',
      subdistrict: 'Pasekan',
      avatarUrl: '',
      simpananPokok: 0,
      simpananWajib: 0,
      simpananSukarela: 0,
      activeBusinessName: 'Warung Kopi',
      activeBusinessSector: 'Kuliner',
      status: 'PENDING_VERIFICATION',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeScreen(
            member: calonMember,
            activeLoan: null,
            onOpenApplyLoan: () {},
            onOpenPayInstallment: () {},
            onOpenDeposit: () {},
            onNavigateTab: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alur Aktivasi Keanggotaan Koperasi'), findsOneWidget);
    expect(find.text('Tahap Sekarang'), findsOneWidget);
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
            return u == 'eha@koperasi.id' && p == 'default123';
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

    expect(passedUser, equals('eha@koperasi.id'));
    expect(passedPass, equals('default123'));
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
    expect(find.text('Alamat Email (Opsional — boleh kosong jika pakai No. HP)'), findsOneWidget);
    expect(find.text('Kata Sandi (Minimal 8 Karakter) *'), findsOneWidget);
    expect(find.text('Lanjut ke Data KTP & Profil'), findsOneWidget);
  });

  testWidgets('Saved session skips splash screen and login form test', (WidgetTester tester) async {
    // Simulasi session yang sudah tersimpan di device
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', 'dummy_jwt_sanctum_token');
    await prefs.setBool('is_logged_in', true);
    await prefs.setBool('has_seen_splash', true);
    await prefs.setBool('has_seen_onboarding', true);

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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Pastikan tidak ada halaman splash atau form login yang muncul
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    // Menu utama langsung tampil
    expect(find.byType(MainNavigationScaffold), findsOneWidget);

    appState.dispose();
  });

  testWidgets('SavingsScreen responsive and interactive test on narrow screen (360x780)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SavingsScreen(
            member: appState.member!,
            savingsHistory: appState.savingsHistory,
            onOpenDeposit: () {},
            appState: appState,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Hero Card & Mini Boxes
    expect(find.text('Total Saldo Simpanan'), findsOneWidget);
    expect(find.text('POKOK'), findsOneWidget);
    expect(find.text('WAJIB'), findsOneWidget);
    expect(find.text('SUKARELA'), findsOneWidget);
    expect(find.text('Riwayat Mutasi Simpanan'), findsOneWidget);

    // Tap Mini Box WAJIB to filter
    await tester.tap(find.text('WAJIB'));
    await tester.pumpAndSettle();

    // Scroll down to reveal transaction items
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -300));
    await tester.pumpAndSettle();

    // Tap first transaction to open detail bottom sheet
    final firstTx = find.byIcon(Icons.arrow_downward_rounded).first;
    await tester.tap(firstTx);
    await tester.pumpAndSettle();

    // Verify detail sheet opened
    expect(find.text('Setoran Simpanan Berhasil'), findsOneWidget);
    expect(find.text('Tutup Rincian'), findsOneWidget);

    // Close detail sheet
    await tester.tap(find.text('Tutup Rincian'));
    await tester.pumpAndSettle();
    expect(find.text('Setoran Simpanan Berhasil'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('DepositScreen tab switching and nominal test on narrow screen (360x780)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DepositScreen(
          appState: appState,
          initialType: SavingsType.sukarela,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Setor Simpanan Sukarela'), findsWidgets);
    expect(find.text('DOKU QRIS'), findsOneWidget);
    expect(find.text('Bukti Setor / Struk (AI OCR)'), findsOneWidget);

    // Switch tab to Wajib
    await tester.tap(find.text('Wajib'));
    await tester.pumpAndSettle();
    expect(find.text('Setor Simpanan Wajib'), findsWidgets);

    // Switch tab to Pokok
    await tester.tap(find.text('Pokok'));
    await tester.pumpAndSettle();
    expect(find.text('Setor Simpanan Pokok'), findsWidgets);

    expect(tester.takeException(), isNull);
  });

  testWidgets('AiConsultantScreen verification test on narrow screen (360x780)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: AiConsultantScreen(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title & Settings Icon
    expect(find.text('Sahabat AI Usaha'), findsOneWidget);
    expect(find.text('Konsultan Bisnis & Kas PMI Purna'), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    expect(find.text('Gaya Respon:'), findsNothing);

    // Verify "Online 24/7" and "AI dilatih" are NOT present
    expect(find.text('Online 24/7'), findsNothing);
    expect(find.textContaining('AI dilatih'), findsNothing);

    // Verify Suggestions chips exist
    expect(find.text('Hitung Modal Usaha'), findsOneWidget);

    // Test sending chat via suggestion chip
    await tester.tap(find.text('Hitung Modal Usaha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify user message & AI reply recorded in chat state cleanly (long AI reply auto-scrolls ListView)
    expect(
      appState.chatMessages.any(
        (m) => m.isUser && m.text.contains('Bantu saya hitung modal usaha warung sembako'),
      ),
      isTrue,
    );
    expect(appState.chatMessages.length, greaterThanOrEqualTo(3));

    expect(tester.takeException(), isNull);
  });
}
