import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../providers/app_state.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/file_downloader.dart';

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
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(toastMsg),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 1),
        ),
      );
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
      await Future.delayed(const Duration(milliseconds: 80));
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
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
            Future<void> pickNewAvatar(ImageSource source) async {
              try {
                final XFile? file = await _imagePicker.pickImage(
                  source: source,
                  maxWidth: 600,
                  maxHeight: 600,
                  imageQuality: 85,
                );
                if (file == null) return;
                final bytes = await file.readAsBytes();
                final ext = file.name.split('.').last.toLowerCase();
                final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
                setModalState(() {
                  pickedAvatarBytes = bytes;
                  pickedAvatarDataUri = 'data:$mime;base64,${base64Encode(bytes)}';
                });
              } catch (e) {
                setModalState(() => errorMsg = 'Gagal memuat foto: $e');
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
                              child: pickedAvatarBytes != null
                                  ? Image.memory(
                                      pickedAvatarBytes!,
                                      width: 88,
                                      height: 88,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.network(
                                      member.avatarUrl,
                                      width: 88,
                                      height: 88,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.person_rounded,
                                        size: 44,
                                        color: AppColors.primary,
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: () => pickNewAvatar(ImageSource.gallery),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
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
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: () => pickNewAvatar(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 16),
                          label: const Text('Pilih Galeri', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => pickNewAvatar(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 16),
                          label: const Text('Kamera', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFFBE123C), fontWeight: FontWeight.w600),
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
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (nameCtrl.text.trim().isEmpty) {
                                  setModalState(() => errorMsg = 'Nama lengkap tidak boleh kosong.');
                                  return;
                                }
                                setModalState(() {
                                  isSaving = true;
                                  errorMsg = null;
                                });

                                final res = await widget.appState.updateMemberProfile(
                                  name: nameCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                  email: emailCtrl.text.trim(),
                                  address: addressCtrl.text.trim(),
                                  avatarDataUri: pickedAvatarDataUri,
                                );

                                if (!ctx.mounted) return;
                                if (res['success'] == true) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('✓ Profil anggota berhasil diperbarui ke server!'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                } else {
                                  setModalState(() {
                                    isSaving = false;
                                    errorMsg = res['message'] ?? 'Gagal menyimpan perubahan.';
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Simpan Perubahan Profil', style: TextStyle(fontWeight: FontWeight.w800)),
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
                      style: TextStyle(fontSize: 11.5, color: AppColors.mutedText, height: 1.4),
                    ),
                    const SizedBox(height: 14),

                    // Switch Wajibkan PIN saat Login / Buka Aplikasi
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.phonelink_lock_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Wajibkan PIN Saat Masuk Aplikasi',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.dark),
                                ),
                                Text(
                                  'Tampilkan layar kunci PIN setelah login / buka APK',
                                  style: TextStyle(fontSize: 10, color: AppColors.mutedText),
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
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFFBE123C), fontWeight: FontWeight.w600),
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
                      label: hasExistingPin ? 'PIN 6-Digit Baru' : 'Buat PIN 6-Digit (Angka)',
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
                          if (hasExistingPin && !widget.appState.verifyCurrentPin(currentPinCtrl.text.trim())) {
                            setModalState(() => errorMsg = 'PIN saat ini yang Anda masukkan tidak sesuai.');
                            return;
                          }
                          final newPin = newPinCtrl.text.trim();
                          if (newPin.length != 6 || !RegExp(r'^[0-9]{6}$').hasMatch(newPin)) {
                            setModalState(() => errorMsg = 'PIN wajib terdiri dari tepat 6 digit angka (contoh: 123456).');
                            return;
                          }
                          if (newPin != confirmPinCtrl.text.trim()) {
                            setModalState(() => errorMsg = 'Konfirmasi PIN 6-digit tidak cocok.');
                            return;
                          }

                          await widget.appState.saveSecurityPin(newPin, enable: enableLockOnStart);
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('🔒 PIN Keamanan 6-Digit berhasil disimpan dan diaktifkan!'),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(
                          hasExistingPin ? 'Simpan PIN Baru' : 'Aktifkan PIN Keamanan',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
                        icon: const Icon(Icons.lock_rounded, size: 16, color: AppColors.primary),
                        label: const Text(
                          'Kunci Aplikasi Sekarang (Tes Layar Masuk PIN)',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          side: const BorderSide(color: AppColors.primary, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.dark),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Perbarui kata sandi secara berkala untuk menjaga keamanan akun simpan pinjam Anda.',
                      style: TextStyle(fontSize: 12, color: AppColors.mutedText),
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
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFFBE123C), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],

                    _buildModalField(
                      label: 'Kata Sandi Saat Ini',
                      controller: currentPwCtrl,
                      icon: Icons.lock_outline_rounded,
                      obscureText: obscure1,
                      suffixIcon: IconButton(
                        icon: Icon(obscure1 ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                        onPressed: () => setModalState(() => obscure1 = !obscure1),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildModalField(
                      label: 'Kata Sandi Baru (Min. 6 Karakter)',
                      controller: newPwCtrl,
                      icon: Icons.vpn_key_outlined,
                      obscureText: obscure2,
                      suffixIcon: IconButton(
                        icon: Icon(obscure2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                        onPressed: () => setModalState(() => obscure2 = !obscure2),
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
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (currentPwCtrl.text.isEmpty || newPwCtrl.text.length < 6) {
                                  setModalState(() => errorMsg = 'Kata sandi baru minimal 6 karakter.');
                                  return;
                                }
                                if (newPwCtrl.text != confirmPwCtrl.text) {
                                  setModalState(() => errorMsg = 'Konfirmasi kata sandi baru tidak cocok.');
                                  return;
                                }
                                setModalState(() {
                                  isSubmitting = true;
                                  errorMsg = null;
                                });

                                final res = await widget.appState.changeAccountPassword(
                                  currentPassword: currentPwCtrl.text,
                                  newPassword: newPwCtrl.text,
                                );

                                if (!ctx.mounted) return;
                                if (res['success'] == true) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('🔒 Kata sandi berhasil diperbarui!'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                } else {
                                  setModalState(() {
                                    isSubmitting = false;
                                    errorMsg = res['message'] ?? 'Kata sandi saat ini tidak sesuai.';
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                        ),
                        child: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Perbarui Kata Sandi', style: TextStyle(fontWeight: FontWeight.w800)),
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
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.dark),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Text(
                      'Kartu resmi bukti keanggotaan Koperasi Konsumen Desa Peduli Buruh Migran Indramayu.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 16),

                    // Area yang di-capture menjadi file Gambar PNG Resmi
                    RepaintBoundary(
                      key: ktaBoundaryKey,
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            // SISI DEPAN KTA
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: AppColors.heroGradient,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: const [
                                          Text(
                                            'KARTU TANDA ANGGOTA (e-KTA)',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF6EE7B7),
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'KOPERASI PEDULI BURUH MIGRAN INDRAMAYU',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          Text(
                                            'Badan Hukum Akta Pendirian No. 29 Tahun 2023',
                                            style: TextStyle(fontSize: 8.5, color: Colors.white70),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.qr_code_2_rounded,
                                          size: 36,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: Colors.white24, height: 22),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              member.fullName.toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'NO. ANGGOTA : ${member.memberNumber}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFFFDE68A),
                                                fontFamily: 'monospace',
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'NIK : ${member.nik}',
                                              style: const TextStyle(fontSize: 10, color: Colors.white70),
                                            ),
                                            Text(
                                              'Domisili : ${member.address}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 10, color: Colors.white70),
                                            ),
                                            Text(
                                              'Usaha : ${member.activeBusinessName}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 10, color: Colors.white70),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        member.isVerified
                                            ? 'STATUS: ANGGOTA AKTIF TERVERIFIKASI'
                                            : 'STATUS: CALON ANGGOTA TERDAFTAR',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF6EE7B7),
                                        ),
                                      ),
                                      const Text(
                                        'TTD: Ketua Pengurus',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontStyle: FontStyle.italic,
                                          color: Colors.white70,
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
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: isDownloading
                            ? null
                            : () async {
                                setModalState(() => isDownloading = true);
                                final bytes = await _captureWidgetToPng(ktaBoundaryKey);
                                if (bytes != null) {
                                  final fileName = 'e-KTA_${member.memberNumber.replaceAll('-', '_')}.png';
                                  await FileDownloader.downloadBytes(
                                    bytes: bytes,
                                    fileName: fileName,
                                    mimeType: 'image/png',
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('✓ File $fileName berhasil diunduh ke perangkat Anda!'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                } else {
                                  setModalState(() => isDownloading = false);
                                }
                              },
                        icon: isDownloading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.download_rounded, size: 20),
                        label: Text(
                          isDownloading ? 'Menyiapkan File e-KTA...' : 'Unduh Kartu Anggota Digital (.PNG)',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
  // 5. MODAL UNDUH LAPORAN TAHUNAN RAT & BUKTI SHU (.PNG / DOKUMEN RESMI)
  // =========================================================================
  void _showDownloadShuReportSheet() {
    final member = widget.member;
    final activeLoan = widget.appState.activeLoan;
    final jasaModal = (member.totalSimpanan * 0.055).round();
    final jasaUsaha = activeLoan != null ? (activeLoan.principalAmount * 0.03).round() : (member.totalSimpanan * 0.03).round();
    final totalShu = jasaModal + jasaUsaha;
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
                        const Expanded(
                          child: Text(
                            'Laporan Tahunan RAT & Bukti SHU',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.dark),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Dokumen Resmi yang akan di-capture dan diunduh
                    RepaintBoundary(
                      key: shuBoundaryKey,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.primary, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Kop Dokumen
                            Column(
                              children: const [
                                Text(
                                  'KOPERASI KONSUMEN DESA PEDULI BURUH MIGRAN',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primary,
                                  ),
                                ),
                                Text(
                                  'KABUPATEN INDRAMAYU • AKTA NO. 29 TAHUN 2023',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.mutedText),
                                ),
                                Divider(height: 18, thickness: 1.2, color: AppColors.primary),
                                Text(
                                  'BUKTI PERHITUNGAN SISA HASIL USAHA (SHU) ANGGOTA\nTAHUN BUKU 2026',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.dark),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            _buildDialogRow('Nama Anggota', member.fullName, isBold: true),
                            _buildDialogRow('Nomor Anggota', member.memberNumber),
                            _buildDialogRow('NIK', member.nik),
                            _buildDialogRow('Unit Usaha', member.activeBusinessName),
                            const Divider(height: 18),

                            const Text(
                              'I. RINCIAN MODAL SIMPANAN ANGGOTA',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.primary),
                            ),
                            const SizedBox(height: 6),
                            _buildDialogRow('Simpanan Pokok', _formatRupiah(member.simpananPokok)),
                            _buildDialogRow('Simpanan Wajib', _formatRupiah(member.simpananWajib)),
                            _buildDialogRow('Simpanan Sukarela', _formatRupiah(member.simpananSukarela)),
                            _buildDialogRow('Total Simpanan Aktif', _formatRupiah(member.totalSimpanan), isBold: true),
                            const Divider(height: 18),

                            const Text(
                              'II. PARTISIPASI PINJAMAN & BAGI HASIL SHU',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.primary),
                            ),
                            const SizedBox(height: 6),
                            _buildDialogRow(
                              'Pinjaman Berjalan',
                              activeLoan != null
                                  ? '${activeLoan.loanNumber} (${_formatRupiah(activeLoan.principalAmount)})'
                                  : 'Tidak Ada Pinjaman Aktif',
                            ),
                            _buildDialogRow('SHU Jasa Modal Simpanan (5.5%)', _formatRupiah(jasaModal)),
                            _buildDialogRow('SHU Jasa Transaksi Usaha (3.0%)', _formatRupiah(jasaUsaha)),
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'TOTAL ESTIMASI SHU DITERIMA',
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.primary),
                                  ),
                                  Text(
                                    _formatRupiah(totalShu),
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.primary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text(
                                  'Bendahara:\nHj. Nurul Hidayati, S.E.',
                                  style: TextStyle(fontSize: 9, color: AppColors.mutedText, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Ketua Pengurus:\nDrs. H. Bambang Soedirman, M.M.',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontSize: 9, color: AppColors.mutedText, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: isDownloading
                            ? null
                            : () async {
                                setModalState(() => isDownloading = true);
                                final bytes = await _captureWidgetToPng(shuBoundaryKey);
                                if (bytes != null) {
                                  final fileName = 'Laporan_RAT_SHU_${member.memberNumber.replaceAll('-', '_')}.png';
                                  await FileDownloader.downloadBytes(
                                    bytes: bytes,
                                    fileName: fileName,
                                    mimeType: 'image/png',
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('✓ Dokumen $fileName berhasil diunduh ke perangkat Anda!'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                } else {
                                  setModalState(() => isDownloading = false);
                                }
                              },
                        icon: isDownloading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.download_rounded, size: 20),
                        label: Text(
                          isDownloading ? 'Mengunduh Dokumen SHU...' : 'Unduh Bukti Laporan RAT & SHU (.PNG)',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
        'msg': 'Sampurasun Pak Ahmad Fauzi, saya ${widget.member.fullName} (${widget.member.memberNumber}) ingin berkonsultasi terkait administrasi keanggotaan koperasi.',
      },
      {
        'name': 'Layanan Simpanan & Angsuran Pinjaman',
        'person': 'Hj. Nurul Hidayati, S.E. (Bendahara)',
        'phone': '+62 812-3456-7892',
        'wa': '6281234567892',
        'msg': 'Sampurasun Ibu Bendahara, saya ${widget.member.fullName} (${widget.member.memberNumber}) ingin konfirmasi transaksi simpan pinjam koperasi.',
      },
      {
        'name': 'Pendamping Lapangan UMKM Desa Indramayu',
        'person': 'Tim Pemberdayaan Usaha Purna PMI',
        'phone': '+62 813-2385-0043',
        'wa': officeWa,
        'msg': 'Sampurasun Pendamping Desa, saya ${widget.member.fullName} ingin konsultasi pendampingan usaha ${widget.member.activeBusinessName}.',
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
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.dark),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                contact?.address ?? 'Kantor: Perumahan Wijaya Kusuma, Jl. Melati II Blok C1 No. 44, Karangampel - Indramayu',
                style: const TextStyle(fontSize: 11.5, color: AppColors.mutedText),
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
                        child: const Icon(Icons.support_agent_rounded, color: AppColors.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c['name']!,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.dark),
                            ),
                            Text(
                              c['person']!,
                              style: const TextStyle(fontSize: 10.5, color: AppColors.mutedText),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c['phone']!,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin Nomor',
                        icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.mutedText),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: c['phone']!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Nomor ${c['phone']} disalin ke clipboard.'),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        },
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          final url = 'https://wa.me/${c['wa']}?text=${Uri.encodeComponent(c['msg']!)}';
                          FileDownloader.openUrl(url);
                        },
                        icon: const Icon(Icons.chat_rounded, size: 14),
                        label: const Text('Chat WA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.dark),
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.primary : AppColors.mutedText,
                    ),
                    title: Text(
                      style,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: AppColors.dark,
                      ),
                    ),
                    onTap: () {
                      setState(() => _aiLanguageStyle = style);
                      widget.appState.setAiLanguageStyle(style);
                      Navigator.pop(ctx);
                      _savePreferences(toastMsg: 'Preferensi gaya bahasa Sahabat AI diubah ke "' + style + '".');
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

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final isPinActive = widget.appState.isPinEnabled && widget.appState.hasPinSet;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Profil & Pengaturan Aplikasi'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Ubah Profil',
            icon: const Icon(Icons.edit_note_rounded, color: AppColors.primary),
            onPressed: _showEditProfileSheet,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===============================================================
            // 1. KARTU ANGGOTA HOLOGRAFIK (e-KTA) + TOMBOL EDIT PROFIL & QR
            // ===============================================================
            Container(
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.20),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'KP',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'MIGRANT CARE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                'Kabupaten Indramayu',
                                style: TextStyle(fontSize: 9, color: Colors.white70),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          InkWell(
                            onTap: _showEditProfileSheet,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.edit_rounded, size: 13, color: Colors.white),
                                  SizedBox(width: 4),
                                  Text(
                                    'Edit Profil',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: _showDownloadKtaSheet,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.qr_code_rounded, size: 14, color: Colors.white),
                                  SizedBox(width: 4),
                                  Text(
                                    'e-KTA',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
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
                  const SizedBox(height: 18),

                  Row(
                    children: [
                      GestureDetector(
                        onTap: _showEditProfileSheet,
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white24,
                              child: ClipOval(
                                child: Image.network(
                                  member.avatarUrl,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.person_rounded,
                                    size: 32,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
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
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black26,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                member.category == MemberCategory.pmiPurna
                                    ? 'PURNA PMI INDRAMAYU'
                                    : 'KELUARGA PMI INDRAMAYU',
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF6EE7B7),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              member.fullName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              member.memberNumber,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white70,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.only(top: 10),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Colors.white24, width: 1)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            member.occupation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          member.isVerified ? '✓ Anggota Aktif' : '⏳ Menunggu Verifikasi',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: member.isVerified
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFFFDE68A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===============================================================
            // RINGKASAN SIMPANAN (MENDUKUNG SENSOR PRIVASI SALDO)
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.account_balance_wallet_outlined, size: 16, color: AppColors.primary),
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
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                                widget.appState.isBalanceSensorActive ? 'Tersensor' : 'Terlihat',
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
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.primaryBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Simpanan', style: TextStyle(fontSize: 9.5, color: AppColors.mutedText)),
                              const SizedBox(height: 2),
                              Text(
                                widget.appState.isBalanceSensorActive ? 'Rp ••••••••••' : _formatRupiah(member.totalSimpanan),
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Simpanan Sukarela', style: TextStyle(fontSize: 9.5, color: AppColors.mutedText)),
                              const SizedBox(height: 2),
                              Text(
                                widget.appState.isBalanceSensorActive ? 'Rp ••••••' : _formatRupiah(member.simpananSukarela),
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.dark),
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
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
              ),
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
                  _buildDataRow(Icons.badge_rounded, 'Nomor Induk Kependudukan (NIK)', member.nik),
                  _buildDataRow(Icons.phone_rounded, 'Nomor WhatsApp / Seluler', member.phone),
                  _buildDataRow(Icons.mail_rounded, 'Email Terdaftar', member.email),
                  _buildDataRow(Icons.location_on_rounded, 'Alamat Domisili', member.address),
                  _buildDataRow(Icons.storefront_rounded, 'Unit Usaha / Pekerjaan', member.activeBusinessName),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===============================================================
            // 3. PENGATURAN NOTIFIKASI & PENGINGAT PINTAR
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.notifications_active_outlined, size: 17, color: AppColors.primary),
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
                    subtitle: 'Notifikasi otomatis H-3 sebelum tanggal tagihan pinjaman',
                    value: _notifInstallmentReminder,
                    onChanged: (v) {
                      setState(() => _notifInstallmentReminder = v);
                      _savePreferences(
                        toastMsg: v
                            ? 'Pengingat jatuh tempo angsuran diaktifkan.'
                            : 'Pengingat jatuh tempo angsuran dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSwitchTile(
                    icon: Icons.savings_outlined,
                    title: 'Notifikasi Mutasi Simpanan & SHU',
                    subtitle: 'Pemberitahuan saat setoran diverifikasi oleh Bendahara',
                    value: _notifSavingsMutation,
                    onChanged: (v) {
                      setState(() => _notifSavingsMutation = v);
                      _savePreferences(
                        toastMsg: v
                            ? 'Notifikasi mutasi simpanan diaktifkan.'
                            : 'Notifikasi mutasi simpanan dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSwitchTile(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Tips & Insight Harian Sahabat AI',
                    subtitle: 'Rekomendasi harian manajemen kas warung & usaha desa',
                    value: _notifAiDailyInsight,
                    onChanged: (v) {
                      setState(() => _notifAiDailyInsight = v);
                      _savePreferences(
                        toastMsg: v
                            ? 'Insight harian Sahabat AI diaktifkan.'
                            : 'Insight harian Sahabat AI dinonaktifkan.',
                      );
                    },
                  ),
                  _buildSwitchTile(
                    icon: Icons.campaign_outlined,
                    title: 'Kabar RAT & Kegiatan Koperasi Desa',
                    subtitle: 'Info agenda Rapat Anggota Tahunan & pasar murah UMKM',
                    value: _notifCooperativeNews,
                    onChanged: (v) {
                      setState(() => _notifCooperativeNews = v);
                      _savePreferences(
                        toastMsg: v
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
            // 4. KEAMANAN AKUN, PIN MASUK APLIKASI & PREFERENSI AI
            // ===============================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.shield_outlined, size: 17, color: AppColors.primary),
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
                    icon: Icons.pin_outlined,
                    label: 'Ganti PIN Transaksi & Kunci Masuk APK',
                    subtitle: isPinActive
                        ? '✓ Aktif (Wajib 6-Digit PIN saat masuk aplikasi)'
                        : 'Atur 6-Digit PIN keamanan saat membuka aplikasi',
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
                        toastMsg: v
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
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.folder_special_outlined, size: 17, color: AppColors.primary),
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
                    icon: Icons.download_rounded,
                    label: 'Unduh Kartu Anggota Digital (e-KTA)',
                    subtitle: 'Pratinjau & unduh file kartu anggota resmi (.PNG)',
                    onTap: _showDownloadKtaSheet,
                  ),
                  _buildSettingItem(
                    icon: Icons.receipt_long_rounded,
                    label: 'Laporan Tahunan RAT & Bukti SHU',
                    subtitle: 'Lihat rincian & unduh sertifikat bagi hasil SHU (.PNG)',
                    onTap: _showDownloadShuReportSheet,
                  ),
                  _buildSettingItem(
                    icon: Icons.support_agent_rounded,
                    label: 'Hubungi Pendamping Lapangan Desa',
                    subtitle: 'Chat WhatsApp langsung ke Sekretaris, Bendahara & Tim Desa',
                    onTap: _showContactSupportSheet,
                  ),
                  _buildSettingItem(
                    icon: Icons.sync_rounded,
                    label: 'Sinkronisasi Data Realtime dengan Server',
                    subtitle: 'Perbarui saldo simpanan, pinjaman & konten CMS',
                    onTap: () async {
                      await widget.appState.refreshAllData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✓ Data akun berhasil disinkronkan dengan database server!'),
                            backgroundColor: AppColors.primary,
                          ),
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
                    subtitle: 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu',
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Migrant Care Indramayu',
                        applicationVersion: '1.0.0',
                        applicationIcon: Image.asset(
                          'assets/images/logo.png',
                          height: 48,
                          errorBuilder: (_, __, ___) => const Icon(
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
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    title: const Text(
                      'Keluar dari Akun?',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    content: const Text(
                      'Anda perlu memasukkan kembali username/email dan kata sandi untuk masuk kembali ke aplikasi.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.mutedText),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Batal'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE11D48),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.appState.logout();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Berhasil keluar dari akun.')),
                          );
                        },
                        child: const Text('Ya, Keluar'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFE11D48)),
              label: const Text(
                'Keluar dari Akun Koperasi',
                style: TextStyle(color: Color(0xFFE11D48), fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: Color(0xFFFECDD3), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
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
                Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.lightText)),
                Text(
                  value,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.dark),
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
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.dark),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10, color: AppColors.mutedText),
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
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.dark),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 10, color: AppColors.mutedText),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.lightText),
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
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.dark),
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDialogRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(fontSize: 10.5, color: AppColors.mutedText),
            ),
          ),
          const Text(': ', style: TextStyle(fontSize: 10.5, color: AppColors.mutedText)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
                color: isBold ? AppColors.primary : AppColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
