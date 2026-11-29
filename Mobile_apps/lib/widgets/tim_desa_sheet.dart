import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/member_model.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/file_downloader.dart';
import 'top_notification.dart';

/// Menampilkan modal layanan Tim Desa & Pendamping Lapangan Desa DESBUMI
/// beserta tombol salin nomor dan Chat WhatsApp langsung.
void showTimDesaSupportSheet(
  BuildContext context, {
  required MemberProfile member,
  AppState? appState,
}) {
  final contact = appState?.cmsData?.contact;
  final rawWa = (contact?.whatsapp.trim().isNotEmpty == true)
      ? contact!.whatsapp.trim()
      : ((contact?.phone.trim().isNotEmpty == true)
          ? contact!.phone.trim()
          : '6281323850043');
  var digitsWa = rawWa.replaceAll(RegExp(r'\D'), '');
  if (digitsWa.startsWith('0')) {
    digitsWa = '62${digitsWa.substring(1)}';
  }
  final officeWa = digitsWa.isNotEmpty ? digitsWa : '6281323850043';
  final officePhoneDisplay = (contact?.phone.trim().isNotEmpty == true)
      ? contact!.phone.trim()
      : '+62 813-2385-0043';
  final officeAddress = (contact?.address.trim().isNotEmpty == true)
      ? contact!.address.trim()
      : 'Perumahan Wijaya kusuma, Jl. Melati II Blok C1 No. 44, Karangampel - Indramayu';
  final operatingHours = (contact?.operatingHours.trim().isNotEmpty == true)
      ? contact!.operatingHours.trim()
      : 'Senin - Jumat: 08:30 - 16:00 WIB';

  final contactsList = [
    {
      'name': 'Sekretariat & Verifikasi Anggota',
      'person': 'Nurliawati (Sekretaris)',
      'phone': officePhoneDisplay,
      'wa': officeWa,
      'msg':
          'Sampurasun Ibu Nurliawati, saya ${member.fullName} (${member.memberNumber}) ingin berkonsultasi terkait administrasi keanggotaan koperasi.',
    },
    {
      'name': 'Layanan Simpanan & Angsuran Pinjaman',
      'person': 'Wiwin C (Bendahara)',
      'phone': '+62 812-3456-7892',
      'wa': '6281234567892',
      'msg':
          'Sampurasun Ibu Wiwin, saya ${member.fullName} (${member.memberNumber}) ingin konfirmasi transaksi simpan pinjam koperasi.',
    },
    {
      'name': 'Pendamping Lapangan UMKM Desa Indramayu',
      'person': 'Tim Pemberdayaan Usaha Purna PMI',
      'phone': officePhoneDisplay,
      'wa': officeWa,
      'msg':
          'Sampurasun Pendamping Desa, saya ${member.fullName} ingin konsultasi pendampingan usaha ${member.activeBusinessName}.',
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
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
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
                      'Hubungi Tim Desa & Pengurus',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.mutedText,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            officeAddress,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.dark,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Jam Layanan: $operatingHours',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...contactsList.map((c) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardBorder),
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
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              c['person']!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.mutedText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c['phone']!,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin Nomor',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                        padding: EdgeInsets.zero,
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
                      const SizedBox(width: 4),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final url =
                              'https://wa.me/${c['wa']}?text=${Uri.encodeComponent(c['msg']!)}';
                          final opened = await FileDownloader.openUrl(url);
                          if (!opened && context.mounted) {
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
                          elevation: 0,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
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
        ),
      );
    },
  );
}
