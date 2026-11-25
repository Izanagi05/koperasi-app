import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../providers/app_state.dart';
import '../../services/image_picker_helper.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/file_downloader.dart';
import '../../widgets/logout_dialog.dart';
import '../../widgets/social_account_sheets.dart';
import '../../widgets/top_notification.dart';
import '../admin/admin_management_screen.dart';

class ProfileScreen extends StatefulWidget {
  final MemberProfile member;
  final AppState appState;

  const ProfileScreen({
    super.key,
    required this.member,
    required this.appState,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _imagePicker = ImagePicker();

  // State Pengaturan Aplikasi (Disimpan ke SharedPreferences)
  bool _notifInstallmentReminder = true;
  bool _notifSavingsMutation = true;
  bool _notifAiDailyInsight = true;
  bool _notifCooperativeNews = true;
  bool _privacyHideBalanceDefault = false;
  String _aiLanguageStyle = 'Ramah Khas Indramayu (Sampurasun)';

  @override
  void initState() {
    super.initState();
    _loadSavedPreferences();
  }

  Future<void> _loadSavedPreferences() async {
    final prefs = await SessionService.loadAppPreferences();
    if (!mounted) return;
    setState(() {
      _notifInstallmentReminder = prefs['notifInstallmentReminder'] ?? true;
      _notifSavingsMutation = prefs['notifSavingsMutation'] ?? true;
      _notifAiDailyInsight = prefs['notifAiDailyInsight'] ?? true;
      _notifCooperativeNews = prefs['notifCooperativeNews'] ?? true;
      _privacyHideBalanceDefault = widget.appState.isBalanceSensorActive;
      _aiLanguageStyle = widget.appState.aiLanguageStyle;
    });
  }

  Future<void> _savePreferences({String? toastMsg}) async {
    await SessionService.saveAppPreferences({
      'notifInstallmentReminder': _notifInstallmentReminder,
      'notifSavingsMutation': _notifSavingsMutation,
      'notifAiDailyInsight': _notifAiDailyInsight,
      'notifCooperativeNews': _notifCooperativeNews,
      'privacyHideBalanceDefault': widget.appState.isBalanceSensorActive,
      'aiLanguageStyle': widget.appState.aiLanguageStyle,
    });
    if (toastMsg != null && mounted) {
      TopNotification.success(context, toastMsg);
    }
  }

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  Future<Uint8List?> _captureWidgetToPng(GlobalKey boundaryKey) async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(const Duration(milliseconds: 60));
      RenderRepaintBoundary? boundary =
          boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;
      if (kDebugMode && boundary.debugNeedsPaint) {
        await WidgetsBinding.instance.endOfFrame;
        await Future.delayed(const Duration(milliseconds: 40));
      }
      final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('_captureWidgetToPng error: $e');
      return null;
    }
  }

  // =========================================================================
  // 1. MODAL EDIT PROFIL & FOTO AVATAR (TERHUBUNG KE PUT /api/auth/profile)
  // =========================================================================
  void _showEditProfileSheet() {
    final member = widget.member;
    final nameCtrl = TextEditingController(text: member.fullName);
    final phoneCtrl = TextEditingController(text: member.phone);
    final emailCtrl = TextEditingController(text: member.email);
    final addressCtrl = TextEditingController(text: member.address);

    Uint8List? pickedAvatarBytes;
    String? pickedAvatarDataUri;
    bool isSaving = false;
    bool isPickingPhoto = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> pickNewAvatar(bool fromCamera) async {
              setModalState(() {
                isPickingPhoto = true;
                errorMsg = null;
              });
              try {
                final result = await ImagePickerHelper.pickImage(
                  fromCamera: fromCamera,
                  maxWidth: 600,
                  maxHeight: 600,
                  imageQuality: 85,
                );
                if (result != null) {
                  setModalState(() {
                    pickedAvatarBytes = result.bytes;
                    pickedAvatarDataUri = result.dataUri;
                    isPickingPhoto = false;
                  });
                } else {
                  setModalState(() {
                    isPickingPhoto = false;
                    if (fromCamera && kIsWeb) {
                      errorMsg =
                          'Akses kamera tidak dapat dibuka secara langsung jika menggunakan IP HTTP biasa. Silakan buka aplikasi melalui tautan HTTPS/Ngrok atau gunakan tombol "Pilih Galeri".';
                    }
                  });
                }
              } catch (e) {
                setModalState(() {
                  isPickingPhoto = false;
                  errorMsg = 'Gagal memuat foto: $e';
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pengaturan & Ubah Profil',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: AppColors.primaryLight,
                            child: ClipOval(
                              child:
                                  isPickingPhoto
                                      ? const Center(
                                        child: SizedBox(
                                          width: 26,
                                          height: 26,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      )
                                      : pickedAvatarBytes != null
                                      ? Image.memory(
                                        pickedAvatarBytes!,
                                        width: 88,
                                        height: 88,
                                        fit: BoxFit.cover,
                                      )
                                      : (member.avatarUrl.isNotEmpty &&
                                         (member.avatarUrl.startsWith('http://') ||
                                          member.avatarUrl.startsWith('https://') ||
                                          member.avatarUrl.startsWith('data:image')))
                                      ? Image.network(
                                        member.avatarUrl,
                                        width: 88,
                                        height: 88,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (_, __, ___) => const Icon(
                                              Icons.person_rounded,
                                              size: 48,
                                              color: AppColors.primary,
                                            ),
                                      )
                                      : const Icon(
                                          Icons.person_rounded,
                                          size: 48,
                                          color: AppColors.primary,
                                        ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap:
                                  isPickingPhoto
                                      ? null
                                      : () => pickNewAvatar(false),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed:
                              isPickingPhoto
                                  ? null
                                  : () => pickNewAvatar(false),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 16,
                          ),
                          label: const Text(
                            'Pilih Galeri',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.primary,
                            iconColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(
                                color: AppColors.primaryBorder,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed:
                              isPickingPhoto ? null : () => pickNewAvatar(true),
                          icon: const Icon(Icons.camera_alt_outlined, size: 16),
                          label: const Text(
                            'Kamera',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.primary,
                            iconColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(
                                color: AppColors.primaryBorder,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFFBE123C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    _buildModalField(
                      label: 'Nama Lengkap Sesuai KTP',
                      controller: nameCtrl,
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Nomor WhatsApp / HP Aktif',
                      controller: phoneCtrl,
                      icon: Icons.phone_iphone_rounded,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Alamat Email',
                      controller: emailCtrl,
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Alamat Domisili Lengkap',
                      controller: addressCtrl,
                      icon: Icons.home_outlined,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed:
                            isSaving
                                ? null
                                : () async {
                                  if (nameCtrl.text.trim().isEmpty) {
                                    setModalState(
                                      () =>
                                          errorMsg =
                                              'Nama lengkap tidak boleh kosong.',
                                    );
                                    return;
                                  }
                                  setModalState(() {
                                    isSaving = true;
                                    errorMsg = null;
                                  });

                                  final res = await widget.appState
                                      .updateMemberProfile(
                                        name: nameCtrl.text.trim(),
                                        phone: phoneCtrl.text.trim(),
                                        email: emailCtrl.text.trim(),
                                        address: addressCtrl.text.trim(),
                                        avatarDataUri: pickedAvatarDataUri,
                                      );

                                  if (!ctx.mounted) return;
                                  if (res['success'] == true) {
                                    Navigator.pop(ctx);
                                    TopNotification.success(
                                      context,
                                      'Profil anggota berhasil diperbarui ke server!',
                                    );
                                  } else {
                                    setModalState(() {
                                      isSaving = false;
                                      errorMsg =
                                          res['message'] ??
                                          'Gagal menyimpan perubahan.';
                                    });
                                  }
                                },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        child:
                            isSaving
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Text(
                                  'Simpan Perubahan Profil',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =========================================================================
  // 2. MODAL ATUR / GANTI PIN TRANSAKSI & KEAMANAN MASUK APLIKASI (6 DIGIT)
  // =========================================================================
  void _showPinSecuritySheet() {
    final currentPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    final confirmPinCtrl = TextEditingController();
    bool hasExistingPin = widget.appState.hasPinSet;
    bool enableLockOnStart = widget.appState.isPinEnabled || !hasExistingPin;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            hasExistingPin
                                ? 'Ganti PIN Transaksi & Keamanan'
                                : 'Buat PIN Keamanan 6-Digit',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.dark,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Text(
                      'Saat PIN Keamanan aktif, setiap kali pengguna masuk/membuka aplikasi akan diminta memasukkan 6 digit PIN ini terlebih dahulu.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mutedText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Switch Wajibkan PIN saat Login / Buka Aplikasi
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.phonelink_lock_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Wajibkan PIN Saat Masuk Aplikasi',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.dark,
                                  ),
                                ),
                                Text(
                                  'Tampilkan layar kunci PIN setelah login / buka APK',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: enableLockOnStart,
                            activeColor: AppColors.primary,
                            onChanged: (val) async {
                              setModalState(() => enableLockOnStart = val);
                              if (hasExistingPin) {
                                await widget.appState.togglePinSecurity(val);
                                setState(() {});
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    // Switch Biometrik / Face ID
                    if (widget.appState.isBiometricSupported) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.primaryBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              widget.appState.biometricLabel
                                          .toLowerCase()
                                          .contains('wajah') ||
                                      widget.appState.biometricLabel
                                          .toLowerCase()
                                          .contains('face')
                                  ? Icons.face_unlock_rounded
                                  : Icons.fingerprint_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Aktifkan ${widget.appState.biometricLabel}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.dark,
                                    ),
                                  ),
                                  const Text(
                                    'Buka aplikasi cepat menggunakan sensor biometrik perangkat',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: widget.appState.isBiometricEnabled,
                              activeColor: AppColors.primary,
                              onChanged: (val) async {
                                if (val &&
                                    !hasExistingPin &&
                                    newPinCtrl.text.length != 6) {
                                  setModalState(
                                    () =>
                                        errorMsg =
                                            'Harap buat 6-Digit PIN terlebih dahulu sebagai cadangan verifikasi.',
                                  );
                                  return;
                                }
                                await widget.appState.toggleBiometricSecurity(
                                  val,
                                );
                                setModalState(() {});
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),

                    if (errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFFBE123C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    if (hasExistingPin) ...[
                      _buildModalField(
                        label: 'PIN 6-Digit Saat Ini',
                        controller: currentPinCtrl,
                        icon: Icons.lock_clock_outlined,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 6,
                      ),
                      const SizedBox(height: 12),
                    ],

                    _buildModalField(
                      label:
                          hasExistingPin
                              ? 'PIN 6-Digit Baru'
                              : 'Buat PIN 6-Digit (Angka)',
                      controller: newPinCtrl,
                      icon: Icons.pin_outlined,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 6,
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Ulangi PIN 6-Digit Baru',
                      controller: confirmPinCtrl,
                      icon: Icons.verified_user_outlined,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 6,
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (hasExistingPin &&
                              !widget.appState.verifyCurrentPin(
                                currentPinCtrl.text.trim(),
                              )) {
                            setModalState(
                              () =>
                                  errorMsg =
                                      'PIN saat ini yang Anda masukkan tidak sesuai.',
                            );
                            return;
                          }
                          final newPin = newPinCtrl.text.trim();
                          if (newPin.length != 6 ||
                              !RegExp(r'^[0-9]{6}$').hasMatch(newPin)) {
                            setModalState(
                              () =>
                                  errorMsg =
                                      'PIN wajib terdiri dari tepat 6 digit angka (contoh: 123456).',
                            );
                            return;
                          }
                          if (newPin != confirmPinCtrl.text.trim()) {
                            setModalState(
                              () =>
                                  errorMsg =
                                      'Konfirmasi PIN 6-digit tidak cocok.',
                            );
                            return;
                          }

                          await widget.appState.saveSecurityPin(
                            newPin,
                            enable: enableLockOnStart,
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          setState(() {});
                          TopNotification.success(
                            context,
                            'PIN Keamanan 6-Digit berhasil disimpan dan diaktifkan!',
                          );
                        },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                        label: Text(
                          hasExistingPin
                              ? 'Simpan PIN Baru'
                              : 'Aktifkan PIN Keamanan',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                      ),
                    ),

                    if (hasExistingPin) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.appState.lockAppNow();
                        },
                        icon: const Icon(
                          Icons.lock_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'Kunci Aplikasi Sekarang (Tes Layar Masuk PIN)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          side: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =========================================================================
  // 3. MODAL UBAH KATA SANDI (TERHUBUNG KE POST /api/auth/change-password)
  // =========================================================================
  void _showChangePasswordSheet() {
    final currentPwCtrl = TextEditingController();
    final newPwCtrl = TextEditingController();
    final confirmPwCtrl = TextEditingController();
    bool obscure1 = true;
    bool obscure2 = true;
    bool isSubmitting = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ubah Kata Sandi Keamanan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Perbarui kata sandi secara berkala untuk menjaga keamanan akun simpan pinjam Anda.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFFBE123C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    _buildModalField(
                      label: 'Kata Sandi Saat Ini',
                      controller: currentPwCtrl,
                      icon: Icons.lock_outline_rounded,
                      obscureText: obscure1,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure1
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                        ),
                        onPressed:
                            () => setModalState(() => obscure1 = !obscure1),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Kata Sandi Baru (Min. 6 Karakter)',
                      controller: newPwCtrl,
                      icon: Icons.vpn_key_outlined,
                      obscureText: obscure2,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure2
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                        ),
                        onPressed:
                            () => setModalState(() => obscure2 = !obscure2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Konfirmasi Kata Sandi Baru',
                      controller: confirmPwCtrl,
                      icon: Icons.lock_reset_rounded,
                      obscureText: obscure2,
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (currentPwCtrl.text.isEmpty ||
                                      newPwCtrl.text.length < 6) {
                                    setModalState(
                                      () =>
                                          errorMsg =
                                              'Kata sandi baru minimal 6 karakter.',
                                    );
                                    return;
                                  }
                                  if (newPwCtrl.text != confirmPwCtrl.text) {
                                    setModalState(
                                      () =>
                                          errorMsg =
                                              'Konfirmasi kata sandi baru tidak cocok.',
                                    );
                                    return;
                                  }
                                  setModalState(() {
                                    isSubmitting = true;
                                    errorMsg = null;
                                  });

                                  final res = await widget.appState
                                      .changeAccountPassword(
                                        currentPassword: currentPwCtrl.text,
                                        newPassword: newPwCtrl.text,
                                      );

                                  if (!ctx.mounted) return;
                                  if (res['success'] == true) {
                                    Navigator.pop(ctx);
                                    TopNotification.success(
                                      context,
                                      'Kata sandi berhasil diperbarui!',
                                    );
                                  } else {
                                    setModalState(() {
                                      isSubmitting = false;
                                      errorMsg =
                                          res['message'] ??
                                          'Kata sandi saat ini tidak sesuai.';
                                    });
                                  }
                                },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        child:
                            isSubmitting
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Text(
                                  'Perbarui Kata Sandi',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =========================================================================
  // 4. MODAL UNDUH KARTU ANGGOTA DIGITAL (e-KTA) RESMI (.PNG DOWNLOAD)
  // =========================================================================
  void _showDownloadKtaSheet() {
    final member = widget.member;
    final ktaBoundaryKey = GlobalKey();
    bool isDownloading = false;
    bool showBackSide = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kartu Tanda Anggota Digital (e-KTA)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Text(
                      'Kartu resmi identitas anggota berbadan hukum Akta No. 29/2023 Koperasi Peduli Buruh Migran Indramayu.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Toggle Sisi Depan / Sisi Belakang
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap:
                                  () =>
                                      setModalState(() => showBackSide = false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      !showBackSide
                                          ? Colors.white
                                          : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow:
                                      !showBackSide
                                          ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                          : null,
                                ),
                                child: Text(
                                  'Sisi Depan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                        !showBackSide
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                    color:
                                        !showBackSide
                                            ? AppColors.primaryDark
                                            : AppColors.mutedText,
                                  ),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap:
                                  () =>
                                      setModalState(() => showBackSide = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      showBackSide
                                          ? Colors.white
                                          : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow:
                                      showBackSide
                                          ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                          : null,
                                ),
                                child: Text(
                                  'Sisi Belakang',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                        showBackSide
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                    color:
                                        showBackSide
                                            ? AppColors.primaryDark
                                            : AppColors.mutedText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Area yang di-capture menjadi file Gambar PNG Resmi
                    RepaintBoundary(
                      key: ktaBoundaryKey,
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(4),
                        child:
                            showBackSide
                                ? _buildCleanKtaBack(member)
                                : _buildCleanKtaFront(
                                  member,
                                  isDownloadPreview: true,
                                ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed:
                            isDownloading
                                ? null
                                : () async {
                                  setModalState(() => isDownloading = true);
                                  final bytes = await _captureWidgetToPng(
                                    ktaBoundaryKey,
                                  );
                                  if (bytes != null) {
                                    final sideLabel =
                                        showBackSide ? 'Belakang' : 'Depan';
                                    final fileName =
                                        'e-KTA_${sideLabel}_${member.memberNumber.replaceAll('-', '_')}.png';
                                    final ok = await FileDownloader.downloadBytes(
                                      bytes: bytes,
                                      fileName: fileName,
                                      mimeType: 'image/png',
                                    );
                                    if (!ctx.mounted) return;
                                    if (ok) {
                                      Navigator.pop(ctx);
                                      TopNotification.success(
                                        context,
                                        'File $fileName berhasil disimpan ke folder Download & Galeri perangkat!',
                                      );
                                    } else {
                                      setModalState(() => isDownloading = false);
                                      TopNotification.error(
                                        context,
                                        'Gagal menyimpan e-KTA ke penyimpanan perangkat.',
                                      );
                                    }
                                  } else {
                                    setModalState(() => isDownloading = false);
                                    if (ctx.mounted) {
                                      TopNotification.error(
                                        context,
                                        'Gagal merender gambar e-KTA. Silakan coba lagi.',
                                      );
                                    }
                                  }
                                },
                        icon:
                            isDownloading
                                ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(Icons.download_rounded, size: 20),
                        label: Flexible(
                          child: Text(
                            isDownloading
                                ? 'Menyiapkan File e-KTA...'
                                : 'Unduh e-KTA (${showBackSide ? 'Belakang' : 'Depan'}) (.PNG)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- WIDGET HELPER KTA CLEAN DESIGN (SELARAS HERO CARD HOME PAGE) ---
  Widget _buildCleanKtaFront(
    MemberProfile member, {
    bool isDownloadPreview = false,
  }) {
    final isVerified = member.isVerified;
    final statusLabel = isVerified
        ? 'ANGGOTA AKTIF'
        : (member.isStep3PaymentPending
            ? 'MENUNGGU SETORAN'
            : 'CALON ANGGOTA');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Watermark Guilloche Security Pattern lembut senada emerald Home
            Positioned.fill(
              child: CustomPaint(
                painter: _KtaGuillochePainter(
                  color: AppColors.primary.withValues(alpha: 0.055),
                ),
              ),
            ),
            // Soft Mint Halo Corner Accent
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 145,
                height: 145,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.06),
                ),
              ),
            ),
            // Card Content
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Bar: Brand Emblem + Status Pill (matching Home Pill)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.primaryBorder,
                                ),
                              ),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.account_balance_rounded,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'KOPERASI MIGRANT CARE',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.dark,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  SizedBox(height: 1),
                                  Text(
                                    'Desa Peduli Buruh Migran • Indramayu',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: AppColors.mutedText,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isVerified
                              ? AppColors.primaryLight
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isVerified
                                ? AppColors.primaryBorder
                                : const Color(0xFFFDE68A),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isVerified
                                    ? AppColors.primary
                                    : AppColors.accentDark,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: iOSTypography.pill(
                                color: isVerified
                                    ? AppColors.primaryDark
                                    : const Color(0xFF92400E),
                                fontSize: 9.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Middle Row: Member Identity + Avatar Photo
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: isDownloadPreview ? null : _showEditProfileSheet,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.primaryBorder,
                                  width: 1.5,
                                ),
                                color: AppColors.primaryLight,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14.5),
                                child: (member.avatarUrl.isNotEmpty &&
                                        (member.avatarUrl.startsWith('http://') ||
                                         member.avatarUrl.startsWith('https://') ||
                                         member.avatarUrl.startsWith('data:image')))
                                    ? Image.network(
                                        member.avatarUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          color: AppColors.primaryLight,
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            Icons.person_rounded,
                                            color: AppColors.primary,
                                            size: 28,
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: AppColors.primaryLight,
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.person_rounded,
                                          color: AppColors.primary,
                                          size: 28,
                                        ),
                                      ),
                              ),
                            ),
                            if (!isDownloadPreview)
                              Positioned(
                                bottom: -3,
                                right: -3,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'KARTU TANDA ANGGOTA',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              member.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: iOSTypography.title3(
                                color: AppColors.dark,
                                weight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              member.activeBusinessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: iOSTypography.footnote(
                                color: AppColors.mutedText,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Bottom Inner Identity Strip (identik dengan Strip 3-Pilar Home Page)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Text(
                                    'Nomor Anggota',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  member.memberNumber,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                    color: AppColors.dark,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: AppColors.cardBorder,
                        ),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isVerified
                                          ? AppColors.secondary
                                          : AppColors.accentDark,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Text(
                                    'Tingkat Akses',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                member.hasAllFeaturesUnlocked
                                    ? 'Level 3 • Penuh'
                                    : (member.hasLoanUnlocked
                                        ? 'Level 2 • Pinjaman'
                                        : (member.hasWajibUnlocked
                                            ? 'Level 1 • Aktif'
                                            : 'Verifikasi')),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isVerified
                                      ? AppColors.primaryDark
                                      : AppColors.accentDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCleanKtaBack(MemberProfile member) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pita Header Emerald Gradien Selaras Home Page
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                gradient: AppColors.heroGradient,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'KARTU TANDA ANGGOTA DIGITAL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.7,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'KTA-ID',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Strip Tanda Tangan Anggota
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        member.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'cursive',
                          fontSize: 14,
                          color: AppColors.dark,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: const Text(
                      'TERVERIFIKASI',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Ketentuan & QR Code
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KETENTUAN KARTU ANGGOTA',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          '1. Kartu resmi identitas anggota Koperasi Migrant Care Indramayu.\n'
                          '2. Hak akses layanan simpan pinjam & partisipasi RAT.\n'
                          '3. Jika menemukan kartu ini, harap kembalikan ke sekretariat.',
                          style: TextStyle(
                            fontSize: 8.5,
                            color: AppColors.mutedText,
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Akta Pendirian No. 29/2023 • Kemenkop UKM RI',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                            color: AppColors.lightText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primaryBorder),
                        ),
                        child: const Icon(
                          Icons.qr_code_2_rounded,
                          size: 50,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'SCAN VERIFY',
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedText,
                          letterSpacing: 0.5,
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

  Widget _buildCardActionRow() {
    return Row(
      children: [
        Expanded(
          child: _buildActionPill(
            icon: Icons.download_rounded,
            label: 'Unduh e-KTA',
            onTap: _showDownloadKtaSheet,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildActionPill(
            icon: Icons.qr_code_2_rounded,
            label: 'QR Anggota',
            onTap: _showDownloadKtaSheet,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildActionPill(
            icon: Icons.edit_outlined,
            label: 'Edit Profil',
            onTap: _showEditProfileSheet,
          ),
        ),
      ],
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: iOSTypography.caption1(
                  color: AppColors.dark,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 5. MODAL UNDUH LAPORAN TAHUNAN RAT & BUKTI SHU (.PNG / DOKUMEN RESMI)
  // =========================================================================
  void _showDownloadShuReportSheet() {
    final member = widget.member;
    final activeLoan = widget.appState.activeLoan;
    final shuAlloc = widget.appState.myShuReport?['myAllocation'] as Map<String, dynamic>?;
    final shuFormula = widget.appState.myShuReport?['formula'] as Map<String, dynamic>?;
    final modalPct = (shuFormula?['jasaModalPersen'] as num?)?.toInt() ?? 60;
    final pinjamanPct = (shuFormula?['jasaPinjamanPersen'] as num?)?.toInt() ?? 40;
    final jasaModal = (shuAlloc?['shuJasaModal'] as num?)?.round() ?? ((member.simpananPokok + member.simpananWajib) * 0.055).round();
    final jasaUsaha = (shuAlloc?['shuJasaPinjaman'] as num?)?.round() ??
        (activeLoan != null ? (activeLoan.principalAmount * 0.03).round() : 0);
    final totalShu = (shuAlloc?['totalShuDiterima'] as num?)?.round() ?? (jasaModal + jasaUsaha);
    final shuBoundaryKey = GlobalKey();
    bool isDownloading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final screenHeight = MediaQuery.of(ctx).size.height;
            return Container(
              constraints: BoxConstraints(maxHeight: screenHeight * 0.90),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Handle Bar
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header Sheet
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Laporan Tahunan RAT & Bukti SHU',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFF64748B),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        splashRadius: 20,
                      ),
                    ],
                  ),
                  const Text(
                    'Sertifikat resmi bukti perhitungan bagi hasil Sisa Hasil Usaha (SHU) Tahun Buku 2026.',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 14),

                  // Area Dokumen yang Scrollable & Responsif di Seluruh Ukuran HP
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          RepaintBoundary(
                            key: shuBoundaryKey,
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // 1. Kop Resmi Lembaga
                                  Center(
                                    child: Column(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF09A46E),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Center(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Image.asset(
                                                'assets/images/logo.png',
                                                width: 26,
                                                height: 26,
                                                fit: BoxFit.contain,
                                                errorBuilder:
                                                    (_, __, ___) => const Icon(
                                                      Icons
                                                          .account_balance_rounded,
                                                      size: 24,
                                                      color: Colors.white,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          'KOPERASI MIGRANT CARE INDRAMAYU',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'Badan Hukum Akta Pendirian No. 29 Tahun 2023 • Kemenkop UKM',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryLight,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: AppColors.primaryBorder,
                                            ),
                                          ),
                                          child: const Text(
                                            'BUKTI SHU • RAT TAHUN BUKU 2026',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primaryDark,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Divider(
                                    color: Color(0xFFE2E8F0),
                                    height: 1,
                                  ),
                                  const SizedBox(height: 12),

                                  // 2. Data Anggota (Responsif Menggunakan Flex)
                                  _buildReportRow(
                                    'Nama Anggota',
                                    member.fullName.toUpperCase(),
                                    isBold: true,
                                  ),
                                  _buildReportRow(
                                    'Nomor Anggota (NIA)',
                                    member.memberNumber,
                                  ),
                                  _buildReportRow('NIK', member.nik),
                                  _buildReportRow(
                                    'Unit Usaha / Pekerjaan',
                                    member.activeBusinessName,
                                  ),
                                  const SizedBox(height: 10),
                                  const Divider(
                                    color: Color(0xFFE2E8F0),
                                    height: 1,
                                  ),
                                  const SizedBox(height: 10),

                                  // 3. Rincian Simpanan
                                  const Text(
                                    'I. RINCIAN MODAL SIMPANAN ANGGOTA',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  _buildReportRow(
                                    'Simpanan Pokok',
                                    _formatRupiah(member.simpananPokok),
                                  ),
                                  _buildReportRow(
                                    'Simpanan Wajib',
                                    _formatRupiah(member.simpananWajib),
                                  ),
                                  _buildReportRow(
                                    'Simpanan Sukarela',
                                    _formatRupiah(member.simpananSukarela),
                                  ),
                                  _buildReportRow(
                                    'Total Simpanan Aktif',
                                    _formatRupiah(member.totalSimpanan),
                                    isBold: true,
                                    valueColor: AppColors.primaryDark,
                                  ),
                                  const SizedBox(height: 10),
                                  const Divider(
                                    color: Color(0xFFE2E8F0),
                                    height: 1,
                                  ),
                                  const SizedBox(height: 10),

                                  // 4. Partisipasi & Jasa SHU
                                  const Text(
                                    'II. PARTISIPASI USAHA & BAGI HASIL SHU',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  _buildReportRow(
                                    'Pinjaman Berjalan',
                                    activeLoan != null
                                        ? '${activeLoan.loanNumber} (${_formatRupiah(activeLoan.principalAmount)})'
                                        : 'Tidak Ada Pinjaman Aktif',
                                  ),
                                  _buildReportRow(
                                    'Jasa Modal Simpok+Simwa ($modalPct%)',
                                    _formatRupiah(jasaModal),
                                  ),
                                  _buildReportRow(
                                    'Jasa Pinjaman ($pinjamanPct%)',
                                    _formatRupiah(jasaUsaha),
                                  ),
                                  const SizedBox(height: 12),

                                  // 5. Total Estimasi SHU Diterima (Banner Eksekutif)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: AppColors.heroGradient,
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.22,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'TOTAL ESTIMASI SHU DITERIMA',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFFD1FAE5),
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              SizedBox(height: 2),
                                              Text(
                                                'Tahun Buku Berjalan 2026',
                                                style: TextStyle(
                                                  fontSize: 8.5,
                                                  color: Colors.white70,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          _formatRupiah(totalShu),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // 6. Tanda Tangan & Cap Digital Resmi
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: const [
                                            Text(
                                              'Bendahara Koperasi',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                            SizedBox(height: 18),
                                            Text(
                                              'Hj. Nurul Hidayati, S.E.',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.primaryBorder,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.verified_rounded,
                                          size: 22,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: const [
                                            Text(
                                              'Ketua Pengurus',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                            SizedBox(height: 18),
                                            Text(
                                              'Drs. H. Bambang S., M.M.',
                                              textAlign: TextAlign.right,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Tombol Unduh Dokumen Resmi
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed:
                          isDownloading
                              ? null
                              : () async {
                                setModalState(() => isDownloading = true);
                                final bytes = await _captureWidgetToPng(
                                  shuBoundaryKey,
                                );
                                if (bytes != null) {
                                  final fileName =
                                      'Laporan_RAT_SHU_${member.memberNumber.replaceAll('-', '_')}.png';
                                  final ok = await FileDownloader.downloadBytes(
                                    bytes: bytes,
                                    fileName: fileName,
                                    mimeType: 'image/png',
                                  );
                                  if (!ctx.mounted) return;
                                  if (ok) {
                                    Navigator.pop(ctx);
                                    TopNotification.success(
                                      context,
                                      'Dokumen $fileName berhasil disimpan ke folder Download & Galeri perangkat!',
                                    );
                                  } else {
                                    setModalState(() => isDownloading = false);
                                    TopNotification.error(
                                      context,
                                      'Gagal menyimpan dokumen RAT & SHU ke perangkat.',
                                    );
                                  }
                                } else {
                                  setModalState(() => isDownloading = false);
                                  if (ctx.mounted) {
                                    TopNotification.error(
                                      context,
                                      'Gagal merender dokumen RAT & SHU. Silakan coba lagi.',
                                    );
                                  }
                                }
                              },
                      icon:
                          isDownloading
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : const Icon(Icons.download_rounded, size: 20),
                      label: Flexible(
                        child: Text(
                          isDownloading
                              ? 'Mengunduh Dokumen SHU...'
                              : 'Unduh Laporan RAT & SHU (.PNG)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReportRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                color:
                    valueColor ??
                    (isBold
                        ? AppColors.primaryDark
                        : const Color(0xFF1E293B)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. MODAL HUBUNGI PENDAMPING LAPANGAN DESA & PENGURUS (WHATSAPP LANGSUNG)
  // =========================================================================
  void _showContactSupportSheet() {
    final contact = widget.appState.cmsData?.contact;
    final officeWa = '6281323850043';

    final contactsList = [
      {
        'name': 'Sekretariat & Verifikasi Anggota',
        'person': 'Ahmad Fauzi, S.Kom. (Sekretaris Umum)',
        'phone': '+62 813-2385-0043',
        'wa': officeWa,
        'msg':
            'Sampurasun Pak Ahmad Fauzi, saya ${widget.member.fullName} (${widget.member.memberNumber}) ingin berkonsultasi terkait administrasi keanggotaan koperasi.',
      },
      {
        'name': 'Layanan Simpanan & Angsuran Pinjaman',
        'person': 'Hj. Nurul Hidayati, S.E. (Bendahara)',
        'phone': '+62 812-3456-7892',
        'wa': '6281234567892',
        'msg':
            'Sampurasun Ibu Bendahara, saya ${widget.member.fullName} (${widget.member.memberNumber}) ingin konfirmasi transaksi simpan pinjam koperasi.',
      },
      {
        'name': 'Pendamping Lapangan UMKM Desa Indramayu',
        'person': 'Tim Pemberdayaan Usaha Purna PMI',
        'phone': '+62 813-2385-0043',
        'wa': officeWa,
        'msg':
            'Sampurasun Pendamping Desa, saya ${widget.member.fullName} ingin konsultasi pendampingan usaha ${widget.member.activeBusinessName}.',
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Hubungi Pendamping & Pengurus Desa',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.dark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                contact?.address ??
                    'Kantor: Perumahan Wijaya Kusuma, Jl. Melati II Blok C1 No. 44, Karangampel - Indramayu',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.mutedText,
                ),
              ),
              const SizedBox(height: 14),

              ...contactsList.map((c) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c['name']!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            Text(
                              c['person']!,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.mutedText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c['phone']!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin Nomor',
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: AppColors.mutedText,
                        ),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: c['phone']!));
                          TopNotification.info(
                            context,
                            'Nomor ${c['phone']} disalin ke clipboard.',
                          );
                        },
                      ),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final url =
                              'https://wa.me/${c['wa']}?text=${Uri.encodeComponent(c['msg']!)}';
                          final opened = await FileDownloader.openUrl(url);
                          if (!opened && mounted) {
                            Clipboard.setData(ClipboardData(text: c['phone']!));
                            TopNotification.info(
                              context,
                              'Membuka WhatsApp gagal. Nomor ${c['phone']} telah disalin ke clipboard.',
                            );
                          }
                        },
                        icon: const Icon(Icons.chat_rounded, size: 14),
                        label: const Text(
                          'Chat WA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // =========================================================================
  // 7. MODAL PREFERENSI GAYA BAHASA SAHABAT AI
  // =========================================================================
  void _showAiStyleDialog() {
    final styles = [
      'Ramah Khas Indramayu (Sampurasun)',
      'Bahasa Indonesia Formal & Ringkas',
      'Mentor Bisnis UMKM & Keuangan',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Gaya Bahasa Konsultan Sahabat AI',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih karakter komunikasi asisten AI saat konsultasi usaha dan keuangan.',
                  style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                const SizedBox(height: 14),
                ...styles.map((style) {
                  final selected = _aiLanguageStyle == style;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.primary : AppColors.mutedText,
                    ),
                    title: Text(
                      style,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: AppColors.dark,
                      ),
                    ),
                    onTap: () {
                      setState(() => _aiLanguageStyle = style);
                      widget.appState.setAiLanguageStyle(style);
                      Navigator.pop(ctx);
                      _savePreferences(
                        toastMsg:
                            'Preferensi gaya bahasa Sahabat AI diubah ke "' +
                            style +
                            '".',
                      );
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _sectionCardDecoration() {
    return BoxDecoration(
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
    );
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 19),
        ),
      ),
    );
  }

  Widget _buildProfileHeroHeader(MemberProfile member) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            AppColors.secondary,
            Color(0xFFA7E8CE),
            AppColors.background,
          ],
          stops: [0.0, 0.28, 0.56, 0.80, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.appState.isOfficer
                              ? 'Migrant Care • Portal Pengurus'
                              : 'Migrant Care • Portal Anggota',
                          style: iOSTypography.caption1(
                            color: Colors.white.withValues(alpha: 0.88),
                            weight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Profil & Pengaturan',
                          style: iOSTypography.headline(
                            color: Colors.white,
                            weight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeaderIconButton(
                        icon: Icons.qr_code_2_rounded,
                        tooltip: 'Kartu Anggota Digital (e-KTA)',
                        onTap: _showDownloadKtaSheet,
                      ),
                      const SizedBox(width: 8),
                      _buildHeaderIconButton(
                        icon: Icons.sync_rounded,
                        tooltip: 'Sinkronisasi Data',
                        onTap: () async {
                          await widget.appState.refreshAllData();
                          if (mounted) {
                            TopNotification.success(
                              context,
                              'Data profil & simpanan berhasil disinkronkan!',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Floating Crisp KTA Card di atas Transisi Gradasi Emerald -> Canvas
              _buildCleanKtaFront(member, isDownloadPreview: false),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final isPinActive =
        widget.appState.isPinEnabled && widget.appState.hasPinSet;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => widget.appState.refreshAllData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. HERO EMERALD HEADER & FLOATING KARTU ANGGOTA (SELARAS HOME)
              _buildProfileHeroHeader(member),

              // 2. BODY CONTENT
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // QUICK ACTION DOCK (UNDUH e-KTA, QR ANGGOTA, EDIT PROFIL)
                    _buildCardActionRow(),
                    const SizedBox(height: 18),

                    // ===============================================================
                    // RINGKASAN SIMPANAN (MENDUKUNG SENSOR PRIVASI SALDO)
                    // ===============================================================
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Ringkasan Simpanan Anggota',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.dark,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => widget.appState.toggleBalanceSensor(),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                widget.appState.isBalanceSensorActive
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.appState.isBalanceSensorActive
                                    ? 'Tersensor'
                                    : 'Terlihat',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.primaryBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Simpanan',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: AppColors.mutedText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.appState.isBalanceSensorActive
                                    ? 'Rp ••••••••••'
                                    : _formatRupiah(member.totalSimpanan),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Simpanan Sukarela',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: AppColors.mutedText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.appState.isBalanceSensorActive
                                    ? 'Rp ••••••'
                                    : _formatRupiah(member.simpananSukarela),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.dark,
                                ),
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
            const SizedBox(height: 16),

            // ===============================================================
            // 2. DATA ANGGOTA & DOMISILI (DENGAN TOMBOL EDIT CEPAT)
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Data Identitas & Domisili',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                      InkWell(
                        onTap: _showEditProfileSheet,
                        child: const Text(
                          'Ubah Data',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildDataRow(
                    Icons.badge_rounded,
                    'Nomor Induk Kependudukan (NIK)',
                    member.nik,
                  ),
                  _buildDataRow(
                    Icons.phone_rounded,
                    'Nomor WhatsApp / Seluler',
                    member.phone,
                  ),
                  _buildDataRow(
                    Icons.mail_rounded,
                    'Email Terdaftar',
                    member.email,
                  ),
                  _buildDataRow(
                    Icons.location_on_rounded,
                    'Alamat Domisili',
                    member.address,
                  ),
                  _buildDataRow(
                    Icons.storefront_rounded,
                    'Unit Usaha / Pekerjaan',
                    member.activeBusinessName,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===============================================================
            // 3. PENGATURAN NOTIFIKASI & PENGINGAT PINTAR
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.notifications_active_outlined,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Pengaturan Notifikasi & Pengingat',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildSwitchTile(
                    icon: Icons.event_repeat_rounded,
                    title: 'Pengingat Jatuh Tempo Angsuran',
                    subtitle:
                        'Notifikasi otomatis H-3 sebelum tanggal tagihan pinjaman',
                    value: _notifInstallmentReminder,
                    onChanged: (v) {
                      setState(() => _notifInstallmentReminder = v);
                      _savePreferences(
                        toastMsg:
                            v
                                ? 'Pengingat jatuh tempo angsuran diaktifkan.'
                                : 'Pengingat jatuh tempo angsuran dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSwitchTile(
                    icon: Icons.savings_outlined,
                    title: 'Notifikasi Mutasi Simpanan & SHU',
                    subtitle:
                        'Pemberitahuan saat setoran diverifikasi oleh Bendahara',
                    value: _notifSavingsMutation,
                    onChanged: (v) {
                      setState(() => _notifSavingsMutation = v);
                      _savePreferences(
                        toastMsg:
                            v
                                ? 'Notifikasi mutasi simpanan diaktifkan.'
                                : 'Notifikasi mutasi simpanan dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSwitchTile(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Tips & Insight Harian Sahabat AI',
                    subtitle:
                        'Rekomendasi harian manajemen kas warung & usaha desa',
                    value: _notifAiDailyInsight,
                    onChanged: (v) {
                      setState(() => _notifAiDailyInsight = v);
                      _savePreferences(
                        toastMsg:
                            v
                                ? 'Insight harian Sahabat AI diaktifkan.'
                                : 'Insight harian Sahabat AI dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSwitchTile(
                    icon: Icons.campaign_outlined,
                    title: 'Kabar RAT & Kegiatan Koperasi Desa',
                    subtitle:
                        'Info agenda Rapat Anggota Tahunan & pasar murah UMKM',
                    value: _notifCooperativeNews,
                    onChanged: (v) {
                      setState(() => _notifCooperativeNews = v);
                      _savePreferences(
                        toastMsg:
                            v
                                ? 'Notifikasi kegiatan koperasi diaktifkan.'
                                : 'Notifikasi kegiatan koperasi dinonaktifkan.',
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===============================================================
            // KHUSUS PENGURUS: PORTAL MANAJEMEN NOTIFIKASI, BERITA & CMS
            // ===============================================================
            if (widget.appState.isOfficer) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF09A46E), Color(0xFF089664), Color(0xFF31B285)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF09A46E).withValues(alpha: 0.24),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Pusat Manajemen Pengurus',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.amber[400],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      widget.appState.userRole.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Kelola Notifikasi Siaran, Berita & CMS Website Langsung dari HP',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (_) => AdminManagementScreen(
                                    appState: widget.appState,
                                  ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.dashboard_customize_rounded,
                          size: 16,
                        ),
                        label: const Flexible(
                          child: Text(
                            'Portal Manajemen Pengurus',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // ===============================================================
            // 3B. PENAUTAN AKUN SOSIAL (GOOGLE, APPLE ID, FACEBOOK)
            // ===============================================================
            SocialAccountsSettingsCard(appState: widget.appState),
            const SizedBox(height: 16),

            // ===============================================================
            // 4. KEAMANAN AKUN, PIN MASUK APLIKASI & PREFERENSI AI
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.shield_outlined,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Keamanan PIN, Sandi & Asisten AI',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildSettingItem(
                    icon: Icons.shield_outlined,
                    label: 'Keamanan PIN & Biometrik / Face ID',
                    subtitle:
                        isPinActive
                            ? (widget.appState.isBiometricEnabled
                                ? '✓ Aktif (PIN 6-Digit & ${widget.appState.biometricLabel})'
                                : '✓ Aktif (Wajib 6-Digit PIN saat masuk)')
                            : 'Atur 6-Digit PIN & Face ID untuk membuka aplikasi',
                    onTap: _showPinSecuritySheet,
                  ),
                  _buildSettingItem(
                    icon: Icons.lock_reset_rounded,
                    label: 'Ubah Kata Sandi Akun Koperasi',
                    subtitle: 'Perbarui password login keamanan Anda',
                    onTap: _showChangePasswordSheet,
                  ),
                  _buildSwitchTile(
                    icon: Icons.visibility_off_outlined,
                    title: 'Sensor Saldo Saat Buka Aplikasi',
                    subtitle: 'Sembunyikan nominal simpanan di seluruh layar',
                    value: widget.appState.isBalanceSensorActive,
                    onChanged: (v) {
                      setState(() => _privacyHideBalanceDefault = v);
                      widget.appState.toggleBalanceSensor(v);
                      _savePreferences(
                        toastMsg:
                            v
                                ? 'Mode privasi sensor saldo diaktifkan.'
                                : 'Mode privasi sensor saldo dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.smart_toy_outlined,
                    label: 'Gaya Bahasa Konsultan Sahabat AI',
                    subtitle: widget.appState.aiLanguageStyle,
                    onTap: _showAiStyleDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===============================================================
            // 5. LAYANAN & DOKUMEN KOPERASI (SEMUA BERFUNGSI PENUH)
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.folder_special_outlined,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Layanan & Dokumen Resmi',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _buildSettingItem(
                    icon: Icons.receipt_long_rounded,
                    label: 'Laporan Tahunan RAT & Bukti SHU',
                    subtitle:
                        'Lihat rincian & unduh sertifikat bagi hasil SHU (.PNG)',
                    onTap: _showDownloadShuReportSheet,
                  ),
                  _buildSettingItem(
                    icon: Icons.support_agent_rounded,
                    label: 'Hubungi Pendamping Lapangan Desa',
                    subtitle:
                        'Chat WhatsApp langsung ke Sekretaris, Bendahara & Tim Desa',
                    onTap: _showContactSupportSheet,
                  ),
                  _buildSettingItem(
                    icon: Icons.sync_rounded,
                    label: 'Sinkronisasi Data Realtime dengan Server',
                    subtitle: 'Perbarui saldo simpanan, pinjaman & konten CMS',
                    onTap: () async {
                      await widget.appState.refreshAllData();
                      if (context.mounted) {
                        TopNotification.success(
                          context,
                          'Data akun berhasil disinkronkan dengan database server!',
                        );
                      }
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.auto_stories_rounded,
                    label: 'Panduan Fitur Aplikasi (Onboarding)',
                    subtitle: 'Lihat kembali cara penggunaan aplikasi',
                    onTap: () => widget.appState.replayOnboarding(),
                  ),
                  _buildSettingItem(
                    icon: Icons.info_outline_rounded,
                    label: 'Tentang Migrant Care (Versi 1.0.0)',
                    subtitle:
                        'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu',
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Migrant Care Indramayu',
                        applicationVersion: '1.0.0',
                        applicationIcon: Image.asset(
                          'assets/images/logo.png',
                          height: 48,
                          errorBuilder:
                              (_, __, ___) => const Icon(
                                Icons.diversity_3_rounded,
                                size: 40,
                                color: AppColors.primary,
                              ),
                        ),
                        children: const [
                          Text(
                            'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu.\n\nWadah gotong royong ekonomi purna pekerja migran dan keluarga terpercaya berbadan hukum Akta No. 29/2023.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ===============================================================
            // 6. TOMBOL KELUAR AKUN
            // ===============================================================
            OutlinedButton.icon(
              onPressed: () {
                LogoutConfirmationDialog.show(
                  context,
                  subtitle:
                      'Sesi login Anda akan diakhiri. Anda perlu memasukkan kembali akun atau kredensial untuk masuk ke aplikasi.',
                  onConfirm: () {
                    widget.appState.logout();
                    TopNotification.info(
                      context,
                      'Berhasil keluar dari akun.',
                    );
                  },
                );
              },
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFE11D48)),
              label: const Text(
                'Keluar dari Akun Koperasi',
                style: TextStyle(
                  color: Color(0xFFE11D48),
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: Color(0xFFFECDD3), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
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
    );
  }

  // --- Helper Widgets ---
  Widget _buildDataRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.lightText,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String label,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.mutedText,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.lightText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModalField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    int maxLines = 1,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
        ),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          maxLength: maxLength,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            counterText: '',
            prefixIcon: Icon(icon, size: 19, color: AppColors.mutedText),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// CustomPainter untuk menggambar pola guilloche gelombang keamanan pada kartu KTA
class _KtaGuillochePainter extends CustomPainter {
  final Color color;

  const _KtaGuillochePainter({
    this.color = const Color(0x0D09A46E),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;

    final c1 = Offset(size.width * 0.9, size.height * 0.15);
    for (double r = 30; r < 240; r += 20) {
      canvas.drawCircle(c1, r, paint);
    }

    final c2 = Offset(size.width * 0.1, size.height * 0.85);
    for (double r = 20; r < 180; r += 24) {
      canvas.drawCircle(c2, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
