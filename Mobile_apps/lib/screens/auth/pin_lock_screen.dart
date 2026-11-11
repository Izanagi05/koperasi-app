import 'package:flutter/material.dart';
import '../../providers/app_state.dart';

class PinLockScreen extends StatefulWidget {
  final AppState appState;

  const PinLockScreen({
    super.key,
    required this.appState,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> with SingleTickerProviderStateMixin {
  String _enteredPin = '';
  String? _errorMsg;
  bool _isAuthenticatingBiometric = false;
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    if (widget.appState.isBiometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerBiometricAuth();
      });
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _triggerBiometricAuth() async {
    if (_isAuthenticatingBiometric) return;
    setState(() => _isAuthenticatingBiometric = true);
    try {
      final success = await widget.appState.unlockWithBiometrics();
      if (!mounted) return;
      if (!success) {
        // Biometrik gagal atau dibatalkan, pengguna tetap bisa input PIN
      }
    } catch (_) {} finally {
      if (mounted) {
        setState(() => _isAuthenticatingBiometric = false);
      }
    }
  }

  void _onDigitTap(String digit) {
    if (_enteredPin.length >= 6) return;
    setState(() {
      _errorMsg = null;
      _enteredPin += digit;
    });

    if (_enteredPin.length == 6) {
      Future.delayed(const Duration(milliseconds: 140), () {
        if (!mounted) return;
        final ok = widget.appState.verifyAndUnlockPin(_enteredPin);
        if (!ok) {
          _shakeController.forward(from: 0.0);
          setState(() {
            _enteredPin = '';
            _errorMsg = 'PIN salah. Silakan coba kembali.';
          });
        }
      });
    }
  }

  void _onBackspace() {
    if (_enteredPin.isEmpty) return;
    setState(() {
      _errorMsg = null;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.appState.member;
    final isFace = widget.appState.biometricLabel.toLowerCase().contains('wajah') ||
        widget.appState.biometricLabel.toLowerCase().contains('face');

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      body: Stack(
        children: [
          // 1. Ornamen Geometris Pastel di Sudut Kiri & Kanan Atas (Sesuai Referensi Foto)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 140,
            child: CustomPaint(
              painter: _MosaicPatternPainter(),
            ),
          ),

          // 2. Konten Utama Layar PIN
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // --- AREA LOGO, JUDUL, & 6 TITIK PIN ---
                  Column(
                    children: [
                      const SizedBox(height: 32),

                      // Logo Squircle Hijau Gelap Sesuai Referensi Foto
                      Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F4E3A), // Dark Spruce / Emerald Green
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F4E3A).withValues(alpha: 0.22),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'assets/images/logo.png',
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.account_balance_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Judul "Masukkan PIN"
                      const Text(
                        'Masukkan PIN',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Subjudul
                      Text(
                        member != null && member.fullName.isNotEmpty
                            ? 'Selamat datang kembali, ${member.fullName.split(' ').first}'
                            : 'Selamat datang kembali di Koperasi PMI',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // 6 Titik PIN (Garis Tipis Minimalis Sesuai Foto)
                      AnimatedBuilder(
                        animation: _shakeController,
                        builder: (context, child) {
                          final shakeVal = (_shakeController.value * 3.14159 * 4);
                          final offsetX = _shakeController.isAnimating
                              ? (10 * (1 - _shakeController.value) * (shakeVal % 2 == 0 ? 1 : -1))
                              : 0.0;
                          return Transform.translate(
                            offset: Offset(offsetX.toDouble(), 0),
                            child: child,
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(6, (idx) {
                            final isFilled = idx < _enteredPin.length;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              curve: Curves.easeOut,
                              margin: const EdgeInsets.symmetric(horizontal: 6.5),
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isFilled ? const Color(0xFF0F4E3A) : Colors.transparent,
                                border: Border.all(
                                  color: isFilled ? const Color(0xFF0F4E3A) : const Color(0xFFCBD5E1),
                                  width: 1.3,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                      // Pesan Error Jika PIN Salah
                      if (_errorMsg != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFECDD3)),
                          ),
                          child: Text(
                            _errorMsg!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFBE123C),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // --- KEYPAD NUMERIK MINIMALIS TANPA BORDER (SEPERTI DI FOTO) ---
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 310),
                    child: Column(
                      children: [
                        _buildCleanKeyRow(['1', '2', '3']),
                        const SizedBox(height: 22),
                        _buildCleanKeyRow(['4', '5', '6']),
                        const SizedBox(height: 22),
                        _buildCleanKeyRow(['7', '8', '9']),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Kiri Bawah: Tombol Face ID / Biometrik
                            SizedBox(
                              width: 74,
                              height: 58,
                              child: widget.appState.isBiometricEnabled
                                  ? InkResponse(
                                      onTap: _triggerBiometricAuth,
                                      radius: 32,
                                      splashColor: const Color(0xFF0F4E3A).withValues(alpha: 0.1),
                                      highlightColor: Colors.transparent,
                                      child: Center(
                                        child: Icon(
                                          isFace ? Icons.face_unlock_rounded : Icons.fingerprint_rounded,
                                          color: const Color(0xFF0F4E3A),
                                          size: 27,
                                        ),
                                      ),
                                    )
                                  : const SizedBox(),
                            ),

                            // Tengah Bawah: Angka 0
                            _buildCleanKey('0'),

                            // Kanan Bawah: Tombol Panah Kembali (←) Sesuai Foto
                            SizedBox(
                              width: 74,
                              height: 58,
                              child: InkResponse(
                                onTap: _onBackspace,
                                radius: 32,
                                splashColor: Colors.black.withValues(alpha: 0.05),
                                highlightColor: Colors.transparent,
                                child: const Center(
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    color: Color(0xFF1E293B),
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // --- FOOTER: "Lupa PIN?" ---
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextButton(
                      onPressed: () {
                        widget.appState.logout();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF334155),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: const Text(
                        'Lupa PIN?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCleanKeyRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _buildCleanKey(d)).toList(),
    );
  }

  Widget _buildCleanKey(String digit) {
    return SizedBox(
      width: 74,
      height: 58,
      child: InkResponse(
        onTap: () => _onDigitTap(digit),
        radius: 32,
        splashColor: Colors.black.withValues(alpha: 0.05),
        highlightColor: Colors.transparent,
        child: Center(
          child: Text(
            digit,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w400, // Regular weight sesuai referensi NabungNih
              color: Color(0xFF1E293B),
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

/// CustomPainter untuk menggambar pola mozaik geometris pastel di sudut atas layar
class _MosaicPatternPainter extends CustomPainter {
  const _MosaicPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Warna pastel lembut sesuai referensi foto
    const cPaleMint = Color(0xFFB5E4D5);
    const cSoftSage = Color(0xFFC7EADB);
    const cLightTeal = Color(0xFF9DD4C4);
    const cSoftYellow = Color(0xFFFDE68A);
    const cWarmCream = Color(0xFFF4ECE1);
    const cMutedTeal = Color(0xFF88C5B3);

    // --- SUDUT KIRI ATAS ---
    // Kolom 1 (paling kiri)
    paint.color = cPaleMint.withValues(alpha: 0.7);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(0, 8, 30, 36),
        topRight: const Radius.circular(16),
        bottomRight: const Radius.circular(8),
      ),
      paint,
    );

    paint.color = cLightTeal.withValues(alpha: 0.55);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 48, 28, 28), const Radius.circular(8)),
      paint,
    );

    paint.color = cSoftSage.withValues(alpha: 0.5);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(0, 80, 24, 30),
        topRight: const Radius.circular(14),
        bottomRight: const Radius.circular(14),
      ),
      paint,
    );

    // Kolom 2
    paint.color = cWarmCream.withValues(alpha: 0.85);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(34, 4, 30, 26), const Radius.circular(8)),
      paint,
    );

    paint.color = cSoftYellow.withValues(alpha: 0.8);
    canvas.drawCircle(const Offset(48, 46), 13, paint);

    paint.color = cPaleMint.withValues(alpha: 0.6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(33, 64, 28, 26), const Radius.circular(8)),
      paint,
    );

    // Kolom 3
    paint.color = cMutedTeal.withValues(alpha: 0.5);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(68, 8, 26, 26),
        bottomLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
      ),
      paint,
    );

    paint.color = cLightTeal.withValues(alpha: 0.45);
    canvas.drawCircle(const Offset(80, 48), 10, paint);

    // Titik aksen kecil
    paint.color = cSoftYellow.withValues(alpha: 0.65);
    canvas.drawCircle(const Offset(104, 20), 8, paint);

    // --- SUDUT KANAN ATAS ---
    final w = size.width;

    // Kolom paling kanan
    paint.color = cPaleMint.withValues(alpha: 0.7);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w - 30, 8, 30, 36),
        topLeft: const Radius.circular(16),
        bottomLeft: const Radius.circular(8),
      ),
      paint,
    );

    paint.color = cSoftSage.withValues(alpha: 0.6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w - 28, 48, 28, 28), const Radius.circular(8)),
      paint,
    );

    paint.color = cLightTeal.withValues(alpha: 0.5);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w - 24, 80, 24, 30),
        topLeft: const Radius.circular(14),
        bottomLeft: const Radius.circular(14),
      ),
      paint,
    );

    // Kolom 2 kanan
    paint.color = cSoftYellow.withValues(alpha: 0.85);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w - 64, 4, 30, 26), const Radius.circular(8)),
      paint,
    );

    paint.color = cWarmCream.withValues(alpha: 0.85);
    canvas.drawCircle(Offset(w - 48, 46), 13, paint);

    paint.color = cPaleMint.withValues(alpha: 0.65);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w - 62, 64, 28, 26), const Radius.circular(8)),
      paint,
    );

    // Kolom 3 kanan
    paint.color = cMutedTeal.withValues(alpha: 0.5);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w - 94, 8, 26, 26),
        bottomRight: const Radius.circular(14),
        topLeft: const Radius.circular(14),
      ),
      paint,
    );

    paint.color = cSoftYellow.withValues(alpha: 0.7);
    canvas.drawCircle(Offset(w - 80, 48), 10, paint);

    // Titik aksen kecil
    paint.color = cLightTeal.withValues(alpha: 0.55);
    canvas.drawCircle(Offset(w - 104, 20), 8, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
