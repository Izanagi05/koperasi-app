import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../services/image_picker_helper.dart';

class AdminManagementScreen extends StatefulWidget {
  final AppState? appState;
  final int initialTab;
  final bool isEmbedded;
  const AdminManagementScreen({
    super.key,
    this.appState,
    this.initialTab = 0,
    this.isEmbedded = false,
  });

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _api = ApiService();
  late AppState _appState;

  // Tab 1: Siaran Notifikasi
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();
  String _selectedNotifCategory = 'INFO & PROMO';
  bool _isSendingNotif = false;
  List<Map<String, dynamic>> _broadcastList = [];
  bool _isLoadingBroadcasts = false;

  // Tab 2: Berita & Kabar Koperasi (Galeri)
  final _newsTitleCtrl = TextEditingController();
  final _newsCategoryCtrl = TextEditingController(text: 'KABAR KOPERASI');
  final _newsDateCtrl = TextEditingController();
  final _newsLocationCtrl = TextEditingController(text: 'Indramayu');
  final _newsDescCtrl = TextEditingController();
  String? _newsImageUri;
  bool _newsIsFeatured = true;
  bool _isPublishingNews = false;

  // Tab 3: CMS Layanan Website
  final _svcCodeCtrl = TextEditingController(text: 'SP-04');
  final _svcTagCtrl = TextEditingController(text: 'PEMBERDAYAAN USAHA');
  final _svcTitleCtrl = TextEditingController();
  final _svcDescCtrl = TextEditingController();
  final _svcPoint1Ctrl = TextEditingController();
  final _svcPoint2Ctrl = TextEditingController();
  final _svcFooterCtrl = TextEditingController(text: 'Didampingi Mentor Bersertifikat Kemenkop');
  bool _isSavingService = false;

  // Tab 4: Hero Banner Website
  final _heroBadgeCtrl = TextEditingController(text: 'KOPERASI KONSUMEN BERBADAN HUKUM RESMI');
  final _heroTitle1Ctrl = TextEditingController();
  final _heroHighlightCtrl = TextEditingController();
  final _heroTitle2Ctrl = TextEditingController();
  final _heroDescCtrl = TextEditingController();
  final _heroCtaCtrl = TextEditingController(text: 'Pelajari Layanan');
  String? _heroImageUri;
  bool _isSavingHero = false;

  @override
  void initState() {
    super.initState();
    _appState = widget.appState ?? AppState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );

    final now = DateTime.now();
    _newsDateCtrl.text = '${now.day} ${_monthName(now.month)} ${now.year}';

    // Isi default hero dari data CMS saat ini jika ada
    final hero = _appState.cmsData?.hero;
    if (hero != null) {
      _heroBadgeCtrl.text = hero.badge;
      _heroTitle1Ctrl.text = hero.titleLine1;
      _heroHighlightCtrl.text = hero.titleHighlight;
      _heroTitle2Ctrl.text = hero.titleLine2;
      _heroDescCtrl.text = hero.description;
      _heroCtaCtrl.text = hero.ctaText;
    }
    _fetchBroadcasts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    _newsTitleCtrl.dispose();
    _newsCategoryCtrl.dispose();
    _newsDateCtrl.dispose();
    _newsLocationCtrl.dispose();
    _newsDescCtrl.dispose();
    _svcCodeCtrl.dispose();
    _svcTagCtrl.dispose();
    _svcTitleCtrl.dispose();
    _svcDescCtrl.dispose();
    _svcPoint1Ctrl.dispose();
    _svcPoint2Ctrl.dispose();
    _svcFooterCtrl.dispose();
    _heroBadgeCtrl.dispose();
    _heroTitle1Ctrl.dispose();
    _heroHighlightCtrl.dispose();
    _heroTitle2Ctrl.dispose();
    _heroDescCtrl.dispose();
    _heroCtaCtrl.dispose();
    super.dispose();
  }

  String _monthName(int month) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return (month >= 1 && month <= 12) ? months[month - 1] : '';
  }

  Future<void> _fetchBroadcasts() async {
    setState(() => _isLoadingBroadcasts = true);
    try {
      final list = await _api.getNotifications();
      if (mounted) {
        setState(() {
          _broadcastList = list;
          _isLoadingBroadcasts = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingBroadcasts = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF09A46E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  bool get _canBroadcast => ['admin', 'ketua', 'sekretaris', 'bendahara']
      .contains(_appState.userRole.toLowerCase());
  bool get _canManageCms =>
      ['admin', 'ketua', 'sekretaris'].contains(_appState.userRole.toLowerCase());

  Widget _buildReadOnlyNotice(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded, size: 18, color: Color(0xFFD97706)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // 1. ACTION: SIARKAN NOTIFIKASI
  // ========================================================
  Future<void> _handleSendNotification() async {
    final title = _notifTitleCtrl.text.trim();
    final body = _notifBodyCtrl.text.trim();

    if (title.isEmpty || body.isEmpty) {
      _showSnack('Judul dan pesan notifikasi wajib diisi', isError: true);
      return;
    }

    setState(() => _isSendingNotif = true);

    final res = await _appState.broadcastNotification(
      title: title,
      body: body,
      category: _selectedNotifCategory,
      icon: _selectedNotifCategory == 'TRANSAKSI'
          ? 'savings'
          : (_selectedNotifCategory == 'PINJAMAN' ? 'check_circle' : 'campaign'),
    );

    if (mounted) {
      setState(() => _isSendingNotif = false);
      if (res['success'] == true) {
        _notifTitleCtrl.clear();
        _notifBodyCtrl.clear();
        _showSnack('Notifikasi siaran berhasil dikirim ke seluruh anggota!');
        _fetchBroadcasts();
      } else {
        _showSnack(res['message']?.toString() ?? 'Gagal menyiarkan notifikasi', isError: true);
      }
    }
  }

  // ========================================================
  // 2. ACTION: PUBLIKASI KABAR / BERITA KOPERASI
  // ========================================================
  Future<void> _handlePublishNews() async {
    final title = _newsTitleCtrl.text.trim();
    final category = _newsCategoryCtrl.text.trim();
    final date = _newsDateCtrl.text.trim();
    final desc = _newsDescCtrl.text.trim();

    if (title.isEmpty) {
      _showSnack('Judul berita/kabar wajib diisi', isError: true);
      return;
    }

    setState(() => _isPublishingNews = true);

    final imgUrl = _newsImageUri ??
        'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800&q=80';

    final res = await _appState.publishNews(
      title: title,
      category: category.isNotEmpty ? category : 'KABAR KOPERASI',
      date: date.isNotEmpty ? date : 'Hari ini',
      location: _newsLocationCtrl.text.trim(),
      imageUrl: imgUrl,
      description: desc,
      isFeatured: _newsIsFeatured,
    );

    if (mounted) {
      setState(() => _isPublishingNews = false);
      if (res['success'] == true) {
        _newsTitleCtrl.clear();
        _newsDescCtrl.clear();
        _newsImageUri = null;
        _showSnack('Kabar koperasi berhasil dipublikasikan ke Website & Mobile!');
      } else {
        _showSnack(res['message']?.toString() ?? 'Gagal mempublikasikan berita', isError: true);
      }
    }
  }

  // ========================================================
  // 3. ACTION: SIMPAN LAYANAN CMS WEBSITE
  // ========================================================
  Future<void> _handleSaveService() async {
    final code = _svcCodeCtrl.text.trim();
    final tag = _svcTagCtrl.text.trim();
    final title = _svcTitleCtrl.text.trim();
    final desc = _svcDescCtrl.text.trim();

    if (code.isEmpty || title.isEmpty || desc.isEmpty) {
      _showSnack('Kode, Judul, dan Deskripsi Layanan wajib diisi', isError: true);
      return;
    }

    setState(() => _isSavingService = true);

    final points = <String>[];
    if (_svcPoint1Ctrl.text.trim().isNotEmpty) points.add(_svcPoint1Ctrl.text.trim());
    if (_svcPoint2Ctrl.text.trim().isNotEmpty) points.add(_svcPoint2Ctrl.text.trim());

    final res = await _appState.publishWebsiteService(
      code: code,
      tag: tag.isNotEmpty ? tag : 'LAYANAN',
      title: title,
      description: desc,
      points: points,
      footerNote: _svcFooterCtrl.text.trim(),
    );

    if (mounted) {
      setState(() => _isSavingService = false);
      if (res['success'] == true) {
        _svcTitleCtrl.clear();
        _svcDescCtrl.clear();
        _svcPoint1Ctrl.clear();
        _svcPoint2Ctrl.clear();
        _showSnack('Layanan website berhasil disimpan!');
      } else {
        _showSnack(res['message']?.toString() ?? 'Gagal menyimpan layanan', isError: true);
      }
    }
  }

  // ========================================================
  // 4. ACTION: PERBARUI HERO CMS WEBSITE
  // ========================================================
  Future<void> _handleSaveHero() async {
    final badge = _heroBadgeCtrl.text.trim();
    final line1 = _heroTitle1Ctrl.text.trim();
    final highlight = _heroHighlightCtrl.text.trim();
    final line2 = _heroTitle2Ctrl.text.trim();
    final desc = _heroDescCtrl.text.trim();

    if (line1.isEmpty || highlight.isEmpty || desc.isEmpty) {
      _showSnack('Semua baris judul dan deskripsi hero wajib diisi', isError: true);
      return;
    }

    setState(() => _isSavingHero = true);

    final heroImg = _heroImageUri ??
        _appState.cmsData?.hero.imageUrl ??
        'https://images.unsplash.com/photo-1577495508048-b635879837f1?w=1200&q=80';

    final res = await _appState.updateWebsiteHero(
      badge: badge.isNotEmpty ? badge : 'KOPERASI KONSUMEN BERBADAN HUKUM',
      titleLine1: line1,
      titleHighlight: highlight,
      titleLine2: line2,
      description: desc,
      ctaText: _heroCtaCtrl.text.trim().isNotEmpty ? _heroCtaCtrl.text.trim() : 'Pelajari Layanan',
      imageUrl: heroImg,
    );

    if (mounted) {
      setState(() => _isSavingHero = false);
      if (res['success'] == true) {
        _showSnack('Hero banner website berhasil diperbarui!');
      } else {
        _showSnack(res['message']?.toString() ?? 'Gagal memperbarui hero', isError: true);
      }
    }
  }

  // Helper Memilih Gambar dari Galeri / Kamera
  Future<void> _pickImageFor(String target) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih Sumber Foto',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F7F1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: Color(0xFF09A46E)),
                ),
                title: const Text('Galeri HP / File Foto', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await ImagePickerHelper.pickImage(
                    fromCamera: false,
                    maxWidth: 1400,
                    maxHeight: 1400,
                    imageQuality: 82,
                  );
                  if (res != null) {
                    setState(() {
                      if (target == 'news') _newsImageUri = res.dataUri;
                      if (target == 'hero') _heroImageUri = res.dataUri;
                    });
                  }
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF0284C7)),
                ),
                title: const Text('Kamera Langsung', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await ImagePickerHelper.pickImage(
                    fromCamera: true,
                    maxWidth: 1400,
                    maxHeight: 1400,
                    imageQuality: 82,
                  );
                  if (res != null) {
                    setState(() {
                      if (target == 'news') _newsImageUri = res.dataUri;
                      if (target == 'hero') _heroImageUri = res.dataUri;
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final officerTitle = _appState.officerTitle;
    final officerName = _appState.member?.fullName ?? 'Pengurus';

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        automaticallyImplyLeading: false,
        leading: widget.isEmbedded
            ? Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Center(
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F7F1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.web_rounded,
                      size: 18,
                      color: Color(0xFF09A46E),
                    ),
                  ),
                ),
              )
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF1E293B)),
                onPressed: () => Navigator.pop(context),
              ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Portal Pengurus',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F7F1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF09A46E).withValues(alpha: 0.3), width: 0.8),
                  ),
                  child: Text(
                    officerTitle.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF09A46E),
                    ),
                  ),
                ),
              ],
            ),
            Text(
              'Kelola Notifikasi, Berita & CMS Website',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: const Color(0xFF09A46E),
              indicatorWeight: 3,
              labelColor: const Color(0xFF09A46E),
              unselectedLabelColor: const Color(0xFF64748B),
              labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              tabs: const [
                Tab(
                  icon: Icon(Icons.campaign_rounded, size: 18),
                  text: 'Siaran Notif',
                ),
                Tab(
                  icon: Icon(Icons.newspaper_rounded, size: 18),
                  text: 'Kabar & Berita',
                ),
                Tab(
                  icon: Icon(Icons.dashboard_customize_rounded, size: 18),
                  text: 'CMS Layanan',
                ),
                Tab(
                  icon: Icon(Icons.web_rounded, size: 18),
                  text: 'Hero Banner',
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNotificationTab(officerName),
          _buildNewsTab(),
          _buildCmsServicesTab(_appState),
          _buildCmsHeroTab(_appState),
        ],
      ),
    );
  }

  // ========================================================
  // VIEW: TAB 1 - SIARAN NOTIFIKASI
  // ========================================================
  Widget _buildNotificationTab(String officerName) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Card Form Siaran
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F7F1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.send_rounded, color: Color(0xFF09A46E), size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kirim Siaran Notifikasi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          'Langsung tampil di HP seluruh anggota',
                          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pilihan Kategori Notif
              const Text(
                'Kategori Siaran',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildNotifCategoryChip('INFO & PROMO'),
                  _buildNotifCategoryChip('TRANSAKSI'),
                  _buildNotifCategoryChip('PINJAMAN'),
                  _buildNotifCategoryChip('UMUM'),
                ],
              ),
              const SizedBox(height: 14),

              // Judul Notifikasi
              const Text(
                'Judul Notifikasi',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _notifTitleCtrl,
                decoration: InputDecoration(
                  hintText: 'Misal: Pencairan SHU RAT 2026 Dimulai',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF09A46E), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Isi / Pesan Notifikasi
              const Text(
                'Pesan Lengkap Pengumuman',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _notifBodyCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tulis pesan yang ingin disampaikan secara jelas kepada para anggota...',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF09A46E), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Preset Cepat
              const Text(
                'Template Cepat:',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildTemplateChip(
                      'Dividen SHU',
                      'Bagi Hasil SHU RAT 2026',
                      'Kabar gembira! Pembagian SHU RAT Tahun Buku 2026 telah mulai diproses dan ditransfer ke rekening anggota.',
                    ),
                    const SizedBox(width: 6),
                    _buildTemplateChip(
                      'Pelatihan Usaha',
                      'Inkubasi Usaha Purna PMI',
                      'Pelatihan sertifikasi halal & branding kemasan gratis akan diselenggarakan Sabtu depan di Balai Desa.',
                    ),
                    const SizedBox(width: 6),
                    _buildTemplateChip(
                      'Jadwal RAT',
                      'Undangan Rapat Anggota Tahunan',
                      'Diharapkan kehadiran seluruh anggota aktif pada RAT Koperasi PMI Indramayu yang digelar secara daring dan luring.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Tombol Kirim Siaran
              if (!_canBroadcast)
                _buildReadOnlyNotice('Peran Pengawas bersifat baca-saja dan tidak dapat mengirim siaran.')
              else
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isSendingNotif ? null : _handleSendNotification,
                    icon: _isSendingNotif
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.campaign_rounded, size: 20),
                    label: Text(
                      _isSendingNotif ? 'Menyiarkan...' : 'Kirim Siaran ke Anggota',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF09A46E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Notifikasi Siaran Aktif',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF09A46E)),
              onPressed: _fetchBroadcasts,
              tooltip: 'Segarkan',
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (_isLoadingBroadcasts)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: Color(0xFF09A46E)),
            ),
          )
        else if (_broadcastList.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Center(
              child: Text(
                'Belum ada riwayat notifikasi siaran.',
                style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
            ),
          )
        else
          ..._broadcastList.map((item) => _buildBroadcastItemCard(item)),
      ],
    );
  }

  Widget _buildNotifCategoryChip(String label) {
    final isSelected = _selectedNotifCategory == label;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isSelected ? Colors.white : const Color(0xFF475569),
        ),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFF09A46E),
      backgroundColor: const Color(0xFFF1F5F9),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (val) {
        if (val) setState(() => _selectedNotifCategory = label);
      },
    );
  }

  Widget _buildTemplateChip(String label, String title, String body) {
    return ActionChip(
      label: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF09A46E)),
      ),
      backgroundColor: const Color(0xFFE8F7F1),
      side: const BorderSide(color: Color(0xFF09A46E), width: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onPressed: () {
        setState(() {
          _notifTitleCtrl.text = title;
          _notifBodyCtrl.text = body;
        });
      },
    );
  }

  Widget _buildBroadcastItemCard(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final title = item['title']?.toString() ?? 'Pengumuman';
    final body = item['body']?.toString() ?? '';
    final category = item['category']?.toString() ?? 'INFO & PROMO';
    final time = item['time']?.toString() ?? 'Baru saja';
    final author = item['author_name']?.toString() ?? 'Pengurus';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F7F1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  category,
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
                ),
              ),
              const Spacer(),
              Text(
                time,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
              if (_canBroadcast && id.startsWith('notif-adm-')) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () async {
                    final res = await _appState.deleteBroadcastNotification(id);
                    if (res['success'] == true) {
                      _showSnack('Notifikasi siaran berhasil dihapus');
                      _fetchBroadcasts();
                    }
                  },
                  child: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.redAccent),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            'Disiarkan oleh: $author',
            style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // VIEW: TAB 2 - KABAR & BERITA KOPERASI (CMS GALERI)
  // ========================================================
  Widget _buildNewsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.newspaper_rounded, color: Color(0xFF0284C7), size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Publikasi Kabar & Berita Koperasi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          'Tampil di website dan feed aktivitas mobile apps',
                          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Judul Berita
              const Text('Judul Kabar / Kegiatan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _newsTitleCtrl,
                decoration: InputDecoration(
                  hintText: 'Misal: Penyaluran Modal Usaha Budidaya Mangga Tahap IV',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Baris Kategori & Tanggal
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Kategori', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _newsCategoryCtrl,
                          decoration: InputDecoration(
                            hintText: 'KABAR KOPERASI',
                            filled: true,
                            fillColor: const Color(0xFFF2F6F4),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tanggal', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _newsDateCtrl,
                          decoration: InputDecoration(
                            hintText: '6 Nov 2026',
                            filled: true,
                            fillColor: const Color(0xFFF2F6F4),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Lokasi Kegiatan
              const Text('Lokasi Pelaksanaan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _newsLocationCtrl,
                decoration: InputDecoration(
                  hintText: 'Kecamatan Pasekan, Kab. Indramayu',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Foto Dokumentasi
              const Text('Foto Dokumentasi Berita', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              if (_newsImageUri != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _newsImageUri!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 160,
                      color: Colors.grey[200],
                      child: const Center(child: Icon(Icons.image_rounded, size: 40)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                onPressed: () => _pickImageFor('news'),
                icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                label: Text(_newsImageUri == null ? 'Pilih Foto dari HP (Kamera/Galeri)' : 'Ganti Foto'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF09A46E),
                  side: const BorderSide(color: Color(0xFF09A46E)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 14),

              // Isi / Ringkasan Berita
              const Text('Ulasan / Ringkasan Berita', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _newsDescCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tuliskan deskripsi pencapaian, jumlah peserta, atau dampak positif bagi buruh migran...',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),

              // Switch Featured
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Tampilkan di Beranda Website (Featured)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Sorotan utama di section galeri kegiatan website'),
                value: _newsIsFeatured,
                activeColor: const Color(0xFF09A46E),
                onChanged: (val) => setState(() => _newsIsFeatured = val),
              ),
              const SizedBox(height: 16),

              // Tombol Terbitkan
              if (!_canManageCms)
                _buildReadOnlyNotice('Hanya Admin, Ketua, atau Sekretaris yang dapat mengubah konten CMS Website.')
              else
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isPublishingNews ? null : _handlePublishNews,
                    icon: _isPublishingNews
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.public_rounded, size: 20),
                    label: Text(
                      _isPublishingNews ? 'Menerbitkan...' : 'Publikasikan Berita & Galeri',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF09A46E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ========================================================
  // VIEW: TAB 3 - CMS LAYANAN WEBSITE
  // ========================================================
  Widget _buildCmsServicesTab(AppState appState) {
    final services = appState.cmsData?.services ?? [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Form Tambah / Perbarui Layanan
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.layers_rounded, color: Color(0xFFD97706), size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kelola Layanan Unggulan Website',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          'Tampil pada section Layanan di landing page utama',
                          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Baris Kode & Tag
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Kode Unik', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _svcCodeCtrl,
                          decoration: InputDecoration(
                            hintText: 'SP-04',
                            filled: true,
                            fillColor: const Color(0xFFF2F6F4),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tag Kategori', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _svcTagCtrl,
                          decoration: InputDecoration(
                            hintText: 'PEMBERDAYAAN USAHA',
                            filled: true,
                            fillColor: const Color(0xFFF2F6F4),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Nama Layanan
              const Text('Nama / Judul Layanan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _svcTitleCtrl,
                decoration: InputDecoration(
                  hintText: 'Misal: Klinik Bisnis & Sertifikasi Usaha Mikro',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Deskripsi Singkat
              const Text('Deskripsi Layanan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _svcDescCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Pendampingan wirausaha purna buruh migran dari hulu ke hilir...',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Poin Keunggulan 1 & 2
              const Text('Poin Keunggulan 1', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _svcPoint1Ctrl,
                decoration: InputDecoration(
                  hintText: 'Pendampingan NIB dan Sertifikasi Halal Gratis',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 10),

              const Text('Poin Keunggulan 2', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _svcPoint2Ctrl,
                decoration: InputDecoration(
                  hintText: 'Akses permodalan bunga ringan 0.8% flat',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Footer Note
              const Text('Catatan Kaki Layanan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _svcFooterCtrl,
                decoration: InputDecoration(
                  hintText: 'Didampingi Mentor Bersertifikat Kemenkop',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 20),

              // Tombol Simpan Layanan
              if (!_canManageCms)
                _buildReadOnlyNotice('Hanya Admin, Ketua, atau Sekretaris yang dapat mengubah layanan CMS Website.')
              else
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isSavingService ? null : _handleSaveService,
                    icon: _isSavingService
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 20),
                    label: Text(
                      _isSavingService ? 'Menyimpan...' : 'Simpan Layanan Website',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF09A46E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        const Text(
          'Daftar Layanan Website Aktif Saat Ini',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 10),

        if (services.isEmpty)
          const Text('Belum ada layanan website yang tersinkron.')
        else
          ...services.map((s) => _buildServiceCard(s, appState)),
      ],
    );
  }

  Widget _buildServiceCard(dynamic service, AppState appState) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF09A46E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  service.code ?? 'SVC',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF09A46E)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  service.title ?? '',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                ),
              ),
              if (_canManageCms)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                  onPressed: () async {
                    final id = service.id ?? service.code;
                    final res = await appState.deleteWebsiteService(id.toString());
                    if (res['success'] == true) {
                      _showSnack('Layanan ${service.title} berhasil dihapus');
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            service.desc ?? '',
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ========================================================
  // VIEW: TAB 4 - CMS HERO & PENGUMUMAN UTAMA
  // ========================================================
  Widget _buildCmsHeroTab(AppState appState) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.flash_on_rounded, color: Color(0xFF8B5CF6), size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hero Banner & Pengumuman Utama',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          'Headline paling atas yang pertama dilihat pengunjung website',
                          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Badge Header
              const Text('Badge Pengumuman Atas', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _heroBadgeCtrl,
                decoration: InputDecoration(
                  hintText: 'KOPERASI KONSUMEN BERBADAN HUKUM RESMI',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Judul Baris 1
              const Text('Judul Baris 1', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _heroTitle1Ctrl,
                decoration: InputDecoration(
                  hintText: 'Solusi Finansial & Usaha Mandiri',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Highlight Judul Baris 2
              const Text('Kata Kunci Sorotan (Warna Hijau)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _heroHighlightCtrl,
                decoration: InputDecoration(
                  hintText: 'Purna Buruh Migran',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Judul Baris 2 Lanjutan
              const Text('Judul Baris 2 (Lanjutan)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _heroTitle2Ctrl,
                decoration: InputDecoration(
                  hintText: 'Indramayu Bermartabat',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Deskripsi Utama
              const Text('Deskripsi Pengantar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _heroDescCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Wadah gotong royong ekonomi kerakyatan dengan sistem bagi hasil adil...',
                  filled: true,
                  fillColor: const Color(0xFFF2F6F4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // Foto Banner Utama
              const Text('Foto Banner Hero Website', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => _pickImageFor('hero'),
                icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                label: Text(_heroImageUri == null ? 'Pilih Foto Banner Baru' : 'Ganti Foto Banner'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF09A46E),
                  side: const BorderSide(color: Color(0xFF09A46E)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 20),

              // Tombol Simpan Hero
              if (!_canManageCms)
                _buildReadOnlyNotice('Hanya Admin, Ketua, atau Sekretaris yang dapat memperbarui hero banner website.')
              else
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isSavingHero ? null : _handleSaveHero,
                    icon: _isSavingHero
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save_rounded, size: 20),
                    label: Text(
                      _isSavingHero ? 'Menyimpan...' : 'Perbarui Banner Website',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF09A46E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
