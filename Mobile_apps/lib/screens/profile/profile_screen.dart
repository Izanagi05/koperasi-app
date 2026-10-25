import 'package:flutter/material.dart';
import '../../models/member_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final MemberProfile member;
  final AppState appState;

  const ProfileScreen({
    super.key,
    required this.member,
    required this.appState,
  });

  void _showQrDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'QR Digital Anggota',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Tunjukkan QR ini saat presensi Rapat Anggota Tahunan (RAT) atau verifikasi pengurus.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppColors.mutedText),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.primaryBorder, width: 2),
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 150,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                member.memberNumber,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                ),
              ),
              Text(
                member.fullName,
                style: const TextStyle(fontSize: 11, color: AppColors.dark),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Profil & Keanggotaan'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Holographic Member Card
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF075D20),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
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
                                  fontSize: 12),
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
                                style: TextStyle(
                                    fontSize: 9, color: Colors.white70),
                              ),
                            ],
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => _showQrDialog(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.qr_code_rounded,
                                  size: 14, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'QR KTA',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  Row(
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
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black26,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                member.category == MemberCategory.pmiPurna
                                    ? 'PURNA PMI TERVERIFIKASI'
                                    : 'KELUARGA PMI',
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
                      border:
                          Border(top: BorderSide(color: Colors.white24, width: 1)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(member.countryOrigin,
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                        const Text('✓ Anggota Aktif',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF6EE7B7))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Data Anggota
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
                  const Text(
                    'Data Anggota & Domisili',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: AppColors.dark),
                  ),
                  const SizedBox(height: 12),
                  _buildDataRow(Icons.badge_rounded, 'Nomor Induk Kependudukan (NIK)', member.nik),
                  _buildDataRow(Icons.phone_rounded, 'Nomor WhatsApp / Seluler', member.phone),
                  _buildDataRow(Icons.mail_rounded, 'Email Terdaftar', member.email),
                  _buildDataRow(Icons.location_on_rounded, 'Alamat Domisili', '${member.address}, ${member.subdistrict}'),
                  _buildDataRow(Icons.storefront_rounded, 'Unit Usaha Produktif', member.activeBusinessName),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Dokumen & Pengaturan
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
                  const Text(
                    'Layanan & Dokumen',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: AppColors.dark),
                  ),
                  const SizedBox(height: 6),
                  _buildSettingItem(
                    icon: Icons.download_rounded,
                    label: 'Unduh Kartu Anggota Digital (PDF)',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Mengunduh e-KTA Koperasi Digital...')),
                      );
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.receipt_long_rounded,
                    label: 'Laporan Tahunan & Bukti SHU',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Membuka Buku Laporan RAT & SHU Koperasi Desa...')),
                      );
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.support_agent_rounded,
                    label: 'Hubungi Pendamping Lapangan Desa',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Kontak Pendamping Desa Pasekan: Pak Wawan (0812-3456-7890)')),
                      );
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.lock_outline_rounded,
                    label: 'Ganti PIN Transaksi & Keamanan',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Fitur perubahan PIN Transaksi Keamanan aktif.')),
                      );
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.auto_stories_rounded,
                    label: 'Panduan Fitur Aplikasi (Onboarding)',
                    onTap: () {
                      appState.replayOnboarding();
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.info_outline_rounded,
                    label: 'Tentang Migrant Care (Versi 1.0.0)',
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Migrant Care',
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
                            'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu.\n\nWadah gotong royong ekonomi purna pekerja migran dan keluarga terpercaya.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Tombol Keluar
            OutlinedButton.icon(
              onPressed: () {
                appState.logout();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Berhasil keluar dari akun.')),
                );
              },
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFE11D48)),
              label: const Text(
                'Keluar dari Akun Koperasi',
                style: TextStyle(
                    color: Color(0xFFE11D48), fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: Color(0xFFFECDD3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
                Text(label,
                    style: const TextStyle(
                        fontSize: 9, color: AppColors.lightText)),
                Text(
                  value,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark),
                ),
              ],
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 12, color: AppColors.lightText),
          ],
        ),
      ),
    );
  }
}
