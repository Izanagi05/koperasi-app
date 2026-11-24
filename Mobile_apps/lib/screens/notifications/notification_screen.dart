import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/top_notification.dart';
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
  final String? sender;
  final String? fullDateTime;
  final String? referenceCode;
  final String? highlightLabel;
  final String? highlightValue;
  final Color? highlightColor;
  final String? statusBadge;
  final Color? statusColor;
  final Color? statusBgColor;
  final List<MapEntry<String, String>> details;
  final String? actionLabel;
  final IconData? actionIcon;
  final int? targetTab;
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
    this.sender,
    this.fullDateTime,
    this.referenceCode,
    this.highlightLabel,
    this.highlightValue,
    this.highlightColor,
    this.statusBadge,
    this.statusColor,
    this.statusBgColor,
    this.details = const [],
    this.actionLabel,
    this.actionIcon,
    this.targetTab,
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
  final List<NotificationItem> _notifications = [];
  bool _isLoading = false;

  String _fmtRp(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  @override
  void initState() {
    super.initState();
    _seedInitialNotifications();
    _loadLiveNotifications();
  }

  void _seedInitialNotifications() {
    final appState = widget.appState;
    final member = appState?.member;
    final activeLoan = appState?.activeLoan;
    final savings = appState?.savingsHistory ?? [];

    // 1. Notifikasi dinamis berbasis data real pinjaman aktif pengguna
    if (activeLoan != null) {
      if (activeLoan.hasDueInstallment) {
        final due = activeLoan.currentDueInstallment;
        _notifications.add(
          NotificationItem(
            id: 'dyn-loan-due-${activeLoan.id}',
            title: 'Pengingat Angsuran Jatuh Tempo',
            body:
                'Pinjaman ${activeLoan.loanNumber} (${activeLoan.businessName}) memiliki ${activeLoan.dueInstallmentsCount} angsuran jatuh tempo/terlambat. '
                '${due != null ? "Tagihan prioritas bulan ke-${due.monthIndex} sebesar ${_fmtRp(due.nominal)} dengan jatuh tempo ${due.dueDate}. " : ""}'
                'Segera lakukan pembayaran melalui menu Tagihan agar riwayat kredit koperasi Anda tetap terjaga.',
            time: due?.dueDate ?? 'Perlu Perhatian',
            categoryLabel: 'PINJAMAN',
            category: NotificationCategory.loan,
            icon: Icons.access_time_filled_rounded,
            iconColor: AppColors.accentDark,
            iconBgColor: AppColors.accentLight,
            sender: 'Unit Pembiayaan Koperasi',
            fullDateTime: due?.dueDate ?? 'Periode Berjalan',
            referenceCode: activeLoan.loanNumber,
            highlightLabel: due != null
                ? 'Tagihan Bulan ke-${due.monthIndex}'
                : 'Sisa Pokok Pinjaman',
            highlightValue: due != null
                ? _fmtRp(due.nominal)
                : _fmtRp(activeLoan.remainingBalance),
            highlightColor: AppColors.accentDark,
            statusBadge: 'JATUH TEMPO',
            statusColor: AppColors.accentDark,
            statusBgColor: AppColors.accentLight,
            details: [
              MapEntry('Tujuan Usaha', activeLoan.businessName),
              MapEntry('Sisa Pokok', _fmtRp(activeLoan.remainingBalance)),
              MapEntry(
                'Angsuran Tertunggak',
                '${activeLoan.dueInstallmentsCount} angsuran',
              ),
              if (due != null) MapEntry('Jatuh Tempo', due.dueDate),
              MapEntry(
                'Progres Lunas',
                '${activeLoan.paidInstallmentsCount} dari ${activeLoan.installments.length} bulan',
              ),
            ],
            actionLabel: 'Buka Tagihan Pinjaman',
            actionIcon: Icons.receipt_long_rounded,
            targetTab: 1,
            isRead: false,
          ),
        );
      } else {
        _notifications.add(
          NotificationItem(
            id: 'dyn-loan-active-${activeLoan.id}',
            title: 'Status Pinjaman Aktif (${activeLoan.loanNumber})',
            body:
                'Fasilitas pinjaman untuk ${activeLoan.businessName} saat ini berjalan aktif dengan sisa pokok ${_fmtRp(activeLoan.remainingBalance)}. '
                'Progres pembayaran Anda ${activeLoan.paidInstallmentsCount} dari ${activeLoan.installments.length} angsuran telah lunas tepat waktu.',
            time: activeLoan.disbursedDate.isNotEmpty
                ? activeLoan.disbursedDate
                : 'Aktif',
            categoryLabel: 'PINJAMAN',
            category: NotificationCategory.loan,
            icon: Icons.check_circle_rounded,
            iconColor: const Color(0xFF0284C7),
            iconBgColor: const Color(0xFFE0F2FE),
            sender: 'Unit Pembiayaan Koperasi',
            fullDateTime: activeLoan.disbursedDate.isNotEmpty
                ? activeLoan.disbursedDate
                : 'Pinjaman Berjalan',
            referenceCode: activeLoan.loanNumber,
            highlightLabel: 'Sisa Pokok Pinjaman',
            highlightValue: _fmtRp(activeLoan.remainingBalance),
            highlightColor: const Color(0xFF0284C7),
            statusBadge: 'AKTIF BERJALAN',
            statusColor: const Color(0xFF0284C7),
            statusBgColor: const Color(0xFFE0F2FE),
            details: [
              MapEntry('Tujuan Usaha', activeLoan.businessName),
              MapEntry('Pokok Pinjaman', _fmtRp(activeLoan.principalAmount)),
              MapEntry('Tenor', '${activeLoan.tenureMonths} Bulan'),
              MapEntry(
                'Progres Angsuran',
                '${activeLoan.paidInstallmentsCount}/${activeLoan.installments.length} Lunas',
              ),
            ],
            actionLabel: 'Lihat Detail Pinjaman',
            actionIcon: Icons.credit_score_rounded,
            targetTab: 1,
            isRead: true,
          ),
        );
      }
    }

    // 2. Hingga 3 transaksi simpanan terbaru dari akun login
    for (final tx in savings.take(3)) {
      final typeLabel = 'Simpanan ${tx.typeLabel}';
      final isPending = tx.status == 'PENDING';
      final isRejected = tx.status == 'REJECTED';

      final statusLabel = isPending
          ? 'MENUNGGU VERIFIKASI'
          : isRejected
          ? 'DITOLAK'
          : 'TERVERIFIKASI';
      final accentColor = isRejected
          ? AppColors.alertRed
          : isPending
          ? AppColors.accentDark
          : AppColors.primary;
      final accentBg = isRejected
          ? const Color(0xFFFFF1F2)
          : isPending
          ? AppColors.accentLight
          : AppColors.primaryLight;

      _notifications.add(
        NotificationItem(
          id: 'dyn-sav-${tx.id}',
          title: isPending
              ? 'Setoran $typeLabel Menunggu Verifikasi'
              : isRejected
              ? 'Setoran $typeLabel Ditolak'
              : 'Setoran $typeLabel Berhasil',
          body: isPending
              ? 'Pengajuan setoran $typeLabel sebesar ${_fmtRp(tx.amount)} melalui ${tx.methodLabel} sedang diperiksa oleh Bendahara koperasi. Saldo akan otomatis bertambah setelah disetujui.'
              : isRejected
              ? 'Setoran $typeLabel sebesar ${_fmtRp(tx.amount)} (${tx.referenceNumber}) ditolak oleh Bendahara. ${tx.note?.isNotEmpty == true ? "Catatan: ${tx.note}" : "Silakan periksa kembali bukti transfer Anda dan ajukan ulang."}'
              : 'Setoran $typeLabel sebesar ${_fmtRp(tx.amount)} melalui ${tx.methodLabel} telah diverifikasi Bendahara dan resmi tercatat di buku rekening koperasi Anda.',
          time: tx.date,
          categoryLabel: 'TRANSAKSI',
          category: NotificationCategory.transaction,
          icon: isRejected
              ? Icons.error_outline_rounded
              : isPending
              ? Icons.hourglass_top_rounded
              : Icons.savings_rounded,
          iconColor: accentColor,
          iconBgColor: accentBg,
          sender: 'Bendahara Koperasi',
          fullDateTime: tx.date,
          referenceCode: tx.referenceNumber,
          highlightLabel: 'Nominal $typeLabel',
          highlightValue: '${isRejected ? "" : "+"}${_fmtRp(tx.amount)}',
          highlightColor: accentColor,
          statusBadge: statusLabel,
          statusColor: accentColor,
          statusBgColor: accentBg,
          details: [
            MapEntry('Jenis Simpanan', typeLabel),
            MapEntry('Kanal Pembayaran', tx.methodLabel),
            MapEntry('Tanggal Transaksi', tx.date),
            MapEntry('Status Mutasi', statusLabel),
            if (tx.note != null && tx.note!.isNotEmpty)
              MapEntry('Catatan', tx.note!),
          ],
          actionLabel: 'Lihat Buku Simpanan',
          actionIcon: Icons.account_balance_wallet_rounded,
          targetTab: 2,
          isRead: !isPending,
        ),
      );
    }

    // 3. Info resmi & status keanggotaan
    if (member != null) {
      final level = member.simpananPokok >= 1000000
          ? 3
          : member.simpananPokok >= 500000
          ? 2
          : member.simpananPokok >= 100000
          ? 1
          : 0;
      final statusText = member.isVerified
          ? 'Aktif'
          : (member.isStep3PaymentPending
                ? 'Menunggu Setoran SP Awal'
                : 'Menunggu Verifikasi');
      _notifications.add(
        NotificationItem(
          id: 'dyn-info-level-${member.id}',
          title: 'Status Akses Anggota: Level $level',
          body:
              'Keanggotaan atas nama ${member.fullName} berstatus $statusText dengan total Simpanan Pokok ${_fmtRp(member.simpananPokok)}. '
              'Manfaatkan fasilitas simpanan sukarela, pembiayaan UMKM, dan konsultasi usaha gratis bersama Sahabat AI 24 jam.',
          time: 'Info Resmi',
          categoryLabel: 'INFO & PROMO',
          category: NotificationCategory.info,
          icon: Icons.verified_user_rounded,
          iconColor: AppColors.primary,
          iconBgColor: AppColors.primaryLight,
          sender: 'Sekretariat Koperasi',
          fullDateTime: 'Status Keanggotaan Terkini',
          referenceCode: member.memberNumber,
          highlightLabel: 'Tingkat Akses Layanan',
          highlightValue: 'Level $level',
          highlightColor: AppColors.primary,
          statusBadge: statusText.toUpperCase(),
          statusColor: AppColors.primaryDark,
          statusBgColor: AppColors.primaryLight,
          details: [
            MapEntry('Nama Anggota', member.fullName),
            MapEntry('Status Keanggotaan', statusText),
            MapEntry('Simpanan Pokok', _fmtRp(member.simpananPokok)),
            MapEntry('Total Simpanan', _fmtRp(member.totalSimpanan)),
          ],
          actionLabel: 'Tanya Sahabat AI',
          actionIcon: Icons.auto_awesome_rounded,
          targetTab: 3,
          isRead: true,
        ),
      );
    }

    _notifications.addAll([
      NotificationItem(
        id: 'notif-info-shu',
        title: 'Informasi Pembagian SHU Periode 2026',
        body:
            'Perhitungan Sisa Hasil Usaha (SHU) dilakukan secara transparan berdasarkan akumulasi modal simpanan dan kontribusi partisipasi anggota sepanjang tahun buku. '
            'Pastikan setoran Simpanan Wajib rutin tercatat untuk memaksimalkan hak dividen Anda.',
        time: 'Info Koperasi',
        categoryLabel: 'INFO & PROMO',
        category: NotificationCategory.info,
        icon: Icons.card_giftcard_rounded,
        iconColor: AppColors.primaryDark,
        iconBgColor: AppColors.primaryLight,
        sender: 'Pengurus Koperasi PMI Indramayu',
        fullDateTime: 'Tahun Buku 2026',
        highlightLabel: 'Program Bagi Hasil',
        highlightValue: 'SHU 2026',
        highlightColor: AppColors.primary,
        statusBadge: 'INFO RESMI',
        statusColor: AppColors.primaryDark,
        statusBgColor: AppColors.primaryLight,
        details: const [
          MapEntry('Periode Buku', 'Tahun 2026'),
          MapEntry('Dasar Hitung', 'Simpanan & Partisipasi Usaha'),
          MapEntry('Sumber', 'Pengurus Koperasi PMI Indramayu'),
        ],
        actionLabel: 'Cek Saldo Simpanan',
        actionIcon: Icons.account_balance_wallet_rounded,
        targetTab: 2,
        isRead: true,
      ),
      NotificationItem(
        id: 'notif-info-sec',
        title: 'Keamanan Akun & PIN Aplikasi Aktif',
        body:
            'Akun Koperasi Jasa Buruh Migran Indramayu Anda dilindungi enkripsi token sesi, kunci PIN 6-digit, dan autentikasi biometrik perangkat. '
            'Jangan pernah membagikan kode OTP, PIN, atau kata sandi kepada pihak mana pun termasuk yang mengatasnamakan pengurus.',
        time: 'Keamanan',
        categoryLabel: 'INFO & PROMO',
        category: NotificationCategory.info,
        icon: Icons.shield_rounded,
        iconColor: const Color(0xFF475569),
        iconBgColor: const Color(0xFFF1F5F9),
        sender: 'Sistem Keamanan Aplikasi',
        fullDateTime: 'Perlindungan Akun Aktif',
        statusBadge: 'TERLINDUNGI',
        statusColor: const Color(0xFF334155),
        statusBgColor: const Color(0xFFF1F5F9),
        details: const [
          MapEntry('Proteksi Sesi', 'JWT Terenkripsi'),
          MapEntry('Kunci Aplikasi', 'PIN 6-Digit & Biometrik'),
          MapEntry('Status Keamanan', 'Aktif & Aman'),
        ],
        isRead: true,
      ),
    ]);
  }

  Future<void> _loadLiveNotifications() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final list = await ApiService().getNotifications();
      if (list.isNotEmpty && mounted) {
        setState(() {
          for (final raw in list.reversed) {
            final id =
                raw['id']?.toString() ??
                'notif-${DateTime.now().millisecondsSinceEpoch}';
            if (_notifications.any((n) => n.id == id)) continue;

            final catStr = (raw['category'] ?? 'INFO & PROMO')
                .toString()
                .toUpperCase();
            NotificationCategory cat = NotificationCategory.info;
            if (catStr.contains('TRANS')) {
              cat = NotificationCategory.transaction;
            } else if (catStr.contains('PINJAM')) {
              cat = NotificationCategory.loan;
            }

            final iconKey = raw['icon']?.toString() ?? 'campaign';
            IconData icon = Icons.campaign_rounded;
            Color iconColor = AppColors.primaryDark;
            Color iconBg = AppColors.primaryLight;
            int? targetTab;
            String? actionLabel;
            IconData? actionIcon;

            if (iconKey == 'savings' || cat == NotificationCategory.transaction) {
              icon = Icons.savings_rounded;
              iconColor = AppColors.primaryDark;
              iconBg = AppColors.primaryLight;
              targetTab = 2;
              actionLabel = 'Lihat Buku Simpanan';
              actionIcon = Icons.account_balance_wallet_rounded;
            } else if (iconKey == 'check_circle' ||
                cat == NotificationCategory.loan) {
              icon = Icons.check_circle_rounded;
              iconColor = const Color(0xFF0284C7);
              iconBg = const Color(0xFFE0F2FE);
              targetTab = 1;
              actionLabel = 'Buka Menu Pinjaman';
              actionIcon = Icons.credit_score_rounded;
            } else if (iconKey == 'card_giftcard') {
              icon = Icons.card_giftcard_rounded;
              iconColor = AppColors.accentDark;
              iconBg = AppColors.accentLight;
            }

            final createdAtRaw = raw['created_at']?.toString();
            String? formattedDate = raw['time']?.toString();
            if (createdAtRaw != null && createdAtRaw.isNotEmpty) {
              final dt = DateTime.tryParse(createdAtRaw)?.toLocal();
              if (dt != null) {
                formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(dt);
              }
            }

            final author = raw['author_name']?.toString() ?? 'Pengurus Koperasi';
            final refCode = raw['id_notifikasi'] != null
                ? 'SIARAN-${raw['id_notifikasi']}'
                : null;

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
                sender: author,
                fullDateTime: formattedDate,
                referenceCode: refCode,
                statusBadge: 'PENGUMUMAN RESMI',
                statusColor: iconColor,
                statusBgColor: iconBg,
                details: [
                  MapEntry('Disiarkan Oleh', author),
                  MapEntry('Kategori', catStr),
                  MapEntry('Waktu Siaran', formattedDate ?? 'Baru saja'),
                ],
                actionLabel: actionLabel,
                actionIcon: actionIcon,
                targetTab: targetTab,
                isRead: false,
              ),
            );
          }
        });
      }
    } catch (_) {
      // Abaikan jika offline; notifikasi lokal tetap tampil
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  List<NotificationItem> get _filteredNotifications {
    if (_selectedCategory == NotificationCategory.all) return _notifications;
    return _notifications
        .where((n) => n.category == _selectedCategory)
        .toList();
  }

  void _markAllAsRead() {
    HapticFeedback.lightImpact();
    setState(() {
      for (var n in _notifications) {
        n.isRead = true;
      }
    });
  }

  Future<void> _openNotificationDetail(NotificationItem item) async {
    if (!item.isRead) {
      setState(() => item.isRead = true);
    }

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationDetailScreen(
          item: item,
          appState: widget.appState,
        ),
      ),
    );

    if (!mounted) return;
    if (result == 'unread') {
      setState(() => item.isRead = false);
    } else if (result != null && result.startsWith('tab:')) {
      final tabIdx = int.tryParse(result.substring(4));
      if (tabIdx != null && widget.appState != null) {
        Navigator.pop(context);
        widget.appState!.setTab(tabIdx);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOfficer = widget.appState?.isOfficer ?? false;
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: isOfficer
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AdminManagementScreen(
                      appState: widget.appState,
                      initialTab: 0,
                    ),
                  ),
                );
                _loadLiveNotifications();
              },
              backgroundColor: AppColors.primaryDark,
              elevation: 4,
              icon: const Icon(
                Icons.campaign_rounded,
                color: Colors.white,
                size: 20,
              ),
              label: const Text(
                'Siarkan Notif',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.dark,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Text(
              'Notifikasi',
              style: iOSTypography.headline(
                color: AppColors.dark,
                weight: FontWeight.w700,
              ),
            ),
            if (_unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_unreadCount Baru',
                  style: iOSTypography.pill(
                    color: Colors.white,
                    fontSize: 10,
                    weight: FontWeight.w700,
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
              child: Text(
                'Tandai Dibaca',
                style: iOSTypography.footnote(
                  color: AppColors.primary,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          if (_isLoading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryLight,
            ),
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
          const Divider(height: 1, color: AppColors.cardBorder),

          // List Notifikasi
          Expanded(
            child: _filteredNotifications.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _loadLiveNotifications,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      itemCount: _filteredNotifications.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, idx) {
                        final item = _filteredNotifications[idx];
                        return _buildNotificationCard(item);
                      },
                    ),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: iOSTypography.footnote(
            color: isSelected ? Colors.white : AppColors.mutedText,
            weight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(NotificationItem item) {
    return Container(
      decoration: BoxDecoration(
        color: item.isRead ? AppColors.surface : const Color(0xFFF4FBF7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: item.isRead ? AppColors.cardBorder : AppColors.primaryBorder,
          width: item.isRead ? 1.0 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => _openNotificationDetail(item),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.iconBgColor,
                    borderRadius: BorderRadius.circular(14),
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
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: item.iconColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.categoryLabel,
                              style: iOSTypography.pill(
                                color: item.iconColor,
                                fontSize: 9.5,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            item.time,
                            style: iOSTypography.caption2(
                              color: AppColors.lightText,
                              weight: FontWeight.w500,
                            ),
                          ),
                          if (!item.isRead) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        style: iOSTypography.callout(
                          color: AppColors.dark,
                          weight: item.isRead
                              ? FontWeight.w600
                              : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.body,
                        style: iOSTypography.footnote(
                          color: AppColors.mutedText,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          if (item.highlightValue != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Text(
                                item.highlightValue!,
                                style: iOSTypography.caption2(
                                  color: item.highlightColor ?? AppColors.dark,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            Expanded(
                              child: Text(
                                item.sender ?? 'Sistem Koperasi',
                                style: iOSTypography.caption2(
                                  color: AppColors.lightText,
                                  weight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          if (item.highlightValue != null) const Spacer(),
                          Text(
                            'Detail',
                            style: iOSTypography.caption2(
                              color: AppColors.primary,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 10,
                            color: AppColors.primary,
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
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Tidak Ada Notifikasi',
              style: iOSTypography.headline(
                color: AppColors.dark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Semua pemberitahuan dan info transaksi baru akan muncul di sini.',
              textAlign: TextAlign.center,
              style: iOSTypography.footnote(color: AppColors.lightText),
            ),
          ],
        ),
      ),
    );
  }
}

/// Halaman Detail Notifikasi Modern (Fintech Receipt & Alert Pattern)
/// Selaras dengan gradasi Emerald-to-Canvas HomeScreen & floating card SavingsScreen.
class NotificationDetailScreen extends StatelessWidget {
  final NotificationItem item;
  final AppState? appState;

  const NotificationDetailScreen({
    super.key,
    required this.item,
    this.appState,
  });

  void _copyReference(BuildContext context, String refCode) {
    Clipboard.setData(ClipboardData(text: refCode));
    HapticFeedback.lightImpact();
    TopNotification.success(
      context,
      'Kode referensi $refCode berhasil disalin.',
      title: 'Tersalin',
    );
  }

  @override
  Widget build(BuildContext context) {
    final canNavigate = item.targetTab != null && appState != null;
    final statusColor = item.statusColor ?? item.iconColor;
    final statusBg = item.statusBgColor ?? item.iconBgColor;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Hero Header Emerald-to-Canvas + Floating Summary Card (matching HomeScreen)
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primaryDark,
                          AppColors.primary,
                          AppColors.secondary,
                          Color(0xFFA7E8CE),
                          AppColors.background,
                        ],
                        stops: [0.0, 0.28, 0.56, 0.80, 1.0],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Column(
                          children: [
                            // Top Bar Glass Buttons
                            Row(
                              children: [
                                _buildGlassIconButton(
                                  icon: Icons.arrow_back_ios_new_rounded,
                                  tooltip: 'Kembali',
                                  onTap: () => Navigator.pop(context),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Detail Notifikasi',
                                    style: iOSTypography.headline(
                                      color: Colors.white,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _buildGlassIconButton(
                                  icon: Icons.mark_email_unread_outlined,
                                  tooltip: 'Tandai belum dibaca',
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    TopNotification.info(
                                      context,
                                      'Notifikasi ditandai belum dibaca.',
                                      title: 'Status Diperbarui',
                                    );
                                    Navigator.pop(context, 'unread');
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Floating Crisp White Hero Card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                24,
                                20,
                                20,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: AppColors.cardBorder),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF0F172A,
                                    ).withValues(alpha: 0.08),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  // Double-ring Icon Emblem
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: item.iconBgColor.withValues(
                                        alpha: 0.65,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: item.iconBgColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: item.iconColor.withValues(
                                            alpha: 0.22,
                                          ),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Icon(
                                        item.icon,
                                        color: item.iconColor,
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // Status Pill Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: statusColor.withValues(
                                          alpha: 0.24,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: statusColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          item.statusBadge ??
                                              item.categoryLabel,
                                          style: iOSTypography.pill(
                                            color: statusColor,
                                            fontSize: 10.5,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Hero Metric / Amount (Fintech Focus)
                                  if (item.highlightValue != null &&
                                      item.highlightValue!.isNotEmpty) ...[
                                    const SizedBox(height: 14),
                                    if (item.highlightLabel != null)
                                      Text(
                                        item.highlightLabel!,
                                        style: iOSTypography.footnote(
                                          color: AppColors.mutedText,
                                          weight: FontWeight.w500,
                                        ),
                                      ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.highlightValue!,
                                      textAlign: TextAlign.center,
                                      style: iOSTypography.heroBalance(
                                        color:
                                            item.highlightColor ??
                                            AppColors.dark,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 10),
                                  Text(
                                    item.title,
                                    textAlign: TextAlign.center,
                                    style: iOSTypography.title3(
                                      color: AppColors.dark,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 13,
                                        color: AppColors.lightText,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          item.fullDateTime ?? item.time,
                                          style: iOSTypography.footnote(
                                            color: AppColors.lightText,
                                            weight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
                  ),

                  // 2. Konten Detail & Rincian
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Card Pesan Lengkap
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Ringkasan Pemberitahuan'),
                              const SizedBox(height: 12),
                              Text(
                                item.body,
                                style: iOSTypography.subhead(
                                  color: AppColors.textMain,
                                ).copyWith(height: 1.6),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Card Rincian Terstruktur (Receipt Pattern seperti SavingsScreen)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Rincian Informasi'),
                              const SizedBox(height: 14),
                              ..._buildStructuredDetailRows(context),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Official Authenticity Marker (Fintech Trust Pattern)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.primaryBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.verified_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pemberitahuan Resmi Koperasi',
                                      style: iOSTypography.footnote(
                                        color: AppColors.primaryDark,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Dikirim langsung dari sistem Koperasi Jasa Buruh Migran Indramayu.',
                                      style: iOSTypography.caption2(
                                        color: AppColors.mutedText,
                                        weight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Sticky Thumb-Zone Footer CTA (AppTheme Pill Button 24px)
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.cardBorder)),
            ),
            child: canNavigate
                ? ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.pop(context, 'tab:${item.targetTab}');
                    },
                    icon: Icon(
                      item.actionIcon ?? Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                    label: Text(item.actionLabel ?? 'Lihat Menu Terkait'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  )
                : ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text('Kembali ke Notifikasi'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.26),
                width: 0.9,
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 15,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: iOSTypography.callout(
            color: AppColors.dark,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildStructuredDetailRows(BuildContext context) {
    final rows = <Widget>[];
    final entries = <MapEntry<String, String>>[
      ...item.details,
      if (item.details.every((e) => e.key != 'Sumber' && e.key != 'Disiarkan Oleh'))
        MapEntry('Pengirim', item.sender ?? 'Sistem Koperasi'),
      MapEntry('Kategori', item.categoryLabel),
    ];

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      if (i > 0) {
        rows.add(
          const Divider(
            height: 20,
            thickness: 0.8,
            color: Color(0xFFF1F5F9),
          ),
        );
      }
      rows.add(_buildKeyValueRow(entry.key, entry.value));
    }

    if (item.referenceCode != null && item.referenceCode!.isNotEmpty) {
      if (rows.isNotEmpty) {
        rows.add(
          const Divider(
            height: 20,
            thickness: 0.8,
            color: Color(0xFFF1F5F9),
          ),
        );
      }
      rows.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'No. Referensi',
              style: iOSTypography.footnote(
                color: AppColors.mutedText,
                weight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: () => _copyReference(context, item.referenceCode!),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.referenceCode!,
                      style: iOSTypography.footnote(
                        color: AppColors.primaryDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.copy_rounded,
                      size: 13,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return rows;
  }

  Widget _buildKeyValueRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: iOSTypography.footnote(
              color: AppColors.mutedText,
              weight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: iOSTypography.footnote(
              color: AppColors.dark,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
