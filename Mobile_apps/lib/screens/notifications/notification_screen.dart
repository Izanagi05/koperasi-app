import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../admin/admin_management_screen.dart';

enum NotificationCategory { all, transaction, loan, info }

class NotificationItem {
  final String id;
  final String title;
  final String body;
  final String time;
  final String categoryLabel;
  final NotificationCategory category;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.categoryLabel,
    required this.category,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    this.isRead = false,
  });
}

class NotificationScreen extends StatefulWidget {
  final AppState? appState;
  const NotificationScreen({super.key, this.appState});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  NotificationCategory _selectedCategory = NotificationCategory.all;

  // Data Dummy Notifikasi Realistis Koperasi
  final List<NotificationItem> _notifications = [
    NotificationItem(
      id: 'notif-1',
      title: 'Setoran Simpanan Wajib Berhasil',
      body: 'Setoran Simpanan Wajib sebesar Rp 50.000 via Bank BJB VA telah diverifikasi dan masuk ke saldo Anda.',
      time: '10 menit yang lalu',
      categoryLabel: 'TRANSAKSI',
      category: NotificationCategory.transaction,
      icon: Icons.savings_rounded,
      iconColor: const Color(0xFF0F4E3A),
      iconBgColor: const Color(0xFFE8F8F1),
      isRead: false,
    ),
    NotificationItem(
      id: 'notif-2',
      title: 'Pengajuan Pinjaman Disetujui!',
      body: 'Fasilitas Modal Usaha "Warung Sembako Berkah" sebesar Rp 5.000.000 telah disetujui pengurus. Dana siap dicairkan.',
      time: '2 jam yang lalu',
      categoryLabel: 'PINJAMAN',
      category: NotificationCategory.loan,
      icon: Icons.check_circle_rounded,
      iconColor: const Color(0xFF0284C7),
      iconBgColor: const Color(0xFFE0F2FE),
      isRead: false,
    ),
    NotificationItem(
      id: 'notif-3',
      title: 'Analisis Usaha Kiko AI Siap',
      body: 'Sahabat AI telah selesai menganalisis proposal kelayakan bisnis budidaya mangga gedong gincu Anda.',
      time: 'Kemarin, 14:30',
      categoryLabel: 'INFO & PROMO',
      category: NotificationCategory.info,
      icon: Icons.auto_awesome_rounded,
      iconColor: const Color(0xFF8B5CF6),
      iconBgColor: const Color(0xFFF3E8FF),
      isRead: true,
    ),
    NotificationItem(
      id: 'notif-4',
      title: 'Pengingat Jatuh Tempo Angsuran',
      body: 'Angsuran pinjaman ke-3 sebesar Rp 450.000 akan jatuh tempo pada 10 November 2026. Lakukan pembayaran tepat waktu.',
      time: '3 Nov 2026',
      categoryLabel: 'PINJAMAN',
      category: NotificationCategory.loan,
      icon: Icons.access_time_filled_rounded,
      iconColor: const Color(0xFFD97706),
      iconBgColor: const Color(0xFFFEF3C7),
      isRead: true,
    ),
    NotificationItem(
      id: 'notif-5',
      title: 'Bagi Hasil SHU RAT 2026',
      body: 'Perhitungan estimasi dividen SHU telah diperbarui. Silakan cek sertifikat resmi di menu Akun > Laporan RAT.',
      time: '1 Nov 2026',
      categoryLabel: 'INFO & PROMO',
      category: NotificationCategory.info,
      icon: Icons.card_giftcard_rounded,
      iconColor: const Color(0xFF0F4E3A),
      iconBgColor: const Color(0xFFE8F8F1),
      isRead: true,
    ),
    NotificationItem(
      id: 'notif-6',
      title: 'Kunci PIN & Biometrik Aktif',
      body: 'Fitur autentikasi keamanan PIN 6-digit dan biometrik telah aktif melindungi akun Koperasi Anda.',
      time: '28 Okt 2026',
      categoryLabel: 'INFO & PROMO',
      category: NotificationCategory.info,
      icon: Icons.shield_rounded,
      iconColor: const Color(0xFF475569),
      iconBgColor: const Color(0xFFF1F5F9),
      isRead: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadLiveNotifications();
  }

  Future<void> _loadLiveNotifications() async {
    try {
      final list = await ApiService().getNotifications();
      if (list.isNotEmpty && mounted) {
        setState(() {
          for (final raw in list.reversed) {
            final id = raw['id']?.toString() ?? 'notif-${DateTime.now().millisecondsSinceEpoch}';
            if (_notifications.any((n) => n.id == id)) continue;

            final catStr = (raw['category'] ?? 'INFO & PROMO').toString().toUpperCase();
            NotificationCategory cat = NotificationCategory.info;
            if (catStr.contains('TRANS')) {
              cat = NotificationCategory.transaction;
            } else if (catStr.contains('PINJAM')) {
              cat = NotificationCategory.loan;
            }

            final iconKey = raw['icon']?.toString() ?? 'campaign';
            IconData icon = Icons.campaign_rounded;
            Color iconColor = const Color(0xFF0F4E3A);
            Color iconBg = const Color(0xFFE8F8F1);

            if (iconKey == 'savings' || cat == NotificationCategory.transaction) {
              icon = Icons.savings_rounded;
              iconColor = const Color(0xFF0F4E3A);
              iconBg = const Color(0xFFE8F8F1);
            } else if (iconKey == 'check_circle' || cat == NotificationCategory.loan) {
              icon = Icons.check_circle_rounded;
              iconColor = const Color(0xFF0284C7);
              iconBg = const Color(0xFFE0F2FE);
            } else if (iconKey == 'card_giftcard') {
              icon = Icons.card_giftcard_rounded;
              iconColor = const Color(0xFFD97706);
              iconBg = const Color(0xFFFEF3C7);
            }

            _notifications.insert(
              0,
              NotificationItem(
                id: id,
                title: raw['title']?.toString() ?? 'Pengumuman Baru',
                body: raw['body']?.toString() ?? '',
                time: raw['time']?.toString() ?? 'Baru saja',
                categoryLabel: catStr,
                category: cat,
                icon: icon,
                iconColor: iconColor,
                iconBgColor: iconBg,
                isRead: false,
              ),
            );
          }
        });
      }
    } catch (_) {}
  }

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  List<NotificationItem> get _filteredNotifications {
    if (_selectedCategory == NotificationCategory.all) return _notifications;
    return _notifications.where((n) => n.category == _selectedCategory).toList();
  }

  void _markAllAsRead() {
    setState(() {
      for (var n in _notifications) {
        n.isRead = true;
      }
    });
  }

  void _toggleRead(NotificationItem item) {
    setState(() {
      item.isRead = !item.isRead;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOfficer = widget.appState?.isOfficer ?? false;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      floatingActionButton: isOfficer
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AdminManagementScreen(appState: widget.appState, initialTab: 0)),
                );
                _loadLiveNotifications();
              },
              backgroundColor: const Color(0xFF0F4E3A),
              elevation: 4,
              icon: const Icon(Icons.campaign_rounded, color: Colors.white, size: 20),
              label: const Text(
                'Siarkan Notif',
                style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 13),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            const Text(
              'Notifikasi',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            if (_unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F4E3A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_unreadCount Baru',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text(
                'Tandai Dibaca',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F4E3A),
                ),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildFilterChip('Semua', NotificationCategory.all),
                  const SizedBox(width: 8),
                  _buildFilterChip('Transaksi', NotificationCategory.transaction),
                  const SizedBox(width: 8),
                  _buildFilterChip('Pinjaman', NotificationCategory.loan),
                  const SizedBox(width: 8),
                  _buildFilterChip('Info & Promo', NotificationCategory.info),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),

          // List Notifikasi
          Expanded(
            child: _filteredNotifications.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    itemCount: _filteredNotifications.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final item = _filteredNotifications[idx];
                      return _buildNotificationCard(item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, NotificationCategory cat) {
    final isSelected = _selectedCategory == cat;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = cat),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F4E3A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F4E3A) : const Color(0xFFE2E8F0),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(NotificationItem item) {
    return InkWell(
      onTap: () => _toggleRead(item),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: item.isRead ? const Color(0xFFE5E7EB) : const Color(0xFFA7F3D0),
            width: item.isRead ? 0.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon Squircle
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: item.iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, color: item.iconColor, size: 22),
            ),
            const SizedBox(width: 12),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.categoryLabel,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            item.time,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          if (!item.isRead) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF0F4E3A),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: item.isRead ? FontWeight.w700 : FontWeight.w800,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      height: 1.4,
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: Color(0xFFE8F8F1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                size: 40,
                color: Color(0xFF0F4E3A),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tidak Ada Notifikasi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Semua pemberitahuan dan info transaksi baru akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
