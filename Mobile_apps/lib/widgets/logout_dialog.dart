import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LogoutConfirmationDialog extends StatelessWidget {
  final VoidCallback onConfirm;
  final String? subtitle;

  const LogoutConfirmationDialog({
    super.key,
    required this.onConfirm,
    this.subtitle,
  });

  /// Menampilkan modal konfirmasi keluar akun dengan gaya bersih, tenang,
  /// dan konsisten sesuai pedoman DESIGN.md (tanpa maskot & tanpa dekorasi berlebih).
  static Future<void> show(
    BuildContext context, {
    required VoidCallback onConfirm,
    String? subtitle,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup Dialog Keluar',
      barrierColor: const Color(0xFF17211C).withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, anim1, anim2) {
        return LogoutConfirmationDialog(
          onConfirm: onConfirm,
          subtitle: subtitle,
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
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

  @override
  Widget build(BuildContext context) {
    // Palet warna sesuai DESIGN.md (Neutral System & Financial Status Colors)
    const Color surfaceColor = Color(0xFFFFFFFF);
    const Color secondarySurface = Color(0xFFF7F8F5);
    const Color borderColor = Color(0xFFDCE3DE);
    const Color textPrimary = Color(0xFF17211C);
    const Color textSecondary = Color(0xFF526158);
    const Color textMuted = Color(0xFF7A857F);
    const Color dangerRed = Color(0xFFC84C4C);
    const Color dangerSurface = Color(0xFFFDF3F3);
    const Color dangerBorder = Color(0xFFF3D6D6);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          constraints: const BoxConstraints(maxWidth: 368),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF17211C).withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bagian Konten Utama
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Baris Header: Ikon Fungsional + Tombol Tutup
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: dangerSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: dangerBorder, width: 1),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            size: 20,
                            color: dangerRed,
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Judul Modal
                    Text(
                      'Keluar dari Akun',
                      style: iOSTypography.headline(
                        color: textPrimary,
                        weight: FontWeight.w700,
                      ).copyWith(fontSize: 17, letterSpacing: -0.2),
                    ),

                    const SizedBox(height: 6),

                    // Deskripsi / Subjudul
                    Text(
                      subtitle ??
                          'Sesi aktif Anda pada perangkat ini akan diakhiri. Anda dapat masuk kembali kapan saja menggunakan kredensial atau akun yang telah ditautkan.',
                      style: iOSTypography.subhead(
                        color: textSecondary,
                        weight: FontWeight.w400,
                      ).copyWith(fontSize: 13.5, height: 1.48),
                    ),
                  ],
                ),
              ),

              // Garis Pemisah Halus
              const Divider(height: 1, thickness: 1, color: Color(0xFFEDF1EE)),

              // Area Tombol Aksi (Secondary Surface sesuai DESIGN.md)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: secondarySurface,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(15),
                  ),
                ),
                child: Row(
                  children: [
                    // Tombol Sekunder: Batal
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textPrimary,
                            backgroundColor: surfaceColor,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            side: const BorderSide(
                              color: borderColor,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Batal',
                            style: iOSTypography.callout(
                              color: textPrimary,
                              weight: FontWeight.w600,
                            ).copyWith(fontSize: 13.5),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Tombol Destruktif: Keluar
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onConfirm();
                          },
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: dangerRed,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Keluar Akun',
                            style: iOSTypography.callout(
                              color: Colors.white,
                              weight: FontWeight.w600,
                            ).copyWith(fontSize: 13.5),
                          ),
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
}
