import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Jenis tantangan CAPTCHA yang tersedia.
enum CaptchaMode {
  visualCode,
  mathChallenge,
}

/// Controller untuk mengelola state verifikasi CAPTCHA secara reaktif dan aman.
class CaptchaController extends ChangeNotifier {
  static const String _safeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final Random _random;
  final TextEditingController inputController = TextEditingController();

  CaptchaMode _mode;
  String _challengeText = '';
  String _expectedAnswer = '';
  int _paintSeed = 1;
  bool _isVerified = false;
  int _failedAttempts = 0;
  String? _errorMessage;
  String? _verificationToken;

  CaptchaController({
    CaptchaMode initialMode = CaptchaMode.visualCode,
    Random? random,
  })  : _mode = initialMode,
        _random = random ?? _createSecureRandom() {
    _generateChallenge();
  }

  static Random _createSecureRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random();
    }
  }

  CaptchaMode get mode => _mode;
  String get challengeText => _challengeText;
  String get expectedAnswer => _expectedAnswer;
  int get paintSeed => _paintSeed;
  bool get isVerified => _isVerified;
  int get failedAttempts => _failedAttempts;
  String? get errorMessage => _errorMessage;
  String? get verificationToken => _verificationToken;

  void _generateChallenge() {
    final previous = _challengeText;
    if (_mode == CaptchaMode.visualCode) {
      String generated = '';
      int guard = 0;
      do {
        generated = List.generate(
          5,
          (_) => _safeAlphabet[_random.nextInt(_safeAlphabet.length)],
        ).join();
        guard++;
      } while (generated == previous && guard < 5);

      _challengeText = generated;
      _expectedAnswer = generated;
    } else {
      final opType = _random.nextInt(3); // 0: +, 1: -, 2: x
      late int a;
      late int b;
      late String op;
      late int answer;

      if (opType == 0) {
        a = 4 + _random.nextInt(16);
        b = 2 + _random.nextInt(14);
        op = '+';
        answer = a + b;
      } else if (opType == 1) {
        a = 12 + _random.nextInt(18);
        b = 2 + _random.nextInt(a - 3);
        op = '-';
        answer = a - b;
      } else {
        a = 2 + _random.nextInt(8);
        b = 2 + _random.nextInt(8);
        op = 'x';
        answer = a * b;
      }

      _challengeText = '$a $op $b = ?';
      _expectedAnswer = '$answer';
    }

    _paintSeed = _random.nextInt(1000000) + 1;
  }

  /// Menghasilkan tantangan CAPTCHA baru dan mereset status terverifikasi.
  void regenerate({bool clearError = true}) {
    _isVerified = false;
    _verificationToken = null;
    if (clearError) {
      _errorMessage = null;
    }
    inputController.clear();
    _generateChallenge();
    notifyListeners();
  }

  /// Mengubah mode antara Kode Visual Alfanumerik dan Soal Hitungan.
  void setMode(CaptchaMode newMode) {
    if (_mode == newMode) return;
    _mode = newMode;
    _failedAttempts = 0;
    regenerate();
  }

  void toggleMode() {
    setMode(
      _mode == CaptchaMode.visualCode
          ? CaptchaMode.mathChallenge
          : CaptchaMode.visualCode,
    );
  }

  /// Menghapus pesan error ketika pengguna mulai mengetik kembali.
  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Memvalidasi jawaban pengguna terhadap tantangan CAPTCHA aktif.
  bool verify([String? customInput]) {
    if (_isVerified) return true;

    final raw = (customInput ?? inputController.text).trim().toUpperCase();
    if (raw.isEmpty) {
      _errorMessage = _mode == CaptchaMode.visualCode
          ? 'Masukkan 5 karakter kode CAPTCHA terlebih dahulu.'
          : 'Masukkan hasil perhitungan di atas terlebih dahulu.';
      notifyListeners();
      return false;
    }

    if (raw == _expectedAnswer.toUpperCase()) {
      _isVerified = true;
      _errorMessage = null;
      _failedAttempts = 0;
      final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase();
      _verificationToken = 'MC-CAP-$ts';
      notifyListeners();
      return true;
    }

    _failedAttempts++;
    inputController.clear();
    if (_failedAttempts >= 3) {
      _failedAttempts = 0;
      _generateChallenge();
      _errorMessage = 'Salah 3 kali berturut-turut. Tantangan baru telah dibuat.';
    } else {
      _errorMessage = 'Jawaban CAPTCHA tidak cocok. Sisa percobaan: ${3 - _failedAttempts}x.';
    }
    notifyListeners();
    return false;
  }

  /// Menyinkronkan status terverifikasi dari tahap verifikasi modal.
  void markVerifiedExternally({String? token}) {
    _isVerified = true;
    _errorMessage = null;
    _failedAttempts = 0;
    final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase();
    _verificationToken = token ?? 'MC-CAP-$ts';
    notifyListeners();
  }

  /// Mereset seluruh state verifikasi ke awal.
  void reset() {
    _failedAttempts = 0;
    regenerate(clearError: true);
  }

  @override
  void dispose() {
    inputController.dispose();
    super.dispose();
  }
}

/// Kartu interaktif Verifikasi Keamanan CAPTCHA (mendukung Kode Visual & Soal Hitungan).
class CaptchaVerificationCard extends StatefulWidget {
  final CaptchaController controller;
  final VoidCallback? onVerified;
  final String title;
  final bool compact;

  const CaptchaVerificationCard({
    super.key,
    required this.controller,
    this.onVerified,
    this.title = 'Verifikasi Keamanan (CAPTCHA)',
    this.compact = false,
  });

  @override
  State<CaptchaVerificationCard> createState() => _CaptchaVerificationCardState();
}

class _CaptchaVerificationCardState extends State<CaptchaVerificationCard> {
  void _handleControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerUpdate);
  }

  @override
  void didUpdateWidget(covariant CaptchaVerificationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerUpdate);
      widget.controller.addListener(_handleControllerUpdate);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    super.dispose();
  }

  void _submitVerification() {
    FocusScope.of(context).unfocus();
    final ok = widget.controller.verify();
    if (ok) {
      widget.onVerified?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isVerified = ctrl.isVerified;
    final isVisual = ctrl.mode == CaptchaMode.visualCode;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        final isNarrow = cardWidth < 330;
        final isUltraNarrow = cardWidth < 280;
        final pad = isUltraNarrow ? 10.0 : (widget.compact || isNarrow ? 12.0 : 16.0);
        final canvasHeight = isUltraNarrow
            ? 52.0
            : (isNarrow ? 58.0 : (widget.compact ? 62.0 : 68.0));

        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: isVerified ? AppColors.primaryLight : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(isNarrow ? 18 : 22),
            border: Border.all(
              color: isVerified
                  ? AppColors.primary
                  : (ctrl.errorMessage != null
                      ? const Color(0xFFFDA4AF)
                      : const Color(0xFFE5E7EB)),
              width: isVerified ? 1.5 : 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Judul & Status Badge (Auto scale & flex)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: isVerified
                          ? AppColors.primary
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      isVerified ? Icons.verified_user_rounded : Icons.security_rounded,
                      size: isNarrow ? 14 : 16,
                      color: isVerified ? Colors.white : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isNarrow ? 11 : 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: isVerified ? AppColors.primary : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isVerified ? 'Terverifikasi ✓' : 'Wajib Diisi',
                        style: TextStyle(
                          fontSize: isNarrow ? 8.5 : 9.5,
                          fontWeight: FontWeight.w800,
                          color: isVerified ? Colors.white : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (isVerified) ...[
                // Tampilan ketika CAPTCHA sudah berhasil diverifikasi (Responsive)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isNarrow ? 10 : 12,
                    vertical: isNarrow ? 8 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Terverifikasi Bukan Robot',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isNarrow ? 11 : 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Sesi aman • ${ctrl.verificationToken ?? 'VALID'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isNarrow ? 9 : 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: ctrl.reset,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.mutedText,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Ulangi',
                          style: TextStyle(fontSize: isNarrow ? 10 : 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Area Gambar Distorsi CAPTCHA + Tombol Refresh & Ganti Mode
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Container(
                        height: canvasHeight,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primaryBorder, width: 1.2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: CustomPaint(
                            painter: _CaptchaCanvasPainter(
                              challengeText: ctrl.challengeText,
                              paintSeed: ctrl.paintSeed,
                              mode: ctrl.mode,
                              compact: widget.compact || isNarrow,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: canvasHeight,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: _buildSmallActionButton(
                              key: const Key('captcha_refresh_button'),
                              icon: Icons.refresh_rounded,
                              tooltip: 'Muat ulang CAPTCHA',
                              onTap: ctrl.regenerate,
                              isNarrow: isNarrow,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: _buildSmallActionButton(
                              key: const Key('captcha_mode_toggle_button'),
                              icon: isVisual
                                  ? Icons.calculate_outlined
                                  : Icons.text_fields_rounded,
                              tooltip: isVisual
                                  ? 'Ganti ke Soal Hitungan'
                                  : 'Ganti ke Kode Visual',
                              onTap: ctrl.toggleMode,
                              isNarrow: isNarrow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),

                Text(
                  isVisual
                      ? 'Ketik 5 karakter kode di atas (tidak peka huruf besar/kecil)'
                      : 'Hitung dan masukkan hasil operasi matematika di atas',
                  style: TextStyle(
                    fontSize: isNarrow ? 9.5 : 10.5,
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),

                // Input Kode + Tombol Verifikasi Responsif
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: isNarrow ? 42 : 46,
                        child: TextField(
                          key: const Key('captcha_input_field'),
                          controller: ctrl.inputController,
                          textCapitalization: isVisual
                              ? TextCapitalization.characters
                              : TextCapitalization.none,
                          keyboardType: isVisual
                              ? TextInputType.text
                              : TextInputType.number,
                          onChanged: (_) => ctrl.clearError(),
                          onSubmitted: (_) => _submitVerification(),
                          style: TextStyle(
                            fontSize: isNarrow ? 12.5 : 13.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: isNarrow ? 0.8 : 1.2,
                            color: AppColors.dark,
                          ),
                          decoration: InputDecoration(
                            hintText: isVisual ? 'Kode 5 digit' : 'Hasil hitung',
                            hintStyle: TextStyle(
                              fontSize: isNarrow ? 11 : 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0,
                              color: AppColors.lightText,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isNarrow ? 10 : 14,
                              vertical: isNarrow ? 10 : 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: isNarrow ? 42 : 46,
                      child: ElevatedButton(
                        key: const Key('captcha_verify_button'),
                        onPressed: _submitVerification,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(horizontal: isNarrow ? 10 : 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_outline_rounded, size: isNarrow ? 14 : 16),
                              const SizedBox(width: 4),
                              Text(
                                'Verifikasi',
                                style: TextStyle(
                                  fontSize: isNarrow ? 11 : 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (ctrl.errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 15,
                          color: Color(0xFFE11D48),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            ctrl.errorMessage!,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFBE123C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSmallActionButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool isNarrow = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: isNarrow ? 34 : 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Icon(icon, size: isNarrow ? 15 : 17, color: AppColors.primary),
        ),
      ),
    );
  }
}

/// Modal Bottom Sheet khusus untuk Tahap Verifikasi Keamanan CAPTCHA sebelum melanjutkan aksi.
class CaptchaVerificationSheet extends StatefulWidget {
  final CaptchaMode initialMode;
  final String title;
  final String subtitle;
  final String confirmLabel;

  const CaptchaVerificationSheet({
    super.key,
    this.initialMode = CaptchaMode.visualCode,
    this.title = 'Tahap Verifikasi Keamanan',
    this.subtitle =
        'Selesaikan verifikasi CAPTCHA berikut untuk memastikan akses dilakukan secara sah.',
    this.confirmLabel = 'Lanjutkan',
  });

  /// Menampilkan modal Tahap Verifikasi CAPTCHA dan mengembalikan `true` jika lolos.
  static Future<bool> show(
    BuildContext context, {
    CaptchaMode initialMode = CaptchaMode.visualCode,
    String title = 'Tahap Verifikasi Keamanan',
    String subtitle =
        'Selesaikan verifikasi CAPTCHA berikut untuk memastikan akses dilakukan secara sah.',
    String confirmLabel = 'Lanjutkan',
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CaptchaVerificationSheet(
        initialMode: initialMode,
        title: title,
        subtitle: subtitle,
        confirmLabel: confirmLabel,
      ),
    );
    return result == true;
  }

  @override
  State<CaptchaVerificationSheet> createState() =>
      _CaptchaVerificationSheetState();
}

class _CaptchaVerificationSheetState extends State<CaptchaVerificationSheet> {
  late final CaptchaController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CaptchaController(initialMode: widget.initialMode);
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _handleContinue() {
    if (_controller.isVerified || _controller.verify()) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;
        final horizontalPadding = isNarrow ? 16.0 : 22.0;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            14,
            horizontalPadding,
            24 + bottomInset,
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
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    width: isNarrow ? 48 : 56,
                    height: isNarrow ? 48 : 56,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryBorder, width: 1.5),
                    ),
                    child: Icon(
                      Icons.shield_outlined,
                      color: AppColors.primary,
                      size: isNarrow ? 24 : 28,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isNarrow ? 15.5 : 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isNarrow ? 11 : 12,
                    color: AppColors.mutedText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                CaptchaVerificationCard(
                  controller: _controller,
                  title: 'Tantangan Keamanan CAPTCHA',
                  compact: isNarrow,
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            foregroundColor: AppColors.dark,
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Batal',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          key: const Key('captcha_sheet_continue_button'),
                          onPressed: _handleContinue,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.confirmLabel,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// CustomPainter untuk merender teks CAPTCHA beserta garis pengacau dan titik noise.
class _CaptchaCanvasPainter extends CustomPainter {
  final String challengeText;
  final int paintSeed;
  final CaptchaMode mode;
  final bool compact;

  static const List<Color> _inkPalette = [
    Color(0xFF065F46),
    Color(0xFF0F172A),
    Color(0xFF0369A1),
    Color(0xFF047857),
    Color(0xFF1E293B),
    Color(0xFF92400E),
  ];

  const _CaptchaCanvasPainter({
    required this.challengeText,
    required this.paintSeed,
    required this.mode,
    required this.compact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(paintSeed);

    // 1. Gradien latar belakang keamanan
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFF0FDF4), Color(0xFFF8FAFC), Color(0xFFECFDF5)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Pola garis grid halus
    final gridPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width + size.height; x += 16) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.5, size.height),
        gridPaint,
      );
    }

    // 3. Garis lengkung pengacau (Bezier interference lines)
    for (int i = 0; i < 4; i++) {
      final linePaint = Paint()
        ..color = _inkPalette[i % _inkPalette.length].withValues(alpha: 0.22)
        ..strokeWidth = 1.2 + rng.nextDouble() * 1.1
        ..style = PaintingStyle.stroke;

      final path = Path()
        ..moveTo(0, rng.nextDouble() * size.height)
        ..cubicTo(
          size.width * 0.3,
          rng.nextDouble() * size.height,
          size.width * 0.68,
          rng.nextDouble() * size.height,
          size.width,
          rng.nextDouble() * size.height,
        );
      canvas.drawPath(path, linePaint);
    }

    // 4. Titik noise acak
    for (int i = 0; i < 32; i++) {
      final dotPaint = Paint()
        ..color = _inkPalette[i % _inkPalette.length].withValues(alpha: 0.28);
      canvas.drawCircle(
        Offset(
          rng.nextDouble() * size.width,
          rng.nextDouble() * size.height,
        ),
        0.9 + rng.nextDouble() * 1.4,
        dotPaint,
      );
    }

    // 5. Merender karakter atau token tantangan dengan rotasi & pergeseran posisi
    final tokens = mode == CaptchaMode.visualCode
        ? challengeText.split('')
        : challengeText.split(' ');
    if (tokens.isEmpty) return;

    final horizontalPad = size.width < 180 ? 8.0 : 12.0;
    final usableWidth = max(40.0, size.width - horizontalPad * 2);
    final slotWidth = usableWidth / tokens.length;
    final baseFontSize = mode == CaptchaMode.visualCode
        ? (compact ? 20.0 : 23.0)
        : (compact ? 16.5 : 18.5);
    final maxFontSizeByWidth = slotWidth * (mode == CaptchaMode.visualCode ? 1.05 : 0.85);
    final maxFontSizeByHeight = size.height * 0.46;
    final fontSize = [baseFontSize, maxFontSizeByWidth, maxFontSizeByHeight].reduce(min);

    for (int i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final color = _inkPalette[(i + rng.nextInt(3)) % _inkPalette.length];

      final tp = TextPainter(
        text: TextSpan(
          text: token,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final cx = horizontalPad + slotWidth * (i + 0.5);
      final maxJitterY = max(1.5, (size.height - tp.height) * 0.28);
      final cy = (size.height / 2) + (rng.nextDouble() * 2 - 1) * maxJitterY;
      final maxAngle = mode == CaptchaMode.visualCode ? 0.22 : 0.10;
      final angle = (rng.nextDouble() * 2 - 1) * maxAngle;

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(angle);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // 6. Satu garis tipis tambahan di atas teks sebagai penghalang OCR
    final overlayPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.30)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final overPath = Path()
      ..moveTo(8, size.height * (0.3 + rng.nextDouble() * 0.4))
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * (0.2 + rng.nextDouble() * 0.6),
        size.width - 8,
        size.height * (0.3 + rng.nextDouble() * 0.4),
      );
    canvas.drawPath(overPath, overlayPaint);
  }

  @override
  bool shouldRepaint(covariant _CaptchaCanvasPainter oldDelegate) {
    return oldDelegate.challengeText != challengeText ||
        oldDelegate.paintSeed != paintSeed ||
        oldDelegate.mode != mode ||
        oldDelegate.compact != compact;
  }
}
