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
import 'package:koperasi_pmi_mobile/widgets/captcha_verification_widget.dart';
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

  testWidgets('LoginScreen validation, CAPTCHA stage and credential handling test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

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
    expect(find.text('Verifikasi Keamanan (CAPTCHA)'), findsOneWidget);
    expect(find.text('DEMO LOGIN ANGGOTA AKTIF'), findsOneWidget);

    // Tap demo login button when CAPTCHA not yet completed -> opens CAPTCHA verification stage
    final demoBtn = find.text('DEMO LOGIN ANGGOTA AKTIF');
    await tester.ensureVisible(demoBtn);
    await tester.tap(demoBtn);
    await tester.pumpAndSettle();

    expect(find.text('Tahap Verifikasi Keamanan Login'), findsOneWidget);
    expect(loginSuccessCalled, isFalse);

    // Solve CAPTCHA inside modal using its controller's expected answer (case-insensitive)
    final modalCard = tester.widget<CaptchaVerificationCard>(
      find.byType(CaptchaVerificationCard).last,
    );
    final answer = modalCard.controller.expectedAnswer.toLowerCase();

    await tester.enterText(find.byKey(const Key('captcha_input_field')).last, answer);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('captcha_sheet_continue_button')));
    await tester.pumpAndSettle();

    expect(passedUser, equals('anggota@koperasi.id'));
    expect(passedPass, equals('password123'));
    expect(loginSuccessCalled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CaptchaVerificationCard interactive modes, refresh & rotation test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final controller = CaptchaController();
    addTearDown(controller.dispose);
    bool callbackFired = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: CaptchaVerificationCard(
              controller: controller,
              onVerified: () => callbackFired = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.mode, equals(CaptchaMode.visualCode));
    expect(controller.challengeText.length, equals(5));
    expect(controller.isVerified, isFalse);

    // Wrong attempts rotate challenge on 3rd failure
    final initialChallenge = controller.challengeText;
    for (int i = 0; i < 2; i++) {
      await tester.enterText(find.byKey(const Key('captcha_input_field')), 'WRONG');
      await tester.tap(find.byKey(const Key('captcha_verify_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sisa percobaan'), findsOneWidget);
    }
    await tester.enterText(find.byKey(const Key('captcha_input_field')), 'WRONG');
    await tester.tap(find.byKey(const Key('captcha_verify_button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tantangan baru telah dibuat'), findsOneWidget);
    expect(controller.challengeText, isNot(equals(initialChallenge)));

    // Toggle to math challenge mode
    await tester.tap(find.byKey(const Key('captcha_mode_toggle_button')));
    await tester.pumpAndSettle();
    expect(controller.mode, equals(CaptchaMode.mathChallenge));
    expect(controller.challengeText, contains('= ?'));

    // Solve math challenge
    await tester.enterText(
      find.byKey(const Key('captcha_input_field')),
      controller.expectedAnswer,
    );
    await tester.tap(find.byKey(const Key('captcha_verify_button')));
    await tester.pumpAndSettle();

    expect(controller.isVerified, isTrue);
    expect(callbackFired, isTrue);
    expect(find.text('Terverifikasi Bukan Robot'), findsOneWidget);
    expect(find.text('Terverifikasi ✓'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RegisterScreen rendering and multi-step flow including CAPTCHA step test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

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
    expect(find.text('CAPTCHA'), findsOneWidget);
    expect(find.text('Alamat Email Aktif *'), findsOneWidget);
    expect(find.text('Kata Sandi (Minimal 6 Karakter) *'), findsOneWidget);
    expect(find.text('Lanjut ke Data KTP & Profil'), findsOneWidget);

    // Fill Step 1 and go to Step 2
    await tester.enterText(find.widgetWithText(TextField, 'contoh: siti.aminah@gmail.com'), 'budi@koperasi.id');
    await tester.enterText(find.widgetWithText(TextField, 'Buat kata sandi aman'), 'secret123');
    await tester.enterText(find.widgetWithText(TextField, 'Ulangi kata sandi di atas'), 'secret123');
    await tester.ensureVisible(find.text('Lanjut ke Data KTP & Profil'));
    await tester.tap(find.text('Lanjut ke Data KTP & Profil'));
    await tester.pumpAndSettle();

    // Fill Step 2 and go to Step 3
    expect(find.text('Identitas Resmi Sesuai KTP'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'contoh: Siti Aminah'), 'Budi Santoso');
    await tester.enterText(find.widgetWithText(TextField, '16 digit angka NIK di KTP'), '3212011205900001');
    await tester.enterText(find.widgetWithText(TextField, 'contoh: 081234567890'), '081234567890');
    await tester.enterText(find.widgetWithText(TextField, 'Nama Jalan, Blok, RT/RW, Desa, Kecamatan'), 'Desa Karanganyar Blok C');
    await tester.ensureVisible(find.text('Tinjau Berkas'));
    await tester.tap(find.text('Tinjau Berkas'));
    await tester.pumpAndSettle();

    // Step 3 -> Step 4 (Tahap Verifikasi CAPTCHA)
    expect(find.text('Konfirmasi & Ketentuan'), findsOneWidget);
    await tester.ensureVisible(find.text('Tahap Verifikasi'));
    await tester.tap(find.text('Tahap Verifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Tahap Verifikasi Keamanan'), findsOneWidget);
    expect(find.text('Verifikasi Bukan Robot (CAPTCHA)'), findsOneWidget);

    // Submitting without solving CAPTCHA shows validation error
    await tester.ensureVisible(find.byKey(const Key('register_submit_after_captcha_button')));
    await tester.tap(find.byKey(const Key('register_submit_after_captcha_button')));
    await tester.pumpAndSettle();
    expect(find.text('Tahap Verifikasi Keamanan'), findsOneWidget);
    expect(find.byType(CaptchaVerificationCard), findsOneWidget);

    expect(tester.takeException(), isNull);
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
    expect(find.text('Transfer Bank Mandiri'), findsOneWidget);
    expect(find.text('Bukti Setor / Transfer'), findsOneWidget);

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
    expect(find.text('📊 Hitung Modal Usaha'), findsOneWidget);

    // Test sending chat via suggestion chip
    await tester.tap(find.text('📊 Hitung Modal Usaha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify user message appeared in chat
    expect(find.textContaining('Bantu saya hitung modal usaha warung sembako'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('CaptchaVerificationCard and Sheet responsive test on ultra-narrow screen (320x568)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final controller = CaptchaController();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          );
        },
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CaptchaVerificationCard(
                controller: controller,
                compact: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi Keamanan (CAPTCHA)'), findsOneWidget);
    expect(find.text('Verifikasi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Test inputting code on narrow screen
    await tester.enterText(find.byType(TextField).first, controller.expectedAnswer);
    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();

    expect(controller.isVerified, isTrue);
    expect(find.text('Terverifikasi ✓'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
