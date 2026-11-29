import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi_pmi_mobile/providers/app_state.dart';
import 'package:koperasi_pmi_mobile/screens/admin/admin_management_screen.dart';
import 'package:koperasi_pmi_mobile/services/api_service.dart';
import 'package:koperasi_pmi_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late HttpServer server;
  late List<String> recordedCalls;
  late Map<String, dynamic> cmsStore;
  late List<Map<String, dynamic>> broadcasts;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    recordedCalls = [];
    broadcasts = [
      {
        'id': 'notif-1',
        'title': 'Info Awal',
        'body': 'Pengumuman awal koperasi',
        'category': 'INFO & PROMO',
        'time': 'Baru saja',
        'author_name': 'Ketua',
      },
    ];
    cmsStore = {
      'branding': {
        'site_title': 'Koperasi DESBUMI',
        'tagline': 'Peduli Buruh Migran',
        'logo_url': '/assets/logo.png',
        'favicon_url': '/assets/logo.png',
      },
      'hero': {
        'badge': 'Akta No. 29/2023',
        'title_line1': 'Koperasi Peduli',
        'title_highlight': 'BURUH MIGRAN',
        'title_line2': 'INDRAMAYU',
        'description': 'Deskripsi hero koperasi.',
        'cta_text': 'Daftar Sekarang',
        'image_url': '/assets/logo.png',
        'member_count_badge': '48 Anggota',
        'tagline_badge': 'Purna PMI',
      },
      'about': {
        'badge': '( Tentang Kami )',
        'headline': 'Wadah Ekonomi Bersama',
        'description': 'Deskripsi tentang koperasi.',
        'image_url': '/assets/logo.png',
        'image_caption': 'Akta 29/2023',
        'legal_number': 'Akta No. 29',
        'legal_date': '17 Mei 2023',
        'jurisdiction': 'Indramayu',
        'foundation_principle': 'Pancasila',
        'vision': 'Sejahtera bersama.',
        'missions': [
          {
            'id': 'm-1',
            'num_label': '01',
            'title': 'Misi Pertama',
            'description': 'Deskripsi misi 1',
            'tag': 'Amanah',
          },
        ],
      },
      'services': [
        {
          'id': 'SP-01',
          'code': 'SP-01',
          'tag': 'SIMPANAN',
          'title': 'Simpanan Pokok',
          'description': 'Layanan simpanan anggota.',
          'points': ['Aman', 'Transparan'],
          'footer_note': 'Resmi',
        },
      ],
      'gallery': <Map<String, dynamic>>[
        {
          'id': 'g-1',
          'title': 'Galeri Khusus Website',
          'category': 'Kegiatan Desa',
          'date': '27 Nov 2026',
          'location': 'Karangampel',
          'image_url': '/assets/logo.png',
          'description': 'Foto galeri landing page website.',
          'is_featured': true,
        },
      ],
      'mobile_news': <Map<String, dynamic>>[
        {
          'id': 'mn-1',
          'title': 'Kabar Khusus Mobile',
          'category': 'KABAR KOPERASI',
          'date': '27 Nov 2026',
          'location': 'Indramayu',
          'image_url': '/assets/logo.png',
          'description': 'Kabar khusus aplikasi mobile anggota.',
          'is_featured': true,
        },
      ],
      'officers': [
        {
          'id': 'off-1',
          'fullName': 'Ashen Kuraesin',
          'positionTitle': 'Ketua Koperasi',
          'role': 'ketua',
          'roleTag': 'Pimpinan Umum',
          'duty': 'Memimpin koperasi',
          'skNumber': 'SK-01',
          'termStartYear': 2023,
          'termEndYear': 2028,
          'isPublicDisplayed': true,
          'status': 'ACTIVE',
        },
      ],
      'contact': {
        'address': 'Karangampel Indramayu',
        'phone': '+62 813-2385-0043',
        'whatsapp': '+62 813-2385-0043',
        'email': 'Indramayu@migrantcare.net',
        'operating_hours': 'Senin - Jumat 08:30 - 16:00',
        'google_maps_url': 'https://maps.google.com/?q=-6.4633,108.4527',
        'map_title': 'Kantor Koperasi',
        'map_address': 'Karangampel Indramayu',
        'latitude': -6.4633,
        'longitude': 108.4527,
        'zoom': 16,
      },
      'faqs': [
        {
          'id': 'faq-1',
          'question': 'Bagaimana cara daftar?',
          'answer': 'Daftar langsung melalui aplikasi.',
        },
      ],
    };

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest req) async {
      final method = req.method;
      final path = req.uri.path;
      final bodyStr = await utf8.decoder.bind(req).join();
      final body = bodyStr.isNotEmpty
          ? (jsonDecode(bodyStr) as Map<String, dynamic>)
          : <String, dynamic>{};

      recordedCalls.add('$method $path');

      req.response.headers.contentType = ContentType.json;

      if (method == 'GET' && path == '/api/notifications') {
        req.response.write(jsonEncode({'status': true, 'data': broadcasts}));
      } else if (method == 'POST' && path == '/api/admin/notifications') {
        final created = {
          'id': 'notif-${broadcasts.length + 1}',
          'title': body['title'],
          'body': body['body'],
          'category': body['category'] ?? 'INFO & PROMO',
          'time': 'Baru saja',
          'author_name': 'Ketua',
        };
        broadcasts.insert(0, created);
        req.response.write(jsonEncode({'status': true, 'data': created}));
      } else if (method == 'DELETE' && path.startsWith('/api/admin/notifications/')) {
        final id = path.split('/').last;
        broadcasts.removeWhere((b) => b['id'] == id);
        req.response.write(jsonEncode({'status': true, 'message': 'Dihapus'}));
      } else if (method == 'GET' && path == '/api/cms/admin/content') {
        req.response.write(jsonEncode({'success': true, 'data': cmsStore}));
      } else if (method == 'GET' && path == '/api/cms/content') {
        req.response.write(jsonEncode({
          'success': true,
          'data': {
            'siteTitle': cmsStore['branding']['site_title'],
            'tagline': cmsStore['branding']['tagline'],
            'logoUrl': cmsStore['branding']['logo_url'],
            'hero': {
              'badge': cmsStore['hero']['badge'],
              'titleLine1': cmsStore['hero']['title_line1'],
              'titleHighlight': cmsStore['hero']['title_highlight'],
              'titleLine2': cmsStore['hero']['title_line2'],
              'description': cmsStore['hero']['description'],
              'ctaText': cmsStore['hero']['cta_text'],
              'imageUrl': cmsStore['hero']['image_url'],
              'memberCountBadge': cmsStore['hero']['member_count_badge'],
            },
            'about': {
              'badge': cmsStore['about']['badge'],
              'headline': cmsStore['about']['headline'],
              'description': cmsStore['about']['description'],
              'legalNumber': cmsStore['about']['legal_number'],
              'legalDate': cmsStore['about']['legal_date'],
              'jurisdiction': cmsStore['about']['jurisdiction'],
              'foundationPrinciple': cmsStore['about']['foundation_principle'],
              'vision': cmsStore['about']['vision'],
            },
            'services': cmsStore['services'],
            'gallery': cmsStore['gallery'],
            'mobileNews': cmsStore['mobile_news'],
            'faqs': cmsStore['faqs'],
            'contact': {
              'address': cmsStore['contact']['address'],
              'phone': cmsStore['contact']['phone'],
              'whatsapp': cmsStore['contact']['whatsapp'],
              'email': cmsStore['contact']['email'],
              'operatingHours': cmsStore['contact']['operating_hours'],
            },
          },
        }));
      } else if (method == 'PUT' && path == '/api/cms/admin/branding') {
        cmsStore['branding'] = {...cmsStore['branding'], ...body};
        req.response.write(jsonEncode({'success': true, 'message': 'Branding OK'}));
      } else if (method == 'PUT' && path == '/api/cms/admin/hero') {
        cmsStore['hero'] = {...cmsStore['hero'], ...body};
        req.response.write(jsonEncode({'success': true, 'message': 'Hero OK'}));
      } else if (method == 'PUT' && path == '/api/cms/admin/about') {
        final missions = cmsStore['about']['missions'];
        cmsStore['about'] = {...cmsStore['about'], ...body, 'missions': missions};
        req.response.write(jsonEncode({'success': true, 'message': 'About OK'}));
      } else if (method == 'POST' && path == '/api/cms/admin/missions') {
        final m = {...body, 'id': 'm-new'};
        (cmsStore['about']['missions'] as List).add(m);
        req.response.write(jsonEncode({'success': true, 'message': 'Misi OK', 'data': m}));
      } else if (method == 'POST' && path == '/api/cms/admin/services') {
        final s = {...body, 'id': body['code'] ?? 'SP-NEW'};
        (cmsStore['services'] as List).add(s);
        req.response.write(jsonEncode({'success': true, 'message': 'Layanan OK', 'data': s}));
      } else if (method == 'POST' && path == '/api/cms/admin/gallery') {
        final g = {...body, 'id': 'g-new'};
        (cmsStore['gallery'] as List).add(g);
        req.response.write(jsonEncode({'success': true, 'message': 'Galeri OK', 'data': g}));
      } else if (method == 'PUT' && path.startsWith('/api/cms/admin/gallery/')) {
        final id = path.split('/').last;
        final list = cmsStore['gallery'] as List;
        final idx = list.indexWhere((e) => e['id'] == id);
        if (idx != -1) list[idx] = {...list[idx], ...body};
        req.response.write(jsonEncode({'success': true, 'message': 'Galeri Updated'}));
      } else if (method == 'DELETE' && path.startsWith('/api/cms/admin/gallery/')) {
        final id = path.split('/').last;
        (cmsStore['gallery'] as List).removeWhere((e) => e['id'] == id);
        req.response.write(jsonEncode({'success': true, 'message': 'Galeri Deleted'}));
      } else if (method == 'POST' && path == '/api/cms/admin/mobile-news') {
        final mn = {...body, 'id': 'mn-new'};
        (cmsStore['mobile_news'] as List).add(mn);
        req.response.write(jsonEncode({'success': true, 'message': 'Kabar Mobile OK', 'data': mn}));
      } else if (method == 'PUT' && path.startsWith('/api/cms/admin/mobile-news/')) {
        final id = path.split('/').last;
        final list = cmsStore['mobile_news'] as List;
        final idx = list.indexWhere((e) => e['id'] == id);
        if (idx != -1) list[idx] = {...list[idx], ...body};
        req.response.write(jsonEncode({'success': true, 'message': 'Kabar Mobile Updated'}));
      } else if (method == 'DELETE' && path.startsWith('/api/cms/admin/mobile-news/')) {
        final id = path.split('/').last;
        (cmsStore['mobile_news'] as List).removeWhere((e) => e['id'] == id);
        req.response.write(jsonEncode({'success': true, 'message': 'Kabar Mobile Deleted'}));
      } else if (method == 'POST' && path == '/api/cms/admin/officers') {
        final o = {...body, 'id': 'off-new'};
        (cmsStore['officers'] as List).add(o);
        req.response.write(jsonEncode({'success': true, 'message': 'Officer OK', 'data': o}));
      } else if (method == 'PUT' && path == '/api/cms/admin/contact') {
        cmsStore['contact'] = {...cmsStore['contact'], ...body};
        req.response.write(jsonEncode({'success': true, 'message': 'Contact OK'}));
      } else if (method == 'POST' && path == '/api/cms/admin/faqs') {
        final f = {...body, 'id': 'faq-new'};
        (cmsStore['faqs'] as List).add(f);
        req.response.write(jsonEncode({'success': true, 'message': 'FAQ OK', 'data': f}));
      } else if (method == 'POST' && path == '/api/ai/cms-assistant') {
        final target = body['target']?.toString() ?? 'news';
        final withPhoto = body['generate_image'] == true;
        final isNotif = target == 'notification';
        req.response.write(jsonEncode({
          'status': true,
          'message': 'Draf konten CMS berhasil disiapkan.',
          'data': {
            'reply': 'Draf siap dipakai untuk $target.',
            'target': target,
            'draft': {
              'title': isNotif
                  ? 'Pengumuman SHU Tahun Buku 2026'
                  : 'Pelatihan Kemasan UMKM Desa Indramayu',
              'category': isNotif ? 'TRANSAKSI' : 'PELATIHAN UMKM',
              'description': isNotif
                  ? 'Pembagian SHU anggota aktif telah mulai diproses transparan.'
                  : 'Koperasi DESBUMI menggelar pelatihan kemasan UMKM untuk purna pekerja migran desa.',
              'location': 'Desa Juntinyuat, Indramayu',
              'cta_text': 'Daftar Sekarang',
              'image_prompt': 'Indonesian rural workshop',
            },
            'image_url': withPhoto ? '/assets/logo.png' : '',
            'image_source': withPhoto ? 'curated_recommendation' : 'none',
            'recommended_images': withPhoto
                ? [
                    {
                      'label': 'Rekomendasi 1',
                      'url': '/assets/logo.png',
                      'source': 'curated_recommendation',
                    },
                    {
                      'label': 'Rekomendasi 2',
                      'url': '/assets/logo_alt.png',
                      'source': 'curated_recommendation',
                    },
                  ]
                : [],
            'source': 'gemini-flash-lite-latest',
          },
        }));
      } else {
        req.response.statusCode = 404;
        req.response.write(jsonEncode({'success': false, 'message': 'Not found: $path'}));
      }
      await req.response.close();
    });

    final api = ApiService();
    api.isOfflineMode = false;
    api.setBaseUrl('http://127.0.0.1:${server.port}/api');
    api.setToken('fake-ketua-jwt');
  });

  tearDown(() async {
    await server.close(force: true);
  });

  AppState buildOfficerState(String role) {
    final appState = AppState();
    appState.setUserRoleForTest(role);
    return appState;
  }

  testWidgets(
    'Two-menu CMS Pengurus (CMS Mobile & CMS Website 8 sections) works end-to-end on 360x780',
    (WidgetTester tester) async {
      HttpOverrides.global = null;
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final appState = buildOfficerState('ketua');

      Future<void> flushUntil([bool Function()? ready]) async {
        for (int i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await tester.runAsync(() async {
            await Future.delayed(const Duration(milliseconds: 25));
          });
          await tester.pump(const Duration(milliseconds: 20));
          final isIdle = find.byType(CircularProgressIndicator).evaluate().isEmpty;
          if (i >= 2 && isIdle && (ready == null || ready())) {
            break;
          }
        }
        // Biarkan banner TopNotification auto-dismiss agar tidak menghalangi tap area atas
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 300));
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AdminManagementScreen(appState: appState),
        ),
      );
      await flushUntil(
        () =>
            recordedCalls.contains('GET /api/cms/admin/content') &&
            recordedCalls.contains('GET /api/notifications'),
      );

      // Verify 2 main menus exist
      expect(find.text('CMS Mobile'), findsOneWidget);
      expect(find.text('CMS Website'), findsOneWidget);

      // --- MENU 1: CMS MOBILE (Siaran Notif & Kabar Info Desa) ---
      expect(find.text('Siaran Notif'), findsOneWidget);
      expect(find.text('Kabar & Info Desa'), findsOneWidget);

      Future<void> scrollVerticalTo(Finder target) async {
        final indicators = find.byType(RefreshIndicator).evaluate().toList();
        final scrollableFinder = indicators.isNotEmpty
            ? find
                .descendant(
                  of: find.byType(RefreshIndicator).last,
                  matching: find.byType(Scrollable),
                )
                .first
            : find.byType(Scrollable).last;
        await tester.scrollUntilVisible(
          target,
          240,
          scrollable: scrollableFinder,
          maxScrolls: 20,
        );
        await tester.pump(const Duration(milliseconds: 80));
      }

      // Tap quick template & send broadcast
      await scrollVerticalTo(find.text('Dividen SHU'));
      await tester.tap(find.text('Dividen SHU'));
      await tester.pump();
      await scrollVerticalTo(find.text('Kirim Siaran ke Anggota'));
      final notifGetBefore =
          recordedCalls.where((c) => c == 'GET /api/notifications').length;
      await tester.tap(find.text('Kirim Siaran ke Anggota'));
      await flushUntil(
        () =>
            recordedCalls.contains('POST /api/admin/notifications') &&
            recordedCalls.where((c) => c == 'GET /api/notifications').length >
                notifGetBefore,
      );

      expect(recordedCalls, contains('POST /api/admin/notifications'));

      await scrollVerticalTo(find.text('Info Awal'));
      expect(find.text('Info Awal'), findsOneWidget);
      expect(find.text('Bagi Hasil SHU RAT 2026'), findsOneWidget);

      // Switch to Kabar & Info Desa sub-tab (must show ONLY mobile_news, never website gallery)
      await tester.tap(find.text('Kabar & Info Desa'));
      await tester.pumpAndSettle();

      // Publish news from CMS Mobile & confirm website gallery count remains untouched
      final galleryCountBefore = (cmsStore['gallery'] as List).length;
      final adminGetBefore =
          recordedCalls.where((c) => c == 'GET /api/cms/admin/content').length;
      await scrollVerticalTo(
        find.widgetWithText(TextField, 'Misal: Pelatihan Packaging UMKM Purna PMI'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Misal: Pelatihan Packaging UMKM Purna PMI'),
        'Berita Eksklusif Aplikasi Mobile',
      );
      await scrollVerticalTo(find.text('Publikasikan Kabar Koperasi'));
      await tester.ensureVisible(find.text('Publikasikan Kabar Koperasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publikasikan Kabar Koperasi'));
      await flushUntil(
        () =>
            recordedCalls.contains('POST /api/cms/admin/mobile-news') &&
            recordedCalls.where((c) => c == 'GET /api/cms/admin/content').length >
                adminGetBefore,
      );
      expect(recordedCalls, contains('POST /api/cms/admin/mobile-news'));
      expect(recordedCalls, isNot(contains('POST /api/cms/admin/gallery')));
      expect((cmsStore['gallery'] as List).length, galleryCountBefore);

      await scrollVerticalTo(find.text('Kabar Khusus Mobile'));
      expect(find.text('Kabar Khusus Mobile'), findsOneWidget);
      await scrollVerticalTo(find.text('Berita Eksklusif Aplikasi Mobile'));
      expect(find.text('Berita Eksklusif Aplikasi Mobile'), findsOneWidget);
      expect(find.text('Galeri Khusus Website'), findsNothing);

      // --- MENU 2: CMS WEBSITE (All 8 sections) ---
      await tester.tap(find.text('CMS Website'));
      await tester.pumpAndSettle();

      Future<void> tapSectionChip(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      // 1. Branding
      expect(find.text('Branding & Identitas Website'), findsOneWidget);
      await scrollVerticalTo(find.text('Simpan Branding Website'));
      await tester.tap(find.text('Simpan Branding Website'));
      await flushUntil(() => recordedCalls.contains('PUT /api/cms/admin/branding'));
      expect(recordedCalls, contains('PUT /api/cms/admin/branding'));

      // 2. Hero
      await tapSectionChip('Hero');
      expect(find.text('Hero Banner Landing Page'), findsOneWidget);
      await scrollVerticalTo(find.text('Simpan Hero Website'));
      await tester.tap(find.text('Simpan Hero Website'));
      await flushUntil(() => recordedCalls.contains('PUT /api/cms/admin/hero'));
      expect(recordedCalls, contains('PUT /api/cms/admin/hero'));

      // 3. Tentang & Misi
      await tapSectionChip('Tentang & Misi');
      expect(find.text('Tentang Kami, Legalitas & Visi'), findsOneWidget);
      await scrollVerticalTo(find.text('Simpan Tentang Kami'));
      await tester.tap(find.text('Simpan Tentang Kami'));
      await flushUntil(() => recordedCalls.contains('PUT /api/cms/admin/about'));
      expect(recordedCalls, contains('PUT /api/cms/admin/about'));
      await scrollVerticalTo(find.text('Misi Pertama'));
      expect(find.text('Misi Pertama'), findsOneWidget);

      // 4. Layanan
      await tapSectionChip('Layanan');
      expect(find.text('Simpanan Pokok'), findsOneWidget);

      // 5. Galeri Website (must show website gallery only, NOT mobile-only news)
      await tapSectionChip('Galeri');
      expect(find.text('Galeri Khusus Website'), findsOneWidget);
      expect(find.text('Berita Eksklusif Aplikasi Mobile'), findsNothing);

      // 6. Pengurus
      await tapSectionChip('Pengurus');
      expect(find.text('Ashen Kuraesin'), findsOneWidget);

      // 7. Kontak
      await tapSectionChip('Kontak');
      expect(find.text('Kontak, Jam Layanan & Lokasi Kantor'), findsOneWidget);
      await scrollVerticalTo(find.text('Simpan Informasi Kontak'));
      await tester.tap(find.text('Simpan Informasi Kontak'));
      await flushUntil(() => recordedCalls.contains('PUT /api/cms/admin/contact'));
      expect(recordedCalls, contains('PUT /api/cms/admin/contact'));

      // 8. FAQ
      await tapSectionChip('FAQ');
      expect(find.text('Bagaimana cara daftar?'), findsOneWidget);

      await flushUntil();
      await tester.pump(const Duration(seconds: 20));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pengawas role sees read-only notice on CMS Mobile & CMS Website',
    (WidgetTester tester) async {
      HttpOverrides.global = null;
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final appState = buildOfficerState('pengawas');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AdminManagementScreen(appState: appState, initialMenu: 1),
        ),
      );
      for (int i = 0; i < 4; i++) {
        await tester.pump();
        await tester.runAsync(() async {
          await Future.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump();
      }

      expect(find.textContaining('Mode baca-saja'), findsOneWidget);
      expect(find.text('Simpan Branding Website'), findsNothing);
      expect(find.text('Asisten Konten'), findsNothing);
      await tester.pump(const Duration(seconds: 20));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Floating Asisten Konten generates draft and photos and applies to CMS Mobile forms cleanly',
    (WidgetTester tester) async {
      HttpOverrides.global = null;
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final appState = buildOfficerState('ketua');

      Future<void> flushIo() async {
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          await tester.runAsync(() async {
            await Future.delayed(const Duration(milliseconds: 90));
          });
          await tester.pump(const Duration(milliseconds: 60));
        }
        await tester.pump(const Duration(seconds: 4));
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AdminManagementScreen(appState: appState, initialTab: 1),
        ),
      );
      await flushIo();

      // FAB visible for Ketua on Kabar & Info Desa
      expect(find.text('Asisten Konten'), findsOneWidget);
      await tester.tap(find.text('Asisten Konten'));
      await tester.pumpAndSettle();

      // Sheet opens with news quick prompts and photo toggle
      expect(find.text('Dengan Foto'), findsOneWidget);
      expect(find.text('Target: Kabar & Info Desa'), findsOneWidget);

      await tester.tap(
        find.text('Kabar pelatihan kemasan UMKM purna pekerja migran desa'),
      );
      await flushIo();

      expect(recordedCalls, contains('POST /api/ai/cms-assistant'));
      expect(find.text('Pelatihan Kemasan UMKM Desa Indramayu'), findsOneWidget);
      expect(find.text('Terapkan ke Form'), findsOneWidget);

      await tester.tap(find.text('Terapkan ke Form'));
      await tester.pumpAndSettle();

      // Draft fields auto-filled into Kabar & Info Desa form
      expect(
        find.text('Pelatihan Kemasan UMKM Desa Indramayu'),
        findsWidgets,
      );
      expect(find.text('/assets/logo.png'), findsWidgets);

      // Switch to Siaran Notif & test text-only flow
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.text('Siaran Notif'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Asisten Konten'));
      await tester.pumpAndSettle();
      expect(find.text('Teks Saja'), findsOneWidget);

      await tester.tap(
        find.text('Pengumuman pembagian SHU anggota tahun buku ini'),
      );
      await flushIo();
      expect(find.text('Pengumuman SHU Tahun Buku 2026'), findsOneWidget);

      await tester.tap(find.text('Terapkan ke Form'));
      await tester.pumpAndSettle();

      expect(find.text('Pengumuman SHU Tahun Buku 2026'), findsWidgets);

      await tester.pump(const Duration(seconds: 20));
      expect(tester.takeException(), isNull);
    },
  );
}
