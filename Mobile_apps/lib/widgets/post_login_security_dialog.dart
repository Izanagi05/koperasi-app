import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import 'top_notification.dart';

class PostLoginSecurityDialog extends StatefulWidget {
  final AppState appState;

  const PostLoginSecurityDialog({
    super.key,
    required this.appState,
  });

  static Future<void> showIfNeeded(BuildContext context, AppState appState) async {
    final hasPrompted = await SessionService.hasBiometricPrompted(
      userKey: appState.userAccountKey,
    );
    if (!hasPrompted && (!appState.hasPinSet || !appState.isPinEnabled)) {
      if (!context.mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PostLoginSecurityDialog(appState: appState),
      );
    }
  }

  @override
  State<PostLoginSecurityDialog> createState() => _PostLoginSecurityDialogState();
}

class _PostLoginSecurityDialogState extends State<PostLoginSecurityDialog> {
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  bool _enableBiometrics = true;
  bool _obscurePin = true;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _enableBiometrics = widget.appState.isBiometricSupported;
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _handleSkip() async {
    await SessionService.setBiometricPrompted(
      true,
      userKey: widget.appState.userAccountKey,
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleSave() async {
    final pin = _pinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (pin.length != 6 || !RegExp(r'^[0-9]{6}$').hasMatch(pin)) {
      setState(() {
        _errorMessage = 'PIN wajib terdiri dari tepat 6 digit angka.';
      });
      return;
    }

    if (pin != confirmPin) {
      setState(() {
        _errorMessage = 'Konfirmasi PIN tidak cocok dengan PIN yang dibuat.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSaving = true;
    });

    try {
      // 1. Simpan PIN Keamanan
      await widget.appState.saveSecurityPin(pin, enable: true);

      // 2. Aktifkan Biometrik / Face ID jika dipilih
      if (_enableBiometrics && widget.appState.isBiometricSupported) {
        await widget.appState.toggleBiometricSecurity(true);
      }

      await SessionService.setBiometricPrompted(
        true,
        userKey: widget.appState.userAccountKey,
      );

      if (mounted) {
        Navigator.of(context).pop();
        TopNotification.success(
          context,
          _enableBiometrics && widget.appState.isBiometricSupported
              ? 'PIN 6-digit & ${widget.appState.biometricLabel} berhasil diaktifkan!'
              : 'PIN Keamanan 6-digit berhasil diaktifkan!',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal menyimpan keamanan: $e';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isFace = widget.appState.biometricLabel.toLowerCase().contains('wajah') ||
        widget.appState.biometricLabel.toLowerCase().contains('face');

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 30,
            offset: Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(26, 16, 26, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Drag Indicator Bar
            Center(
              child: Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Header Visual Squircle Icon (Matching NabungNih / Koperasi PMI Aesthetic)
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F4E3A),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F4E3A).withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    widget.appState.isBiometricSupported
                        ? (isFace ? Icons.face_unlock_rounded : Icons.fingerprint_rounded)
                        : Icons.shield_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Judul & Deskripsi Bersih
            Text(
              widget.appState.isBiometricSupported
                  ? 'Aktivasi Masuk Cepat & ${widget.appState.biometricLabel}'
                  : 'Atur PIN Keamanan 6-Digit',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Akses akun secara instan dan terlindungi saat membuka aplikasi tanpa perlu mengetik kata sandi berulang kali.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.mutedText.withValues(alpha: 0.85),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),

            // Fitur Keunggulan (Clean Pills)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_clock_outlined, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tersimpan aman di chip perangkat Anda (Enclave)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: const Text(
                      'Aman',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Pesan Error jika ada
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFECDD3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Color(0xFFE11D48), size: 17),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFBE123C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Input PIN Baru (Clean Form Style)
            Text(
              'PIN 6-Digit Baru',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.dark.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: _obscurePin,
              maxLength: 6,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 10,
                color: AppColors.dark,
              ),
              decoration: InputDecoration(
                hintText: '••••••',
                hintStyle: TextStyle(
                  letterSpacing: 10,
                  color: AppColors.lightText.withValues(alpha: 0.6),
                ),
                counterText: '',
                prefixIcon: const Icon(Icons.dialpad_rounded, color: AppColors.primary, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePin ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppColors.lightText,
                    size: 19,
                  ),
                  onPressed: () => setState(() => _obscurePin = !_obscurePin),
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Input Konfirmasi PIN
            Text(
              'Konfirmasi PIN 6-Digit',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.dark.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _confirmPinController,
              keyboardType: TextInputType.number,
              obscureText: _obscurePin,
              maxLength: 6,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 10,
                color: AppColors.dark,
              ),
              decoration: InputDecoration(
                hintText: '••••••',
                hintStyle: TextStyle(
                  letterSpacing: 10,
                  color: AppColors.lightText.withValues(alpha: 0.6),
                ),
                counterText: '',
                prefixIcon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.primary, size: 20),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Card Switch Biometrik (Clean iOS Tile)
            if (widget.appState.isBiometricSupported)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFace ? Icons.face_unlock_rounded : Icons.fingerprint_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.appState.biometricLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Cepat',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Buka instan tanpa perlu ketik PIN',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _enableBiometrics,
                      activeColor: AppColors.primary,
                      onChanged: (val) {
                        setState(() {
                          _enableBiometrics = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 22),

            // Tombol Simpan (Clean Emerald Gradient Button)
            Container(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.appState.isBiometricSupported
                                ? (isFace ? Icons.face_unlock_rounded : Icons.fingerprint_rounded)
                                : Icons.check_circle_outline_rounded,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.appState.isBiometricSupported
                                  ? 'Simpan PIN & Biometrik'
                                  : 'Simpan & Aktifkan PIN',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 10),

            // Tombol Nanti Saja / Lewati
            TextButton(
              onPressed: _isSaving ? null : _handleSkip,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.mutedText,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text(
                'Nanti Saja (Bisa diatur melalui menu Profil)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
