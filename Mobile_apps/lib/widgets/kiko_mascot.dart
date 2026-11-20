import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 4 State Finansial Maskot "Kiko" — Asisten Cerdas Finansial Koperasi PMI Purna Indramayu
enum KikoState {
  /// State 1: Keuangan Prima (Kas Usaha Sehat, Simpanan Aktif, Tidak Ada Tunggakan)
  happy,

  /// State 2: Pengingat Angsuran (Mendekati Tanggal Jatuh Tempo Cicilan Modal Usaha)
  reminder,

  /// State 3: Sahabat AI Mode (Konsultan Bisnis UMKM, Analisis Kredit & Scan Struk)
  aiConsultant,

  /// State 4: Transaksi Berhasil (Setoran Simpanan / Pembayaran Angsuran Terverifikasi)
  celebrate,
}

class KikoMascotAvatar extends StatelessWidget {
  final KikoState state;
  final double size;
  final VoidCallback? onTap;
  final bool showBadgeDot;
  final Color? backgroundColor;
  final double borderRadius;

  const KikoMascotAvatar({
    super.key,
    this.state = KikoState.happy,
    this.size = 46,
    this.onTap,
    this.showBadgeDot = false,
    this.backgroundColor,
    this.borderRadius = 16,
  });

  String get _assetPath => 'assets/images/sahabat_ai_orb.jpg';

  List<Color> get _ringGradient {
    switch (state) {
      case KikoState.reminder:
        return const [Color(0xFFFB7185), Color(0xFFE11D48)];
      case KikoState.celebrate:
        return const [Color(0xFFFBBF24), Color(0xFF059669)];
      case KikoState.aiConsultant:
        return const [Color(0xFF10B981), Color(0xFF0EA5E9)];
      case KikoState.happy:
        return const [Color(0xFF34D399), Color(0xFF059669)];
    }
  }

  IconData? get _cornerIcon {
    switch (state) {
      case KikoState.reminder:
        return Icons.notifications_active_rounded;
      case KikoState.celebrate:
        return Icons.verified_rounded;
      case KikoState.aiConsultant:
        return Icons.auto_awesome_rounded;
      case KikoState.happy:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ringColors = _ringGradient;
    final showCornerIcon = size >= 34 && _cornerIcon != null;

    final avatarContent = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size >= 36 ? 2.0 : 1.2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: ringColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: ringColors.first.withValues(alpha: 0.28),
            blurRadius: size >= 40 ? 12 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((borderRadius - 2).clamp(2, 100).toDouble()),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              _assetPath,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: ringColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: size * 0.52,
                    color: Colors.white,
                  ),
                );
              },
            ),
            if (showCornerIcon)
              Positioned(
                bottom: 2,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: ringColors),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.3),
                  ),
                  child: Icon(
                    _cornerIcon,
                    size: (size * 0.22).clamp(8.0, 14.0),
                    color: Colors.white,
                  ),
                ),
              ),
            if (showBadgeDot)
              Positioned(
                top: 3,
                right: 3,
                child: Container(
                  width: size * 0.22,
                  height: size * 0.22,
                  decoration: BoxDecoration(
                    color: state == KikoState.reminder
                        ? const Color(0xFFE11D48)
                        : const Color(0xFF10B981),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (onTap == null) return avatarContent;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: avatarContent,
    );
  }
}

/// Custom 3D Vector Painter: Kiko Smart Tech Companion
/// Karakter bulat imut putih dengan rompi hijau mini, saku buku kas, dan earpiece AI
class KikoFintechPainter extends CustomPainter {
  final KikoState state;

  KikoFintechPainter({required this.state});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.50;
    final r = size.width * 0.38;

    // 1. Soft Ambient Tech Glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (state == KikoState.reminder
                  ? const Color(0xFFFB7185)
                  : const Color(0xFF31B285))
              .withValues(alpha: 0.20),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.4));
    canvas.drawCircle(Offset(cx, cy), r * 1.4, glowPaint);

    // 2. AI Tech Earpiece (Kanan & Kiri kepala)
    final earpiecePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF31B285), Color(0xFF09A46E)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final earpieceLight = Paint()..color = const Color(0xFF38BDF8);

    // Left earpiece
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx - r * 0.95, cy - r * 0.15),
          width: r * 0.28,
          height: r * 0.44,
        ),
        Radius.circular(r * 0.14),
      ),
      earpiecePaint,
    );
    canvas.drawCircle(
      Offset(cx - r * 0.95, cy - r * 0.15),
      r * 0.08,
      earpieceLight,
    );

    // Right earpiece
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + r * 0.95, cy - r * 0.15),
          width: r * 0.28,
          height: r * 0.44,
        ),
        Radius.circular(r * 0.14),
      ),
      earpiecePaint,
    );
    canvas.drawCircle(
      Offset(cx + r * 0.95, cy - r * 0.15),
      r * 0.08,
      earpieceLight,
    );

    // 3. Cute Round Chubby Head & Body (White Ceramic Spherical Shading)
    final bodyRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.40),
        radius: 0.95,
        colors: [
          Colors.white,
          Color(0xFFF0FDF4),
          Color(0xFFDCFCE7),
        ],
      ).createShader(bodyRect);
    canvas.drawCircle(Offset(cx, cy), r, bodyPaint);

    // Subtle edge shadow
    final edgePaint = Paint()
      ..color = const Color(0xFF09A46E).withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(cx, cy), r, edgePaint);

    // 4. Emerald Green Mini Vest (Rompi Koperasi di Badan Bagian Bawah)
    final vestPath = Path();
    final vestTop = cy + r * 0.35;
    vestPath.moveTo(cx - r * 0.75, vestTop);
    vestPath.quadraticBezierTo(cx, vestTop + r * 0.10, cx + r * 0.75, vestTop);
    vestPath.arcToPoint(
      Offset(cx - r * 0.75, vestTop),
      radius: Radius.circular(r),
      clockwise: false,
    );

    final vestPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF09A46E), Color(0xFF067A51)],
      ).createShader(Rect.fromLTWH(0, vestTop, size.width, size.height - vestTop));
    canvas.drawPath(vestPath, vestPaint);

    // Mini Ledger Pocket with Gold Touch
    final pocketRect = Rect.fromCenter(
      center: Offset(cx + r * 0.30, cy + r * 0.65),
      width: r * 0.28,
      height: r * 0.22,
    );
    final pocketPaint = Paint()..color = const Color(0xFF065F46);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pocketRect, Radius.circular(r * 0.05)),
      pocketPaint,
    );

    // Small cashbook paper sticking out
    final cashbookPaint = Paint()..color = const Color(0xFFF59E0B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + r * 0.30, cy + r * 0.54),
          width: r * 0.20,
          height: r * 0.08,
        ),
        Radius.circular(r * 0.03),
      ),
      cashbookPaint,
    );

    // 5. Rosy Cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFB7185).withValues(alpha: 0.30);
    canvas.drawCircle(
      Offset(cx - r * 0.44, cy + r * 0.12),
      r * 0.14,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(cx + r * 0.44, cy + r * 0.12),
      r * 0.14,
      cheekPaint,
    );

    // 6. Expressive Big Friendly Eyes
    final eyePaint = Paint()..color = const Color(0xFF064E3B);
    final eyeRadius = r * 0.14;
    final leftEye = Offset(cx - r * 0.30, cy - r * 0.05);
    final rightEye = Offset(cx + r * 0.30, cy - r * 0.05);

    canvas.drawCircle(leftEye, eyeRadius, eyePaint);
    canvas.drawCircle(rightEye, eyeRadius, eyePaint);

    // Eye catchlights (Twin sparkles for smart, lively expression)
    final shineBig = Paint()..color = Colors.white;
    canvas.drawCircle(
      leftEye.translate(-eyeRadius * 0.32, -eyeRadius * 0.32),
      eyeRadius * 0.42,
      shineBig,
    );
    canvas.drawCircle(
      rightEye.translate(-eyeRadius * 0.32, -eyeRadius * 0.32),
      eyeRadius * 0.42,
      shineBig,
    );
    canvas.drawCircle(
      leftEye.translate(eyeRadius * 0.28, eyeRadius * 0.28),
      eyeRadius * 0.20,
      shineBig,
    );
    canvas.drawCircle(
      rightEye.translate(eyeRadius * 0.28, eyeRadius * 0.28),
      eyeRadius * 0.20,
      shineBig,
    );

    // 7. Mouth Expression based on State
    final mouthPaint = Paint()
      ..color = const Color(0xFF064E3B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, size.width * 0.04)
      ..strokeCap = StrokeCap.round;

    if (state == KikoState.reminder) {
      // Polite attentive O mouth
      canvas.drawCircle(
        Offset(cx, cy + r * 0.18),
        r * 0.09,
        mouthPaint,
      );
    } else {
      // Warm confident smile
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, cy + r * 0.14),
          width: r * 0.38,
          height: r * 0.24,
        ),
        0.15,
        math.pi - 0.3,
        false,
        mouthPaint,
      );
    }

    // 8. Holographic AR Glasses for AI Consultant State
    if (state == KikoState.aiConsultant) {
      final glassesBorder = Paint()
        ..color = const Color(0xFF09A46E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, size.width * 0.035);

      final glassFill = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.22);

      final leftLens = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: leftEye,
          width: r * 0.54,
          height: r * 0.42,
        ),
        Radius.circular(r * 0.12),
      );
      final rightLens = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: rightEye,
          width: r * 0.54,
          height: r * 0.42,
        ),
        Radius.circular(r * 0.12),
      );

      canvas.drawRRect(leftLens, glassFill);
      canvas.drawRRect(rightLens, glassFill);
      canvas.drawRRect(leftLens, glassesBorder);
      canvas.drawRRect(rightLens, glassesBorder);

      // Glasses bridge
      canvas.drawLine(
        Offset(cx - r * 0.05, leftEye.dy),
        Offset(cx + r * 0.05, rightEye.dy),
        glassesBorder,
      );
    }
  }

  @override
  bool shouldRepaint(covariant KikoFintechPainter oldDelegate) =>
      oldDelegate.state != state;
}

/// Menampilkan Interactive Bottom Sheet "Kiko — Asisten Cerdas Finansial Koperasi"
void showKikoMascotSheet(
  BuildContext context, {
  KikoState initialState = KikoState.happy,
  String memberName = 'Anggota',
  bool hasDueInstallment = false,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _KikoMascotSheetContent(
      initialState: hasDueInstallment ? KikoState.reminder : initialState,
      memberName: memberName,
      hasDueInstallment: hasDueInstallment,
    ),
  );
}

class _KikoMascotSheetContent extends StatefulWidget {
  final KikoState initialState;
  final String memberName;
  final bool hasDueInstallment;

  const _KikoMascotSheetContent({
    required this.initialState,
    required this.memberName,
    required this.hasDueInstallment,
  });

  @override
  State<_KikoMascotSheetContent> createState() =>
      _KikoMascotSheetContentState();
}

class _KikoMascotSheetContentState extends State<_KikoMascotSheetContent> {
  late KikoState _selectedState;

  @override
  void initState() {
    super.initState();
    _selectedState = widget.initialState;
  }

  Map<String, String> _getStateDetails(KikoState state) {
    switch (state) {
      case KikoState.happy:
        return {
          'badge': 'STATE 1 — KEUANGAN PRIMA (SEHAT)',
          'title': 'Kiko Mode Finansial Prima',
          'desc':
              'Menandakan kas usaha anggota berjalan lancar, simpanan aktif bertambah, dan tidak ada tagihan tertunggak. Skor reputasi kredit koperasi terjaga sempurna.',
          'quote':
              '"Sampurasun ${widget.memberName}! Kas usaha Anda sehat dan simpanan bertumbuh rapi. Pertahankan kemandirian finansial ini!"',
        };
      case KikoState.reminder:
        return {
          'badge': 'STATE 2 — PENGINGAT JATUH TEMPO',
          'title': 'Kiko Pengingat Angsuran Ramah',
          'desc':
              'Muncul saat ada jadwal pembayaran angsuran modal usaha yang mendekati tanggal jatuh tempo. Membantu anggota menjaga ketepatan waktu agar riwayat kredit tetap bintang 5.',
          'quote':
              '"Halo ${widget.memberName}, ada angsuran modal usaha yang mendekati jatuh tempo. Yuk sisihkan sebagian laba harian agar usaha makin berkah!"',
        };
      case KikoState.aiConsultant:
        return {
          'badge': 'STATE 3 — SAHABAT AI KONSULTAN',
          'title': 'Kiko Konsultan Cerdas UMKM',
          'desc':
              'Siaga dengan kacamata cerdas AR untuk mendampingi perhitungan modal usaha, analisis kelayakan pinjaman, scan struk bukti bayar (OCR), dan pencatatan kas warung harian 24 jam.',
          'quote':
              '"Mau cek estimasi laba dagang, hitung harga pokok, atau cek sisa pokok pinjaman? Tanyakan ke Kiko kapan saja di menu Sahabat AI!"',
        };
      case KikoState.celebrate:
        return {
          'badge': 'STATE 4 — TRANSAKSI SUKSES & TERVERIFIKASI',
          'title': 'Kiko Selebrasi Transaksi Sukses',
          'desc':
              'Menyambut hangat setiap setoran simpanan sukarela dan pembayaran cicilan yang berhasil diverifikasi otomatis oleh sistem. Modal gotong royong koperasi semakin kuat.',
          'quote':
              '"Hebat! Transaksi setoran Anda sudah terverifikasi resmi oleh sistem koperasi. Langkah nyata menuju purna PMI berdaya dan mandiri!"',
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _getStateDetails(_selectedState);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KIKO • Asisten Finansial',
                          style: iOSTypography.title3(
                            color: AppColors.dark,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pendamping Cerdas Usaha & Koperasi PMI Indramayu',
                          style: iOSTypography.caption1(
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.mutedText),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Main Mascot Spotlight Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _selectedState == KikoState.reminder
                        ? [const Color(0xFFFFF1F2), const Color(0xFFFFE4E6)]
                        : [AppColors.primaryLight, const Color(0xFFECFDF5)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _selectedState == KikoState.reminder
                        ? const Color(0xFFFECDD3)
                        : AppColors.primaryBorder,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        info['badge']!,
                        style: iOSTypography.caption2(
                          color: _selectedState == KikoState.reminder
                              ? const Color(0xFFE11D48)
                              : AppColors.primary,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    KikoMascotAvatar(
                      state: _selectedState,
                      size: 110,
                      borderRadius: 32,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      info['title']!,
                      textAlign: TextAlign.center,
                      style: iOSTypography.headline(
                        color: AppColors.dark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      info['quote']!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      info['desc']!,
                      textAlign: TextAlign.center,
                      style: iOSTypography.footnote(
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // State Switcher (4 Financial States)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MODE CERDAS SAHABAT AI:',
                  style: iOSTypography.caption2(
                    color: AppColors.mutedText,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildStateOption(
                    KikoState.happy,
                    'Prima',
                    'Kas Sehat',
                  ),
                  const SizedBox(width: 8),
                  _buildStateOption(
                    KikoState.reminder,
                    'Tagihan',
                    'Jatuh Tempo',
                  ),
                  const SizedBox(width: 8),
                  _buildStateOption(
                    KikoState.aiConsultant,
                    'Sahabat AI',
                    'Konsultan',
                  ),
                  const SizedBox(width: 8),
                  _buildStateOption(
                    KikoState.celebrate,
                    'Sukses',
                    'Terverifikasi',
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Smart Capability Summary Card (Tanpa foto maskot lama)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF059669), Color(0xFF0EA5E9)],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sahabat AI • Asisten Cerdas Koperasi',
                            style: iOSTypography.caption1(
                              color: AppColors.dark,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Membantu simulasi modal usaha, memantau jadwal angsuran, pencatatan kas warung, serta panduan aturan Koperasi PMI Indramayu secara cepat.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mutedText,
                        height: 1.45,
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

  Widget _buildStateOption(KikoState state, String label, String sub) {
    final isSelected = _selectedState == state;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedState = state),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryLight : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : const Color(0xFFE5E7EB),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              KikoMascotAvatar(
                state: state,
                size: 38,
                borderRadius: 12,
                backgroundColor: Colors.white,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? AppColors.primary : AppColors.dark,
                ),
              ),
              Text(
                sub,
                style: const TextStyle(
                  fontSize: 9,
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
