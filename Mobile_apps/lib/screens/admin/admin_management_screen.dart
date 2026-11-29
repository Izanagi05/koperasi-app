import 'dart:convert';
import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../services/image_picker_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cms_ai_assistant_sheet.dart';
import '../../widgets/top_notification.dart';
import 'cms_website_panel.dart';

/// Pusat Kelola CMS & Siaran Pengurus Mobile dengan 2 menu utama:
/// 1) `CMS Mobile` (Siaran Notifikasi Push & Kabar/Info Desa Beranda Mobile)
/// 2) `CMS Website` (Seluruh 8 bagian CMS Website setara Website Pengurus)
class AdminManagementScreen extends StatefulWidget {
  final AppState? appState;
  final int initialTab;
  final int? initialMenu;
  final bool isEmbedded;

  const AdminManagementScreen({
    super.key,
    this.appState,
    this.initialTab = 0,
    this.initialMenu,
    this.isEmbedded = false,
  });

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _mobileTabController;
  final ApiService _api = ApiService();
  late AppState _appState;

  // 0 = CMS Mobile, 1 = CMS Website
  late int _activeMenu;
  late String _initialWebsiteSection;
  final GlobalKey<CmsWebsitePanelState> _websitePanelKey =
      GlobalKey<CmsWebsitePanelState>();

  // Data CMS Admin dari GET /api/cms/admin/content
  Map<String, dynamic> _adminCmsData = {};
  bool _isLoadingCms = false;

  // CMS Mobile — Tab 1: Siaran Notifikasi
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();
  String _selectedNotifCategory = 'INFO & PROMO';
  bool _isSendingNotif = false;
  List<Map<String, dynamic>> _broadcastList = [];
  bool _isLoadingBroadcasts = false;

  // CMS Mobile — Tab 2: Kabar & Info Desa (Galeri Mobile)
  final _newsTitleCtrl = TextEditingController();
  final _newsCategoryCtrl = TextEditingController(text: 'KABAR KOPERASI');
  final _newsDateCtrl = TextEditingController();
  final _newsLocationCtrl = TextEditingController(text: 'Indramayu');
  final _newsDescCtrl = TextEditingController();
  final _newsImageUrlCtrl = TextEditingController();
  bool _newsIsFeatured = true;
  bool _isPublishingNews = false;
  String? _editingNewsId;

  @override
  void initState() {
    super.initState();
    _appState = widget.appState ?? AppState();

    // Kompatibilitas backward untuk pemanggil lama (`initialTab` 0..3)
    if (widget.initialMenu != null) {
      _activeMenu = widget.initialMenu!.clamp(0, 1);
      _initialWebsiteSection = 'branding';
    } else if (widget.initialTab >= 2) {
      _activeMenu = 1;
      _initialWebsiteSection = widget.initialTab == 3 ? 'hero' : 'services';
    } else {
      _activeMenu = 0;
      _initialWebsiteSection = 'branding';
    }

    _mobileTabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab == 1 ? 1 : 0,
    );
    _mobileTabController.addListener(_handleMobileTabChanged);

    final now = DateTime.now();
    _newsDateCtrl.text = '${now.day} ${_monthName(now.month)} ${now.year}';

    _seedFallbackCmsFromPublic();
    _fetchBroadcasts();
    _fetchAdminCms();
  }

  void _handleMobileTabChanged() {
    if (mounted && !_mobileTabController.indexIsChanging) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _mobileTabController.removeListener(_handleMobileTabChanged);
    _mobileTabController.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    _newsTitleCtrl.dispose();
    _newsCategoryCtrl.dispose();
    _newsDateCtrl.dispose();
    _newsLocationCtrl.dispose();
    _newsDescCtrl.dispose();
    _newsImageUrlCtrl.dispose();
    super.dispose();
  }

  bool get _canBroadcast => [
    'admin',
    'ketua',
    'sekretaris',
    'bendahara',
  ].contains(_appState.userRole.toLowerCase());

  bool get _canManageCms => [
    'admin',
    'ketua',
    'sekretaris',
  ].contains(_appState.userRole.toLowerCase());

  String _monthName(int month) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return (month >= 1 && month <= 12) ? months[month - 1] : '';
  }

  void _seedFallbackCmsFromPublic() {
    final pub = _appState.cmsData;
    if (pub == null) return;
    _adminCmsData = {
      'branding': {
        'site_title': pub.siteTitle,
        'tagline': pub.tagline,
        'logo_url': pub.logoUrl,
      },
      'hero': {
        'badge': pub.hero.badge,
        'title_line1': pub.hero.titleLine1,
        'title_highlight': pub.hero.titleHighlight,
        'title_line2': pub.hero.titleLine2,
        'description': pub.hero.description,
        'cta_text': pub.hero.ctaText,
        'image_url': pub.hero.imageUrl,
        'member_count_badge': pub.hero.memberCountBadge,
      },
      'about': {
        'badge': pub.about.badge,
        'headline': pub.about.headline,
        'description': pub.about.description,
        'legal_number': pub.about.legalNumber,
        'legal_date': pub.about.legalDate,
        'jurisdiction': pub.about.jurisdiction,
        'foundation_principle': pub.about.foundationPrinciple,
        'vision': pub.about.vision,
        'missions': <Map<String, dynamic>>[],
      },
      'services':
          pub.services
              .map(
                (s) => {
                  'id': s.id,
                  'code': s.code,
                  'tag': s.tag,
                  'title': s.title,
                  'description': s.description,
                  'points': s.points,
                  'footer_note': s.footerNote,
                },
              )
              .toList(),
      'gallery':
          pub.gallery
              .map(
                (g) => {
                  'id': g.id,
                  'title': g.title,
                  'category': g.category,
                  'date': g.date,
                  'location': g.location,
                  'image_url': g.imageUrl,
                  'description': g.description,
                  'is_featured': g.isFeatured,
                },
              )
              .toList(),
      'mobile_news':
          pub.mobileNews
              .map(
                (g) => {
                  'id': g.id,
                  'title': g.title,
                  'category': g.category,
                  'date': g.date,
                  'location': g.location,
                  'image_url': g.imageUrl,
                  'description': g.description,
                  'is_featured': g.isFeatured,
                },
              )
              .toList(),
      'faqs':
          pub.faqs
              .map(
                (f) => {'id': f.id, 'question': f.question, 'answer': f.answer},
              )
              .toList(),
      'contact': {
        'address': pub.contact.address,
        'phone': pub.contact.phone,
        'whatsapp': pub.contact.whatsapp,
        'email': pub.contact.email,
        'operating_hours': pub.contact.operatingHours,
      },
      'officers': <Map<String, dynamic>>[],
    };
  }

  Future<void> _fetchBroadcasts() async {
    if (!mounted) return;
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

  Future<void> _fetchAdminCms() async {
    if (!mounted) return;
    setState(() => _isLoadingCms = true);
    try {
      if (_canManageCms && _api.hasToken) {
        final res = await _api.getAdminCmsContent();
        if (mounted && res['success'] == true && res['data'] is Map) {
          setState(() {
            _adminCmsData = Map<String, dynamic>.from(res['data'] as Map);
            _isLoadingCms = false;
          });
          return;
        }
      }
      await _appState.fetchCmsContent();
      if (mounted) {
        setState(() {
          _seedFallbackCmsFromPublic();
          _isLoadingCms = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingCms = false);
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([_fetchBroadcasts(), _fetchAdminCms()]);
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    if (isError) {
      TopNotification.error(context, message);
    } else {
      TopNotification.success(context, message);
    }
  }

  // ========================================================
  // CMS MOBILE ACTIONS
  // ========================================================

  Future<void> _handleSendNotification() async {
    final title = _notifTitleCtrl.text.trim();
    final body = _notifBodyCtrl.text.trim();

    if (title.isEmpty || body.isEmpty) {
      _notify('Judul dan pesan notifikasi wajib diisi.', isError: true);
      return;
    }

    setState(() => _isSendingNotif = true);

    final res = await _appState.broadcastNotification(
      title: title,
      body: body,
      category: _selectedNotifCategory,
      icon:
          _selectedNotifCategory == 'TRANSAKSI'
              ? 'savings'
              : (_selectedNotifCategory == 'PINJAMAN'
                  ? 'check_circle'
                  : 'campaign'),
    );

    if (!mounted) return;
    setState(() => _isSendingNotif = false);
    if (res['success'] == true) {
      _notifTitleCtrl.clear();
      _notifBodyCtrl.clear();
      _notify('Notifikasi siaran berhasil dikirim ke HP seluruh anggota.');
      await _fetchBroadcasts();
    } else {
      _notify(
        res['message']?.toString() ?? 'Gagal menyiarkan notifikasi.',
        isError: true,
      );
    }
  }

  Future<void> _handleSaveNews() async {
    final title = _newsTitleCtrl.text.trim();
    final category = _newsCategoryCtrl.text.trim();
    final date = _newsDateCtrl.text.trim();
    final desc = _newsDescCtrl.text.trim();

    if (title.isEmpty) {
      _notify('Judul kabar/berita wajib diisi.', isError: true);
      return;
    }

    setState(() => _isPublishingNews = true);

    final imgUrl =
        _newsImageUrlCtrl.text.trim().isNotEmpty
            ? _newsImageUrlCtrl.text.trim()
            : 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800&q=80';

    Map<String, dynamic> res;
    if (_editingNewsId != null && _editingNewsId!.isNotEmpty) {
      res = await _api.updateCmsMobileNews(
        id: _editingNewsId!,
        title: title,
        category: category.isNotEmpty ? category : 'KABAR KOPERASI',
        date: date.isNotEmpty ? date : 'Hari ini',
        location: _newsLocationCtrl.text.trim(),
        imageUrl: imgUrl,
        description: desc,
        isFeatured: _newsIsFeatured,
      );
      if (res['success'] == true) {
        await _appState.fetchCmsContent();
      }
    } else {
      res = await _appState.publishNews(
        title: title,
        category: category.isNotEmpty ? category : 'KABAR KOPERASI',
        date: date.isNotEmpty ? date : 'Hari ini',
        location: _newsLocationCtrl.text.trim(),
        imageUrl: imgUrl,
        description: desc,
        isFeatured: _newsIsFeatured,
      );
    }

    if (!mounted) return;
    setState(() => _isPublishingNews = false);
    if (res['success'] == true) {
      final wasEdit = _editingNewsId != null;
      _resetNewsForm();
      _notify(
        wasEdit
            ? 'Kabar & Info Desa berhasil diperbarui.'
            : 'Kabar & Info Desa berhasil dipublikasikan ke Aplikasi Mobile.',
      );
      await _fetchAdminCms();
    } else {
      _notify(
        res['message']?.toString() ?? 'Gagal menyimpan kabar koperasi.',
        isError: true,
      );
    }
  }

  void _resetNewsForm() {
    final now = DateTime.now();
    setState(() {
      _editingNewsId = null;
      _newsTitleCtrl.clear();
      _newsCategoryCtrl.text = 'KABAR KOPERASI';
      _newsDateCtrl.text = '${now.day} ${_monthName(now.month)} ${now.year}';
      _newsLocationCtrl.text = 'Indramayu';
      _newsDescCtrl.clear();
      _newsImageUrlCtrl.clear();
      _newsIsFeatured = true;
    });
  }

  void _startEditNews(Map<String, dynamic> item) {
    setState(() {
      _editingNewsId = item['id']?.toString();
      _newsTitleCtrl.text = item['title']?.toString() ?? '';
      _newsCategoryCtrl.text = item['category']?.toString() ?? 'KABAR KOPERASI';
      _newsDateCtrl.text = item['date']?.toString() ?? '';
      _newsLocationCtrl.text = item['location']?.toString() ?? 'Indramayu';
      _newsDescCtrl.text = item['description']?.toString() ?? '';
      _newsImageUrlCtrl.text =
          item['image_url']?.toString() ?? item['imageUrl']?.toString() ?? '';
      _newsIsFeatured =
          item['is_featured'] == true || item['isFeatured'] == true;
    });
  }

  Future<void> _pickNewsPhoto() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Pilih Sumber Foto Kabar',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.photo_library_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Galeri HP / File Foto',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final res = await ImagePickerHelper.pickImage(
                        fromCamera: false,
                        maxWidth: 1400,
                        maxHeight: 1400,
                        imageQuality: 82,
                      );
                      if (res != null && mounted) {
                        setState(() => _newsImageUrlCtrl.text = res.dataUri);
                      }
                    },
                  ),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Color(0xFF0284C7),
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Kamera Langsung',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final res = await ImagePickerHelper.pickImage(
                        fromCamera: true,
                        maxWidth: 1400,
                        maxHeight: 1400,
                        imageQuality: 82,
                      );
                      if (res != null && mounted) {
                        setState(() => _newsImageUrlCtrl.text = res.dataUri);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
    );
  }

  List<Map<String, dynamic>> get _mobileNewsItems {
    final raw = _adminCmsData['mobile_news'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  bool get _showAiAssistantFab =>
      (_activeMenu == 0 && _mobileTabController.index == 0)
          ? _canBroadcast
          : _canManageCms;

  Future<void> _openCmsAiAssistant() async {
    String target = 'news';
    String targetLabel = 'Kabar & Info Desa';

    if (_activeMenu == 0) {
      if (_mobileTabController.index == 0) {
        target = 'notification';
        targetLabel = 'Siaran Notifikasi Mobile';
      } else {
        target = 'news';
        targetLabel = 'Kabar & Info Desa';
      }
    } else {
      final sec =
          _websitePanelKey.currentState?.activeSection ??
          _initialWebsiteSection;
      switch (sec) {
        case 'hero':
          target = 'hero';
          targetLabel = 'CMS Website • Hero';
          break;
        case 'services':
          target = 'service';
          targetLabel = 'CMS Website • Layanan';
          break;
        case 'faqs':
          target = 'faq';
          targetLabel = 'CMS Website • FAQ';
          break;
        default:
          target = 'news';
          targetLabel = 'CMS Website • ${sec.toUpperCase()}';
          break;
      }
    }

    final draft = await showCmsAiAssistantSheet(
      context,
      api: _api,
      target: target,
      targetLabel: targetLabel,
    );
    if (draft == null || !mounted) return;

    if (_activeMenu == 0) {
      if (_mobileTabController.index == 0) {
        setState(() {
          if (draft.title.isNotEmpty) _notifTitleCtrl.text = draft.title;
          if (draft.description.isNotEmpty) {
            _notifBodyCtrl.text = draft.description;
          }
          const validCats = ['INFO & PROMO', 'TRANSAKSI', 'PINJAMAN', 'UMUM'];
          if (validCats.contains(draft.category.toUpperCase())) {
            _selectedNotifCategory = draft.category.toUpperCase();
          }
        });
        _notify('Draf siaran notifikasi diterapkan ke form.');
      } else {
        setState(() {
          _editingNewsId = null;
          if (draft.title.isNotEmpty) _newsTitleCtrl.text = draft.title;
          if (draft.category.isNotEmpty) {
            _newsCategoryCtrl.text = draft.category;
          }
          if (draft.location.isNotEmpty) {
            _newsLocationCtrl.text = draft.location;
          }
          if (draft.description.isNotEmpty) {
            _newsDescCtrl.text = draft.description;
          }
          if (draft.imageUrl.isNotEmpty) {
            _newsImageUrlCtrl.text = draft.imageUrl;
          }
        });
        _notify('Draf kabar & foto diterapkan ke form.');
      }
    } else {
      _websitePanelKey.currentState?.applyAiDraft(draft);
    }
  }

  // ========================================================
  // BUILD ROOT SCAFFOLD (2 MENU UTAMA: CMS MOBILE & CMS WEBSITE)
  // ========================================================

  @override
  Widget build(BuildContext context) {
    final officerTitle = _appState.officerTitle;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        automaticallyImplyLeading: false,
        leading:
            widget.isEmbedded
                ? Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Center(
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.web_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                )
                : IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: AppColors.dark,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Flexible(
                  child: Text(
                    'CMS & Siaran',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      officerTitle.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              'Kelola konten Aplikasi Mobile & Website',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refreshAll,
            tooltip: 'Segarkan Data CMS',
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 2 Menu Utama: CMS Mobile | CMS Website
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildPrimaryMenuTab(
                      index: 0,
                      icon: Icons.smartphone_rounded,
                      label: 'CMS Mobile',
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildPrimaryMenuTab(
                      index: 1,
                      icon: Icons.language_rounded,
                      label: 'CMS Website',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

          // Isi Menu Aktif
          Expanded(
            child:
                _activeMenu == 0
                    ? _buildCmsMobileSection()
                    : CmsWebsitePanel(
                      key: _websitePanelKey,
                      appState: _appState,
                      api: _api,
                      canManageCms: _canManageCms,
                      adminContent: _adminCmsData,
                      isLoading: _isLoadingCms,
                      onRefresh: _fetchAdminCms,
                      initialSection: _initialWebsiteSection,
                    ),
          ),
        ],
      ),
      floatingActionButton:
          _showAiAssistantFab
              ? FloatingActionButton.extended(
                onPressed: _openCmsAiAssistant,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                icon: const Icon(Icons.auto_awesome_rounded, size: 19),
                label: const Text(
                  'Asisten Konten',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              )
              : null,
    );
  }

  Widget _buildPrimaryMenuTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final active = _activeMenu == index;
    return InkWell(
      onTap: () => setState(() => _activeMenu = index),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow:
              active
                  ? [
                    BoxShadow(
                      color: AppColors.dark.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 17,
                color: active ? AppColors.primary : AppColors.mutedText,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? AppColors.dark : AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ========================================================
  // MENU 1: CMS MOBILE (SIARAN NOTIFIKASI & KABAR INFO DESA)
  // ========================================================

  Widget _buildCmsMobileSection() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _mobileTabController,
            indicatorColor: AppColors.primary,
            indicatorWeight: 2.5,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.mutedText,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            tabs: const [
              Tab(
                icon: Icon(Icons.campaign_rounded, size: 18),
                text: 'Siaran Notif',
              ),
              Tab(
                icon: Icon(Icons.newspaper_rounded, size: 18),
                text: 'Kabar & Info Desa',
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),
        Expanded(
          child: TabBarView(
            controller: _mobileTabController,
            children: [_buildNotificationTab(), _buildMobileNewsTab()],
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyNotice(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: AppColors.accentDark,
          ),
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

  Widget _buildNotificationTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _fetchBroadcasts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kirim Siaran Notifikasi Mobile',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          Text(
                            'Langsung tampil di layar Notifikasi HP seluruh anggota',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Kategori Siaran',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mutedText,
                  ),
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
                _inputLabel('Judul Notifikasi'),
                const SizedBox(height: 6),
                _textField(
                  controller: _notifTitleCtrl,
                  hint: 'Misal: Pencairan SHU RAT 2026 Dimulai',
                ),
                const SizedBox(height: 14),
                _inputLabel('Pesan Lengkap Pengumuman'),
                const SizedBox(height: 6),
                _textField(
                  controller: _notifBodyCtrl,
                  maxLines: 4,
                  hint: 'Tulis pengumuman yang jelas untuk seluruh anggota...',
                ),
                const SizedBox(height: 14),
                const Text(
                  'Template Cepat:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildTemplateChip(
                        'Dividen SHU',
                        'Bagi Hasil SHU RAT 2026',
                        'Kabar gembira! Pembagian SHU RAT Tahun Buku 2026 telah mulai diproses untuk anggota aktif.',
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
                        'Diharapkan kehadiran seluruh anggota aktif pada RAT Koperasi Peduli Buruh Migran Indramayu.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (!_canBroadcast)
                  _buildReadOnlyNotice(
                    'Peran Pengawas bersifat baca-saja dan tidak dapat mengirim siaran.',
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed:
                          _isSendingNotif ? null : _handleSendNotification,
                      icon:
                          _isSendingNotif
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : const Icon(Icons.campaign_rounded, size: 19),
                      label: Text(
                        _isSendingNotif
                            ? 'Menyiarkan...'
                            : 'Kirim Siaran ke Anggota',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Riwayat Notifikasi Siaran Aktif',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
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
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (_broadcastList.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Center(
                child: Text(
                  'Belum ada riwayat notifikasi siaran.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.lightText),
                ),
              ),
            )
          else
            ..._broadcastList.map(_buildBroadcastItemCard),
        ],
      ),
    );
  }

  Widget _buildMobileNewsTab() {
    final items = _mobileNewsItems;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _fetchAdminCms,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          if (!_canManageCms)
            _buildReadOnlyNotice(
              'Pengelolaan Kabar & Info Desa hanya tersedia untuk Admin, Ketua, dan Sekretaris.',
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.newspaper_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _editingNewsId != null
                                ? 'Edit Kabar & Info Desa'
                                : 'Publikasi Kabar & Info Desa',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          const Text(
                            'Khusus tampil di Beranda Mobile (tidak masuk ke Galeri Website)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_editingNewsId != null)
                      TextButton(
                        onPressed: _resetNewsForm,
                        child: const Text(
                          'Batal Edit',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.alertRed,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _inputLabel('Foto Sampul Kabar'),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _buildThumb(_newsImageUrlCtrl.text, size: 58),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _textField(
                        controller: _newsImageUrlCtrl,
                        hint: 'URL foto atau pilih dari Galeri/Kamera',
                        enabled: _canManageCms,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (_canManageCms) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: _pickNewsPhoto,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Icon(Icons.upload_rounded, size: 18),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _inputLabel('Judul Kabar / Kegiatan'),
                const SizedBox(height: 6),
                _textField(
                  controller: _newsTitleCtrl,
                  hint: 'Misal: Pelatihan Packaging UMKM Purna PMI',
                  enabled: _canManageCms,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _inputLabel('Kategori'),
                          const SizedBox(height: 6),
                          _textField(
                            controller: _newsCategoryCtrl,
                            hint: 'KABAR KOPERASI',
                            enabled: _canManageCms,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _inputLabel('Tanggal'),
                          const SizedBox(height: 6),
                          _textField(
                            controller: _newsDateCtrl,
                            hint: '27 November 2026',
                            enabled: _canManageCms,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _inputLabel('Lokasi'),
                const SizedBox(height: 6),
                _textField(
                  controller: _newsLocationCtrl,
                  hint: 'Indramayu',
                  enabled: _canManageCms,
                ),
                const SizedBox(height: 12),
                _inputLabel('Ringkasan / Isi Kabar'),
                const SizedBox(height: 6),
                _textField(
                  controller: _newsDescCtrl,
                  maxLines: 3,
                  hint:
                      'Tulis detail kegiatan yang akan dibaca anggota di Beranda Mobile...',
                  enabled: _canManageCms,
                ),
                const SizedBox(height: 6),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Tampilkan di Kartu Unggulan Beranda',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    value: _newsIsFeatured,
                    activeThumbColor: AppColors.primary,
                    onChanged:
                        _canManageCms
                            ? (v) => setState(() => _newsIsFeatured = v)
                            : null,
                  ),
                ),
                if (_canManageCms) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: _isPublishingNews ? null : _handleSaveNews,
                      icon:
                          _isPublishingNews
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : Icon(
                                _editingNewsId != null
                                    ? Icons.save_rounded
                                    : Icons.publish_rounded,
                                size: 18,
                              ),
                      label: Text(
                        _isPublishingNews
                            ? 'Menyimpan...'
                            : (_editingNewsId != null
                                ? 'Simpan Perubahan Kabar'
                                : 'Publikasikan Kabar Koperasi'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Daftar Kabar Aktif (${items.length})',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Center(
                child: Text(
                  'Belum ada kabar koperasi yang dipublikasikan.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.lightText),
                ),
              ),
            )
          else
            ...items.map((item) {
              final id = item['id']?.toString() ?? '';
              final title = item['title']?.toString() ?? '-';
              final desc = item['description']?.toString() ?? '';
              final img =
                  item['image_url']?.toString() ??
                  item['imageUrl']?.toString() ??
                  '';
              final featured =
                  item['is_featured'] == true || item['isFeatured'] == true;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildThumb(img, size: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    featured
                                        ? 'UNGGULAN'
                                        : (item['category']?.toString() ??
                                            'KABAR'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (_canManageCms) ...[
                                InkWell(
                                  onTap: () => _startEditNews(item),
                                  borderRadius: BorderRadius.circular(8),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () async {
                                    if (id.isEmpty) return;
                                    final res = await _appState.deleteNews(id);
                                    if (!mounted) return;
                                    if (res['success'] == true) {
                                      _notify('Kabar berhasil dihapus.');
                                      await _fetchAdminCms();
                                    } else {
                                      _notify(
                                        res['message']?.toString() ??
                                            'Gagal menghapus kabar.',
                                        isError: true,
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AppColors.alertRed,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          if (desc.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              desc,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            '${item['date'] ?? ''} • ${item['location'] ?? 'Indramayu'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.lightText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ========================================================
  // SMALL HELPERS
  // ========================================================

  Widget _buildNotifCategoryChip(String label) {
    final isSelected = _selectedNotifCategory == label;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isSelected ? Colors.white : AppColors.mutedText,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surfaceMuted,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.cardBorder,
      ),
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
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
      backgroundColor: AppColors.primaryLight,
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  category,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$time • $author',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.lightText,
                  ),
                ),
              ),
              if (_canBroadcast && id.isNotEmpty)
                InkWell(
                  onTap: () async {
                    final res = await _appState.deleteBroadcastNotification(id);
                    if (!mounted) return;
                    if (res['success'] == true) {
                      _notify('Riwayat siaran berhasil dihapus.');
                      await _fetchBroadcasts();
                    } else {
                      _notify(
                        res['message']?.toString() ?? 'Gagal menghapus siaran.',
                        isError: true,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.alertRed,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              body,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.mutedText,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThumb(String rawUrl, {double size = 54}) {
    final trimmed = rawUrl.trim();
    Widget child;
    if (trimmed.startsWith('data:image')) {
      try {
        final commaIdx = trimmed.indexOf(',');
        final b64 = commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
        child = Image.memory(
          base64Decode(b64.replaceAll(RegExp(r'\s+'), '')),
          fit: BoxFit.cover,
          errorBuilder:
              (_, __, ___) => const Icon(
                Icons.image_outlined,
                color: AppColors.lightText,
                size: 22,
              ),
        );
      } catch (_) {
        child = const Icon(
          Icons.image_outlined,
          color: AppColors.lightText,
          size: 22,
        );
      }
    } else if (trimmed.isNotEmpty) {
      child = Image.network(
        _api.resolveMediaUrl(trimmed),
        fit: BoxFit.cover,
        errorBuilder:
            (_, __, ___) => const Icon(
              Icons.image_outlined,
              color: AppColors.lightText,
              size: 22,
            ),
      );
    } else {
      child = const Icon(
        Icons.image_outlined,
        color: AppColors.lightText,
        size: 22,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        color: AppColors.surfaceMuted,
        alignment: Alignment.center,
        child: child,
      ),
    );
  }

  Widget _inputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.mutedText,
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    String? hint,
    int maxLines = 1,
    bool enabled = true,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      enabled: enabled,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 13, color: AppColors.dark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.lightText),
        filled: true,
        fillColor: AppColors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
