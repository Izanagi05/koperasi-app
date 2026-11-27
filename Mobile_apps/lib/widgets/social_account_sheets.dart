import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'top_notification.dart';

class SocialProviderMeta {
  final String id;
  final String name;
  final String shortName;
  final String defaultDomain;
  final Color brandColor;
  final Color bgTint;
  final Color borderTint;
  final String subtitleHint;

  const SocialProviderMeta({
    required this.id,
    required this.name,
    required this.shortName,
    required this.defaultDomain,
    required this.brandColor,
    required this.bgTint,
    required this.borderTint,
    required this.subtitleHint,
  });

  static const SocialProviderMeta google = SocialProviderMeta(
    id: 'google',
    name: 'Akun Google',
    shortName: 'Google',
    defaultDomain: 'gmail.com',
    brandColor: Color(0xFF4285F4),
    bgTint: Color(0xFFF8FAFC),
    borderTint: Color(0xFFE2E8F0),
    subtitleHint: 'Pilih langsung akun Google yang aktif di perangkat ini',
  );

  static const SocialProviderMeta apple = SocialProviderMeta(
    id: 'apple',
    name: 'Apple ID',
    shortName: 'Apple ID',
    defaultDomain: 'icloud.com',
    brandColor: Color(0xFF0F172A),
    bgTint: Color(0xFFF8FAFC),
    borderTint: Color(0xFFE2E8F0),
    subtitleHint: 'Masuk aman dengan akun iCloud / Apple ID Anda',
  );

  static const SocialProviderMeta facebook = SocialProviderMeta(
    id: 'facebook',
    name: 'Facebook',
    shortName: 'Facebook',
    defaultDomain: 'gmail.com',
    brandColor: Color(0xFF1877F2),
    bgTint: Color(0xFFF0F7FF),
    borderTint: Color(0xFFBFDBFE),
    subtitleHint: 'Tautkan akun Facebook untuk akses masuk instan',
  );

  /// Deteksi apakah berjalan di perangkat iOS / macOS.
  /// Di Android, opsi Apple ID disembunyikan sepenuhnya agar sesuai platform.
  static bool get isApplePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static bool get isAndroidPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static List<SocialProviderMeta> get availableProviders =>
      isApplePlatform
          ? const [google, apple, facebook]
          : const [google, facebook];

  static SocialProviderMeta fromId(String id) {
    switch (id.trim().toLowerCase()) {
      case 'apple':
        return apple;
      case 'facebook':
        return facebook;
      case 'google':
      default:
        return google;
    }
  }
}

/// Helper untuk memanggil Google Sign-In SDK & Native Android System Account Picker (AccountManager)
/// Menampilkan akun Google ASLI yang login di HP Android tanpa perlu dummy email.
class DeviceAccountPicker {
  static const MethodChannel _channel = MethodChannel(
    'com.koperasi.indramayu/device_accounts',
  );

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: <String>['email', 'profile'],
  );

  /// Mengembalikan Map {'email': '...', 'displayName': '...', 'status': 'picked' | 'canceled' | 'unavailable'}
  static Future<Map<String, String>> pickRealAccountOnDevice({
    String provider = 'google',
  }) async {
    // 1. Di Android: Utamakan Native System AccountManager agar langsung muncul
    //    pop-up akun asli (Google / Facebook / dll) yang tersimpan di HP user!
    if (SocialProviderMeta.isAndroidPlatform) {
      try {
        final res = await _channel.invokeMethod<dynamic>(
          'pickDeviceAccount',
          {'provider': provider.trim().toLowerCase()},
        );
        if (res is Map) {
          final email = res['email']?.toString().trim() ?? '';
          if (email.isNotEmpty) {
            return {'status': 'picked', 'email': email};
          }
        }
        return {'status': 'canceled'};
      } on MissingPluginException {
        // Lanjut ke GoogleSignIn SDK di bawah jika MethodChannel belum ter-register
      } catch (_) {}
    }

    // 2. Gunakan SDK resmi GoogleSignIn jika provider adalah Google
    if (provider.trim().toLowerCase() == 'google') {
      try {
        await _googleSignIn.signOut();
        final GoogleSignInAccount? account = await _googleSignIn.signIn();
        if (account != null && account.email.isNotEmpty) {
          return {
            'status': 'picked',
            'email': account.email.trim().toLowerCase(),
            if (account.displayName != null)
              'displayName': account.displayName!,
            if (account.photoUrl != null) 'photoUrl': account.photoUrl!,
            'id': account.id,
          };
        }
        return {'status': 'canceled'};
      } catch (_) {
        return {'status': 'unavailable'};
      }
    }

    return {'status': 'unavailable'};
  }

  /// Membaca daftar akun yang sudah diberikan izin visibilitas di AccountManager perangkat Android
  static Future<List<Map<String, String>>> getSavedDeviceAccounts() async {
    if (!SocialProviderMeta.isAndroidPlatform) return [];
    try {
      final res = await _channel.invokeMethod<dynamic>('getSavedDeviceAccounts');
      if (res is List) {
        return res
            .whereType<Map>()
            .map((e) => {
                  'email': e['email']?.toString() ?? '',
                  'type': e['type']?.toString() ?? '',
                })
            .where((e) => e['email']!.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return [];
  }
}

/// Widget Ikon Brand Resmi untuk Google, Apple ID, dan Facebook
class SocialBrandBadge extends StatelessWidget {
  final String providerId;
  final double size;

  const SocialBrandBadge({
    super.key,
    required this.providerId,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    final clean = providerId.trim().toLowerCase();
    if (clean == 'apple') {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Icon(
          Icons.apple_rounded,
          color: Colors.white,
          size: size * 0.62,
        ),
      );
    }

    if (clean == 'facebook') {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF1877F2),
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Icon(
          Icons.facebook_rounded,
          color: Colors.white,
          size: size * 0.62,
        ),
      );
    }

    // Default: Google 'G' Multi-Color Badge
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: const Color(0xFFDCE3DE), width: 1),
      ),
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size(size * 0.52, size * 0.52),
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double strokeWidth = w * 0.22;
    final Rect rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      w - strokeWidth,
      h - strokeWidth,
    );

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Merah (Atas)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.35, 1.55, false, paint);

    // Kuning (Kiri)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.58, false, paint);

    // Hijau (Bawah)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.75, 1.62, false, paint);

    // Biru (Kanan + Garis Horizontal Tengah)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.15, 0.92, false, paint);

    final Paint barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.5, h * 0.41, w * 0.48, strokeWidth * 0.92),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartu Pengaturan Penautan Akun Sosial (Digunakan di ProfileScreen & OfficerMainScaffold)
class SocialAccountsSettingsCard extends StatelessWidget {
  final AppState appState;

  const SocialAccountsSettingsCard({
    super.key,
    required this.appState,
  });

  @override
  Widget build(BuildContext context) {
    final providers = SocialProviderMeta.availableProviders;
    final linkedCount =
        providers.where((p) => appState.isSocialLinked(p.id)).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.link_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Akun Tertaut & Login SSO',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      SocialProviderMeta.isApplePlatform
                          ? 'Masuk cepat dengan Google, Apple ID, atau Facebook'
                          : 'Masuk cepat dengan akun Google atau Facebook Anda',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: linkedCount > 0
                      ? AppColors.primaryLight
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: linkedCount > 0
                        ? AppColors.primaryBorder
                        : AppColors.cardBorder,
                  ),
                ),
                child: Text(
                  '$linkedCount/${providers.length} Aktif',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: linkedCount > 0
                        ? AppColors.primaryDark
                        : AppColors.mutedText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Daftar Provider Sesuai Platform (Android: Google & Facebook)
          ...providers.asMap().entries.map((entry) {
            final index = entry.key;
            final meta = entry.value;
            final linkInfo = appState.getSocialLinkInfo(meta.id);
            final isLinked = linkInfo != null;
            final linkedEmail = linkInfo?['email']?.toString() ?? '';

            return Column(
              children: [
                if (index > 0)
                  const Divider(
                    height: 14,
                    color: AppColors.cardBorder,
                  ),
                InkWell(
                  onTap: () {
                    if (isLinked) {
                      _confirmUnlink(context, meta, linkedEmail);
                    } else {
                      showOAuthAccountChooserModal(
                        context: context,
                        appState: appState,
                        providerMeta: meta,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isLinked
                          ? AppColors.primaryLight.withValues(alpha: 0.55)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: isLinked
                          ? Border.all(color: AppColors.primaryBorder)
                          : null,
                    ),
                    child: Row(
                      children: [
                        SocialBrandBadge(providerId: meta.id, size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      meta.name,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.dark,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isLinked
                                          ? AppColors.primary
                                          : AppColors.background,
                                      borderRadius: BorderRadius.circular(20),
                                      border: isLinked
                                          ? null
                                          : Border.all(color: AppColors.cardBorder),
                                    ),
                                    child: Text(
                                      isLinked ? 'TERHUBUNG' : 'BELUM TAUT',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                        color: isLinked
                                            ? Colors.white
                                            : AppColors.mutedText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isLinked ? linkedEmail : meta.subtitleHint,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isLinked
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isLinked
                                      ? AppColors.primaryDark
                                      : AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isLinked)
                          OutlinedButton(
                            onPressed: () =>
                                _confirmUnlink(context, meta, linkedEmail),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.alertRed,
                              side: const BorderSide(color: Color(0xFFFECDD3)),
                              backgroundColor: const Color(0xFFFFF1F2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Putuskan',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else
                          ElevatedButton(
                            onPressed: () => showOAuthAccountChooserModal(
                              context: context,
                              appState: appState,
                              providerMeta: meta,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Hubungkan',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  void _confirmUnlink(
    BuildContext context,
    SocialProviderMeta meta,
    String linkedEmail,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCE3DE)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SocialBrandBadge(providerId: meta.id, size: 40),
                  InkWell(
                    onTap: () => Navigator.pop(ctx),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: Color(0xFF7A857F),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Putuskan ${meta.name}?',
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF17211C),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Akun $linkedEmail tidak akan bisa lagi digunakan untuk login cepat ke akun Koperasi ini sampai Anda menautkannya kembali.',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF526158),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF17211C),
                        side: const BorderSide(color: Color(0xFFDCE3DE)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await appState.unlinkSocialAccount(meta.id);
                        if (context.mounted) {
                          TopNotification.info(
                            context,
                            'Tautan ${meta.name} ($linkedEmail) berhasil diputuskan.',
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC84C4C),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        minimumSize: const Size(0, 46),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Putuskan',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Menampilkan Pemilih Akun OAuth:
  /// 1. Untuk Google di Android: Membuka Native Android System Account Picker (AccountManager)
  ///    sehingga yang muncul adalah 100% akun Google ASLI yang tersimpan di HP user!
  /// 2. Jika memilih Facebook atau jika di luar Android: Menampilkan modal OAuth tanpa akun dummy.
  static Future<void> showOAuthAccountChooserModal({
    required BuildContext context,
    required AppState appState,
    required SocialProviderMeta providerMeta,
  }) async {
    final rawName = appState.officerData?['fullName']?.toString() ??
        appState.officerData?['name']?.toString() ??
        appState.member?.fullName ??
        'Anggota Koperasi';

    // 1. DI ANDROID: Panggil Native Android System Account Chooser (untuk Google maupun Facebook/lainnya)!
    if (SocialProviderMeta.isAndroidPlatform) {
      final pickRes = await DeviceAccountPicker.pickRealAccountOnDevice(
        provider: providerMeta.id,
      );
      final status = pickRes['status'];

      if (status == 'picked') {
        final chosenEmail = (pickRes['email'] ?? '').trim().toLowerCase();
        final chosenName = pickRes['displayName'] ?? rawName;
        if (chosenEmail.isNotEmpty) {
          final res = await appState.linkSocialAccount(
            provider: providerMeta.id,
            socialEmail: chosenEmail,
            displayName: chosenName,
          );
          if (!context.mounted) return;
          if (res['success'] == true) {
            TopNotification.success(
              context,
              '${providerMeta.name} ($chosenEmail) berhasil ditautkan ke akun Koperasi Anda!',
            );
          } else {
            TopNotification.error(
              context,
              res['message']?.toString() ??
                  'Gagal menautkan ${providerMeta.name} ke database.',
            );
          }
        }
        return;
      } else if (status == 'canceled') {
        // User menutup dialog pemilih akun asli Android
        return;
      }
    }

    if (!context.mounted) return;

    // Ambil akun yang benar-benar tersimpan di perangkat (AccountManager) & database (bukan dummy)
    final deviceAccounts = await DeviceAccountPicker.getSavedDeviceAccounts();
    final savedDbAccounts =
        await appState.getRegisteredSocialAccounts(providerMeta.id);

    final mergedMap = <String, Map<String, dynamic>>{};
    for (final dev in deviceAccounts) {
      final em = (dev['email'] ?? '').trim().toLowerCase();
      if (em.isNotEmpty && em.contains('@')) {
        mergedMap[em] = {
          'email': em,
          'displayName': 'Akun Tersimpan di Perangkat Ini',
        };
      }
    }
    for (final dbAcc in savedDbAccounts) {
      final em = (dbAcc['email'] ?? '').toString().trim().toLowerCase();
      if (em.isNotEmpty) {
        mergedMap[em] = dbAcc;
      }
    }
    final savedAccounts = mergedMap.values.toList();
    if (!context.mounted) return;

    final customEmailCtrl = TextEditingController();
    bool showManualEmailInput = savedAccounts.isEmpty;
    String? loadingEmail;

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'OAuthModal',
      barrierColor: const Color(0xFF17211C).withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, anim1, anim2) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> selectAndLinkAccount(
              String selectedEmail,
              String selectedName,
            ) async {
              final cleanEmail = selectedEmail.trim().toLowerCase();
              if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
                TopNotification.error(
                  context,
                  'Masukkan alamat email ${providerMeta.shortName} yang valid.',
                );
                return;
              }
              setModalState(() => loadingEmail = cleanEmail);
              final res = await appState.linkSocialAccount(
                provider: providerMeta.id,
                socialEmail: cleanEmail,
                displayName: selectedName,
              );
              if (!ctx.mounted) return;
              setModalState(() => loadingEmail = null);

              if (res['success'] != true) {
                if (context.mounted) {
                  TopNotification.error(
                    context,
                    res['message']?.toString() ??
                        'Gagal menautkan akun ke database.',
                  );
                }
                return;
              }

              Navigator.of(ctx).pop();
              if (context.mounted) {
                TopNotification.success(
                  context,
                  '${providerMeta.name} ($cleanEmail) berhasil ditautkan!',
                );
              }
            }

            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(ctx).size.width * 0.9,
                  constraints: const BoxConstraints(maxWidth: 380),
                  margin: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDCE3DE)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF17211C).withValues(alpha: 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Bar Khas Pop-Up OAuth
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            SocialBrandBadge(
                              providerId: providerMeta.id,
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Hubungkan ${providerMeta.shortName}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF526158),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => Navigator.of(ctx).pop(),
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 19,
                                  color: Color(0xFF7A857F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFEDF1EE)),

                      // Judul Pilih Akun & Identitas Aplikasi
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B6B4F),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.diversity_3_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Tautkan ${providerMeta.name}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF17211C),
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            RichText(
                              textAlign: TextAlign.center,
                              text: const TextSpan(
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF526158),
                                ),
                                children: [
                                  TextSpan(text: 'ke profil '),
                                  TextSpan(
                                    text: 'Migrant Care Indramayu',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF17211C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Hanya tampilkan akun yang benar-benar tersimpan (tidak ada dummy Siti Masitoh)
                      if (!showManualEmailInput &&
                          savedAccounts.isNotEmpty) ...[
                        const Divider(
                          height: 1,
                          indent: 22,
                          endIndent: 22,
                          color: Color(0xFFEDF1EE),
                        ),
                        ...savedAccounts.map((acc) {
                          final accName =
                              acc['displayName']?.toString() ?? rawName;
                          final accEmail = acc['email']?.toString() ?? '';
                          final isRowLoading = loadingEmail == accEmail;

                          return Column(
                            children: [
                              InkWell(
                                onTap: loadingEmail != null
                                    ? null
                                    : () => selectAndLinkAccount(
                                          accEmail,
                                          accName,
                                        ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 19,
                                        backgroundColor:
                                            const Color(0xFF0B6B4F),
                                        child: Text(
                                          accEmail.isNotEmpty
                                              ? accEmail[0].toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              accEmail,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF17211C),
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              accName,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF526158),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isRowLoading)
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Color(0xFF0B6B4F),
                                          ),
                                        )
                                      else
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: Color(0xFF7A857F),
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(
                                height: 1,
                                indent: 22,
                                endIndent: 22,
                                color: Color(0xFFEDF1EE),
                              ),
                            ],
                          );
                        }),
                        InkWell(
                          onTap: () {
                            setModalState(() => showManualEmailInput = true);
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor: Color(0xFFF0F3EF),
                                  child: Icon(
                                    Icons.person_add_alt_1_outlined,
                                    size: 18,
                                    color: Color(0xFF17211C),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Gunakan akun yang lain',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF17211C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: customEmailCtrl,
                                autofocus: true,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText:
                                      'Email ${providerMeta.shortName} Anda',
                                  hintText:
                                      'nama@${providerMeta.defaultDomain}',
                                  filled: true,
                                  fillColor: const Color(0xFFF7F8F5),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDCE3DE),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDCE3DE),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  if (savedAccounts.isNotEmpty)
                                    TextButton(
                                      onPressed: () {
                                        setModalState(
                                          () => showManualEmailInput = false,
                                        );
                                      },
                                      child: const Text(
                                        'Kembali',
                                        style: TextStyle(
                                          color: Color(0xFF526158),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  const Spacer(),
                                  ElevatedButton(
                                    onPressed: loadingEmail != null
                                        ? null
                                        : () => selectAndLinkAccount(
                                              customEmailCtrl.text,
                                              rawName,
                                            ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0B6B4F),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: loadingEmail != null
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Hubungkan Akun',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Catatan Privasi OAuth Standar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
                        child: Text(
                          'Untuk melanjutkan, ${providerMeta.shortName} akan menautkan alamat email Anda dengan akun Koperasi PMI Indramayu.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF7A857F),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

/// Modal Pop-Up Pemilih Akun OAuth saat Login di LoginScreen
class SocialLoginPickerSheet {
  static Future<void> show({
    required BuildContext context,
    required AppState appState,
    required String providerId,
  }) async {
    final meta = SocialProviderMeta.fromId(providerId);

    // 1. DI ANDROID: Buka Native Android System Account Picker (Google / Facebook / dll)!
    if (SocialProviderMeta.isAndroidPlatform) {
      final pickRes = await DeviceAccountPicker.pickRealAccountOnDevice(
        provider: meta.id,
      );
      final status = pickRes['status'];

      if (status == 'picked') {
        final chosenEmail = (pickRes['email'] ?? '').trim().toLowerCase();
        if (chosenEmail.isNotEmpty) {
          final result = await appState.loginWithSocialAccount(
            provider: meta.id,
            socialEmail: chosenEmail,
          );
          if (!context.mounted) return;
          if (result['success'] == true) {
            TopNotification.success(
              context,
              'Selamat datang, ${result['memberFullName']}!',
            );
          } else {
            TopNotification.error(
              context,
              result['message']?.toString() ??
                  '${meta.name} ($chosenEmail) belum ditautkan ke akun Koperasi.',
            );
          }
        }
        return;
      } else if (status == 'canceled') {
        return;
      }
    }

    if (!context.mounted) return;

    final registeredAccounts =
        await appState.getRegisteredSocialAccounts(meta.id);
    final customEmailCtrl = TextEditingController();
    bool showManualInput = registeredAccounts.isEmpty;
    String? loadingEmail;

    if (!context.mounted) return;

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'SocialLoginModal',
      barrierColor: const Color(0xFF17211C).withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, anim1, anim2) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> handleSelectEmail(String email) async {
              final cleanEmail = email.trim().toLowerCase();
              if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
                TopNotification.error(
                  context,
                  'Masukkan alamat email ${meta.shortName} yang valid.',
                );
                return;
              }
              setModalState(() => loadingEmail = cleanEmail);
              final result = await appState.loginWithSocialAccount(
                provider: meta.id,
                socialEmail: cleanEmail,
              );
              if (!ctx.mounted) return;
              setModalState(() => loadingEmail = null);

              if (result['success'] == true) {
                Navigator.of(ctx).pop();
                if (context.mounted) {
                  TopNotification.success(
                    context,
                    'Selamat datang, ${result['memberFullName']}!',
                  );
                }
              } else {
                TopNotification.error(
                  context,
                  result['message']?.toString() ??
                      'Akun ${meta.shortName} belum ditautkan.',
                );
              }
            }

            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(ctx).size.width * 0.9,
                  constraints: const BoxConstraints(maxWidth: 380),
                  margin: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDCE3DE)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF17211C).withValues(alpha: 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Bar Khas Pop-Up OAuth
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            SocialBrandBadge(providerId: meta.id, size: 24),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Login dengan ${meta.shortName}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF526158),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => Navigator.of(ctx).pop(),
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 19,
                                  color: Color(0xFF7A857F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFEDF1EE)),

                      // Judul Pilih Akun
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B6B4F),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.diversity_3_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Pilih akun',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF17211C),
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            RichText(
                              textAlign: TextAlign.center,
                              text: const TextSpan(
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF526158),
                                ),
                                children: [
                                  TextSpan(text: 'untuk masuk ke '),
                                  TextSpan(
                                    text: 'Migrant Care Indramayu',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF17211C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (!showManualInput && registeredAccounts.isNotEmpty) ...[
                        const Divider(
                          height: 1,
                          indent: 22,
                          endIndent: 22,
                          color: Color(0xFFEDF1EE),
                        ),
                        ...registeredAccounts.map((acc) {
                          final email = acc['email']?.toString() ?? '';
                          final memberName =
                              acc['memberFullName']?.toString() ??
                                  'Anggota Koperasi';
                          final role =
                              (acc['role']?.toString() ?? 'anggota')
                                  .toUpperCase();
                          final isRowLoading = loadingEmail == email;

                          return Column(
                            children: [
                              InkWell(
                                onTap: loadingEmail != null
                                    ? null
                                    : () => handleSelectEmail(email),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 19,
                                        backgroundColor:
                                            const Color(0xFF0B6B4F),
                                        child: Text(
                                          email.isNotEmpty
                                              ? email[0].toUpperCase()
                                              : 'G',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              email,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF17211C),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              '$memberName ($role)',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: Color(0xFF526158),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isRowLoading)
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Color(0xFF0B6B4F),
                                          ),
                                        )
                                      else
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: Color(0xFF7A857F),
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(
                                height: 1,
                                indent: 22,
                                endIndent: 22,
                                color: Color(0xFFEDF1EE),
                              ),
                            ],
                          );
                        }),
                        InkWell(
                          onTap: () {
                            setModalState(() => showManualInput = true);
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor: Color(0xFFF0F3EF),
                                  child: Icon(
                                    Icons.person_add_alt_1_outlined,
                                    size: 18,
                                    color: Color(0xFF17211C),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Gunakan akun yang lain',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF17211C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (registeredAccounts.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Text(
                                    'Masukkan alamat email ${meta.name} yang telah Anda tautkan di menu Pengaturan Akun:',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF526158),
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              TextField(
                                controller: customEmailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: 'Email ${meta.shortName}',
                                  hintText: 'nama@${meta.defaultDomain}',
                                  filled: true,
                                  fillColor: const Color(0xFFF7F8F5),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDCE3DE),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDCE3DE),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  if (registeredAccounts.isNotEmpty)
                                    TextButton(
                                      onPressed: () {
                                        setModalState(
                                          () => showManualInput = false,
                                        );
                                      },
                                      child: const Text(
                                        'Kembali',
                                        style: TextStyle(
                                          color: Color(0xFF526158),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  const Spacer(),
                                  ElevatedButton(
                                    onPressed: loadingEmail != null
                                        ? null
                                        : () => handleSelectEmail(
                                              customEmailCtrl.text,
                                            ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0B6B4F),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: loadingEmail != null
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Lanjutkan',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
