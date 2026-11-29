import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../services/image_picker_helper.dart';
import 'logout_dialog.dart';
import 'top_notification.dart';

/// Membangun pratinjau avatar pengguna yang mendukung `data:image/...` base64,
/// URL HTTP(S), serta fallback inisial nama bila foto kosong/gagal dimuat.
Widget buildOfficerAvatarPreview({
  required String avatarUrl,
  required String fullName,
  double size = 48,
  double borderRadius = 14,
  Color backgroundColor = const Color(0xFF09A46E),
  Color textColor = Colors.white,
  Uint8List? overrideBytes,
}) {
  final trimmed = avatarUrl.trim();
  final initial = fullName.trim().isNotEmpty
      ? fullName.trim()[0].toUpperCase()
      : 'P';

  Widget fallback() => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: TextStyle(
            fontSize: size * 0.38,
            fontWeight: FontWeight.w800,
            color: textColor,
          ),
        ),
      );

  Widget content;
  if (overrideBytes != null) {
    content = Image.memory(
      overrideBytes,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback(),
    );
  } else if (trimmed.startsWith('data:image')) {
    try {
      final commaIdx = trimmed.indexOf(',');
      final payload = commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
      final bytes = base64Decode(payload.replaceAll(RegExp(r'\s+'), ''));
      content = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    } catch (_) {
      content = fallback();
    }
  } else if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    content = Image.network(
      trimmed,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback(),
    );
  } else {
    content = fallback();
  }

  return ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: SizedBox(width: size, height: size, child: content),
  );
}

/// Modal bottom sheet Pengaturan Akun & Profil Pengurus yang selaras dengan
/// `ProfileSettingsModal` pada Website Pengurus (Tab Profil & Kontak + Tab
/// Keamanan & Kata Sandi + Tombol Keluar Sesi).
Future<void> showOfficerProfileSettingsSheet(
  BuildContext context, {
  required AppState appState,
  int initialTab = 0,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _OfficerProfileSettingsSheetBody(
      hostContext: context,
      appState: appState,
      initialTab: initialTab.clamp(0, 1),
    ),
  );
}

class _OfficerProfileSettingsSheetBody extends StatefulWidget {
  final BuildContext hostContext;
  final AppState appState;
  final int initialTab;

  const _OfficerProfileSettingsSheetBody({
    required this.hostContext,
    required this.appState,
    required this.initialTab,
  });

  @override
  State<_OfficerProfileSettingsSheetBody> createState() =>
      _OfficerProfileSettingsSheetBodyState();
}

class _OfficerProfileSettingsSheetBodyState
    extends State<_OfficerProfileSettingsSheetBody> {
  late int _activeTab;

  // Profile Tab Controllers
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _avatarUrlCtrl;

  String _previewAvatarUrl = '';
  Uint8List? _pickedAvatarBytes;
  String? _pickedAvatarDataUri;
  bool _isUrlMode = false;
  bool _isPickingPhoto = false;
  bool _isSavingProfile = false;
  bool _profileSuccess = false;
  String? _profileMessage;

  // Password Tab Controllers
  final TextEditingController _currentPwCtrl = TextEditingController();
  final TextEditingController _newPwCtrl = TextEditingController();
  final TextEditingController _confirmPwCtrl = TextEditingController();
  bool _showCurrentPw = false;
  bool _showNewPw = false;
  bool _showConfirmPw = false;
  bool _isSavingPassword = false;
  bool _passwordSuccess = false;
  String? _passwordMessage;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    final member = widget.appState.member;
    final currentAvatar = member?.avatarUrl ?? '';
    _previewAvatarUrl = currentAvatar;

    _nameCtrl = TextEditingController(text: member?.fullName ?? '');
    _emailCtrl = TextEditingController(text: member?.email ?? '');
    _phoneCtrl = TextEditingController(text: member?.phone ?? '');
    _addressCtrl = TextEditingController(text: member?.address ?? '');
    _avatarUrlCtrl = TextEditingController(
      text: currentAvatar.startsWith('http') ? currentAvatar : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _avatarUrlCtrl.dispose();
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatarImage({required bool fromCamera}) async {
    setState(() {
      _isPickingPhoto = true;
      _profileMessage = null;
    });
    try {
      final result = await ImagePickerHelper.pickImage(
        fromCamera: fromCamera,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (result != null) {
        setState(() {
          _pickedAvatarBytes = result.bytes;
          _pickedAvatarDataUri = result.dataUri;
          _previewAvatarUrl = result.dataUri;
          _isPickingPhoto = false;
        });
      } else {
        setState(() {
          _isPickingPhoto = false;
          if (fromCamera && kIsWeb) {
            _profileSuccess = false;
            _profileMessage =
                'Kamera langsung tidak tersedia via HTTP biasa. Gunakan tombol Pilih Galeri.';
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isPickingPhoto = false;
        _profileSuccess = false;
        _profileMessage = 'Gagal memuat foto profil: $e';
      });
    }
  }

  Future<void> _handleSaveProfile() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _profileSuccess = false;
        _profileMessage = 'Nama lengkap wajib diisi.';
      });
      return;
    }

    setState(() {
      _isSavingProfile = true;
      _profileMessage = null;
    });

    final manualUrl = _isUrlMode ? _avatarUrlCtrl.text.trim() : '';
    final String? avatarPayload = _pickedAvatarDataUri ??
        (manualUrl.isNotEmpty && manualUrl.length <= 2048 ? manualUrl : null);

    final res = await widget.appState.updateMemberProfile(
      name: name,
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      avatarDataUri: avatarPayload,
    );

    if (!mounted) return;
    setState(() {
      _isSavingProfile = false;
      _profileSuccess = res['success'] == true;
      _profileMessage = res['message']?.toString() ??
          (_profileSuccess
              ? 'Profil pengurus berhasil diperbarui.'
              : 'Gagal memperbarui profil.');
      if (_profileSuccess) {
        _previewAvatarUrl =
            widget.appState.member?.avatarUrl.isNotEmpty == true
                ? widget.appState.member!.avatarUrl
                : _previewAvatarUrl;
      }
    });

    if (_profileSuccess && widget.hostContext.mounted) {
      TopNotification.success(
        widget.hostContext,
        'Profil pengurus berhasil diperbarui!',
      );
    }
  }

  ({int score, String label, Color color}) _evaluatePasswordStrength(
    String pass,
  ) {
    if (pass.isEmpty) {
      return (score: 0, label: '', color: const Color(0xFFE2E8F0));
    }
    var score = 0;
    if (pass.length >= 8) score += 1;
    if (pass.length >= 10) score += 1;
    if (RegExp(r'[A-Z]').hasMatch(pass) && RegExp(r'[a-z]').hasMatch(pass)) {
      score += 1;
    }
    if (RegExp(r'[0-9]').hasMatch(pass) ||
        RegExp(r'[^A-Za-z0-9]').hasMatch(pass)) {
      score += 1;
    }

    if (score <= 1) {
      return (score: 1, label: 'Lemah', color: const Color(0xFFF43F5E));
    }
    if (score <= 3) {
      return (score: 2, label: 'Cukup', color: const Color(0xFFF59E0B));
    }
    return (score: 3, label: 'Kuat', color: const Color(0xFF09A46E));
  }

  Future<void> _handleChangePassword() async {
    final currentPw = _currentPwCtrl.text;
    final newPw = _newPwCtrl.text;
    final confirmPw = _confirmPwCtrl.text;

    if (currentPw.isEmpty) {
      setState(() {
        _passwordSuccess = false;
        _passwordMessage = 'Kata sandi saat ini wajib diisi.';
      });
      return;
    }
    if (newPw.length < 8) {
      setState(() {
        _passwordSuccess = false;
        _passwordMessage = 'Kata sandi baru minimal harus 8 karakter.';
      });
      return;
    }
    if (newPw == currentPw) {
      setState(() {
        _passwordSuccess = false;
        _passwordMessage =
            'Kata sandi baru harus berbeda dengan kata sandi saat ini.';
      });
      return;
    }
    if (newPw != confirmPw) {
      setState(() {
        _passwordSuccess = false;
        _passwordMessage = 'Konfirmasi kata sandi baru tidak cocok.';
      });
      return;
    }

    setState(() {
      _isSavingPassword = true;
      _passwordMessage = null;
    });

    final res = await widget.appState.changeAccountPassword(
      currentPassword: currentPw,
      newPassword: newPw,
    );

    if (!mounted) return;
    setState(() {
      _isSavingPassword = false;
      _passwordSuccess = res['success'] == true;
      _passwordMessage = res['message']?.toString() ??
          (_passwordSuccess
              ? 'Kata sandi berhasil diperbarui.'
              : 'Gagal mengganti kata sandi.');
      if (_passwordSuccess) {
        _currentPwCtrl.clear();
        _newPwCtrl.clear();
        _confirmPwCtrl.clear();
      }
    });

    if (_passwordSuccess && widget.hostContext.mounted) {
      TopNotification.success(
        widget.hostContext,
        'Kata sandi akun berhasil diperbarui!',
      );
    }
  }

  void _triggerLogout() {
    final hostCtx = widget.hostContext;
    Navigator.pop(context);
    LogoutConfirmationDialog.show(
      hostCtx,
      subtitle:
          'Sesi kerja kepengurusan Anda akan ditutup. Anda perlu login kembali dengan kredensial pengurus untuk mengakses panel ini.',
      onConfirm: () async {
        await widget.appState.logout();
        if (hostCtx.mounted) {
          TopNotification.info(
            hostCtx,
            'Berhasil keluar dari sesi pengurus.',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final officerName = widget.appState.member?.fullName ?? 'Pengurus Koperasi';
    final officerTitle = widget.appState.officerTitle;
    final skNumber =
        widget.appState.officerData?['skNumber']?.toString() ?? '';

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE3DE),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengaturan Akun & Profil',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Kelola identitas, kontak, dan kata sandi seperti di Website Pengurus',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Summary Pill matching Website ProfileSettingsModal
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF8FAF7), Color(0xFFE8F7F1)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDCE3DE)),
                  ),
                  child: Row(
                    children: [
                      buildOfficerAvatarPreview(
                        avatarUrl: _previewAvatarUrl,
                        fullName: officerName,
                        overrideBytes: _pickedAvatarBytes,
                        size: 46,
                        borderRadius: 12,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              officerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F7F1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF09A46E,
                                      ).withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Text(
                                    officerTitle,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF09A46E),
                                    ),
                                  ),
                                ),
                                if (skNumber.isNotEmpty)
                                  Text(
                                    'SK: $skNumber',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w600,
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
                const SizedBox(height: 12),

                // Segmented Switcher (Profil & Kontak vs Keamanan & Kata Sandi)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSheetTabButton(
                          index: 0,
                          icon: Icons.person_outline_rounded,
                          label: 'Profil & Kontak',
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _buildSheetTabButton(
                          index: 1,
                          icon: Icons.key_rounded,
                          label: 'Keamanan & Sandi',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (_activeTab == 0)
                  _buildProfileFormSection()
                else
                  _buildPasswordFormSection(),

                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 12),

                // Logout button inside Settings Modal (mirrors Website footer)
                SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: (_isSavingProfile || _isSavingPassword)
                        ? null
                        : _triggerLogout,
                    icon: const Icon(Icons.logout_rounded, size: 17),
                    label: const Text(
                      'Keluar Sesi (Logout)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE11D48),
                      side: const BorderSide(color: Color(0xFFFECDD3)),
                      backgroundColor: const Color(0xFFFFF1F2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetTabButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected
                  ? const Color(0xFF09A46E)
                  : const Color(0xFF64748B),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? const Color(0xFF09A46E)
                      : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner({required bool isSuccess, required String message}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isSuccess ? const Color(0xFFE8F7F1) : const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSuccess
              ? const Color(0xFF09A46E).withValues(alpha: 0.3)
              : const Color(0xFFFECDD3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 16,
            color: isSuccess ? const Color(0xFF09A46E) : const Color(0xFFE11D48),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSuccess
                    ? const Color(0xFF065F46)
                    : const Color(0xFFBE123C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileFormSection() {
    final nameForInitial =
        _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : 'P';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_profileMessage != null)
          _buildStatusBanner(
            isSuccess: _profileSuccess,
            message: _profileMessage!,
          ),

        // Avatar Picker Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAF7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE3DE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FOTO PROFIL PENGGUNA',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF526158),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _isPickingPhoto
                      ? Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F7F1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF09A46E),
                            ),
                          ),
                        )
                      : buildOfficerAvatarPreview(
                          avatarUrl: _previewAvatarUrl,
                          fullName: nameForInitial,
                          overrideBytes: _pickedAvatarBytes,
                          size: 56,
                          borderRadius: 14,
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _isPickingPhoto
                              ? null
                              : () => _pickAvatarImage(fromCamera: false),
                          icon: const Icon(Icons.photo_library_outlined, size: 15),
                          label: const Text(
                            'Galeri',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF09A46E),
                            side: const BorderSide(color: Color(0xFF09A46E)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _isPickingPhoto
                              ? null
                              : () => _pickAvatarImage(fromCamera: true),
                          icon: const Icon(Icons.camera_alt_outlined, size: 15),
                          label: const Text(
                            'Kamera',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0284C7),
                            side: const BorderSide(color: Color(0xFF0284C7)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _isUrlMode = !_isUrlMode),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF09A46E),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            _isUrlMode ? 'Tutup URL' : 'Pakai URL',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_isUrlMode) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _avatarUrlCtrl,
                  keyboardType: TextInputType.url,
                  onChanged: (val) {
                    setState(() {
                      _pickedAvatarBytes = null;
                      _pickedAvatarDataUri = null;
                      _previewAvatarUrl = val.trim();
                    });
                  },
                  style: const TextStyle(fontSize: 12.5),
                  decoration: InputDecoration(
                    hintText: 'https://contoh.com/foto-profil.jpg',
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFDCE3DE)),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              const Text(
                'Format disarankan: JPG, PNG, atau WEBP (otomatis dikompres maks. 5 MB).',
                style: TextStyle(fontSize: 10.5, color: Color(0xFF7A857F)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        _buildInputField(
          label: 'Nama Lengkap *',
          controller: _nameCtrl,
          icon: Icons.person_outline_rounded,
          hint: 'Masukkan nama lengkap Anda',
        ),
        const SizedBox(height: 10),
        _buildInputField(
          label: 'Alamat Email',
          controller: _emailCtrl,
          icon: Icons.mail_outline_rounded,
          hint: 'nama@koperasi.id',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 10),
        _buildInputField(
          label: 'Nomor WhatsApp / Telepon',
          controller: _phoneCtrl,
          icon: Icons.phone_outlined,
          hint: '08123456789',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 10),
        _buildInputField(
          label: 'Alamat Domisili',
          controller: _addressCtrl,
          icon: Icons.location_on_outlined,
          hint: 'Alamat lengkap tempat tinggal saat ini...',
          maxLines: 2,
        ),
        const SizedBox(height: 16),

        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _isSavingProfile ? null : _handleSaveProfile,
            icon: _isSavingProfile
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded, size: 18),
            label: Text(
              _isSavingProfile ? 'Menyimpan...' : 'Simpan Perubahan Profil',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF09A46E),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordFormSection() {
    final strength = _evaluatePasswordStrength(_newPwCtrl.text);
    final hasConfirm = _confirmPwCtrl.text.isNotEmpty;
    final matchesConfirm = _newPwCtrl.text == _confirmPwCtrl.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCD34D)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: Color(0xFFB45309)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tips Keamanan: Gunakan minimal 8 karakter dengan kombinasi huruf besar, huruf kecil, dan angka.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF78350F),
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_passwordMessage != null)
          _buildStatusBanner(
            isSuccess: _passwordSuccess,
            message: _passwordMessage!,
          ),

        _buildInputField(
          label: 'Kata Sandi Saat Ini *',
          controller: _currentPwCtrl,
          icon: Icons.lock_outline_rounded,
          hint: 'Masukkan kata sandi lama Anda',
          obscureText: !_showCurrentPw,
          suffixIcon: IconButton(
            icon: Icon(
              _showCurrentPw
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: const Color(0xFF64748B),
            ),
            onPressed: () => setState(() => _showCurrentPw = !_showCurrentPw),
          ),
        ),
        const SizedBox(height: 10),

        _buildInputField(
          label: 'Kata Sandi Baru *',
          controller: _newPwCtrl,
          icon: Icons.vpn_key_outlined,
          hint: 'Minimal 8 karakter',
          obscureText: !_showNewPw,
          onChanged: (_) => setState(() {}),
          suffixIcon: IconButton(
            icon: Icon(
              _showNewPw
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: const Color(0xFF64748B),
            ),
            onPressed: () => setState(() => _showNewPw = !_showNewPw),
          ),
        ),

        if (_newPwCtrl.text.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kekuatan Sandi:',
                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
              Text(
                strength.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: strength.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: List.generate(3, (idx) {
              final active = strength.score >= (idx + 1);
              return Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: idx < 2 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: active ? strength.color : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ],
        const SizedBox(height: 10),

        _buildInputField(
          label: 'Ulangi Kata Sandi Baru *',
          controller: _confirmPwCtrl,
          icon: Icons.lock_reset_rounded,
          hint: 'Ketik ulang kata sandi baru',
          obscureText: !_showConfirmPw,
          onChanged: (_) => setState(() {}),
          suffixIcon: IconButton(
            icon: Icon(
              _showConfirmPw
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: const Color(0xFF64748B),
            ),
            onPressed: () => setState(() => _showConfirmPw = !_showConfirmPw),
          ),
        ),

        if (hasConfirm) ...[
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(
                matchesConfirm
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                size: 13.5,
                color: matchesConfirm
                    ? const Color(0xFF09A46E)
                    : const Color(0xFFE11D48),
              ),
              const SizedBox(width: 5),
              Text(
                matchesConfirm ? 'Kata sandi cocok' : 'Kata sandi belum cocok',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: matchesConfirm
                      ? const Color(0xFF09A46E)
                      : const Color(0xFFE11D48),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),

        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _isSavingPassword || (hasConfirm && !matchesConfirm)
                ? null
                : _handleChangePassword,
            icon: _isSavingPassword
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.key_rounded, size: 18),
            label: Text(
              _isSavingPassword ? 'Memperbarui...' : 'Perbarui Kata Sandi',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF09A46E),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool obscureText = false,
    Widget? suffixIcon,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: obscureText ? 1 : maxLines,
          obscureText: obscureText,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
            prefixIcon: Icon(icon, size: 18, color: const Color(0xFF64748B)),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFDCE3DE)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFDCE3DE)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFF09A46E), width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}
