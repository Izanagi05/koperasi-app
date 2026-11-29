import 'dart:convert';
import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../services/image_picker_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cms_ai_assistant_sheet.dart';
import '../../widgets/top_notification.dart';

/// Panel penuh CMS Website yang menyamakan seluruh 8 bagian CMS pada Website Pengurus:
/// Branding, Hero, Tentang & Misi, Layanan, Galeri, Pengurus, Kontak, dan FAQ.
class CmsWebsitePanel extends StatefulWidget {
  final AppState appState;
  final ApiService api;
  final bool canManageCms;
  final Map<String, dynamic> adminContent;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final String initialSection;

  const CmsWebsitePanel({
    super.key,
    required this.appState,
    required this.api,
    required this.canManageCms,
    required this.adminContent,
    required this.isLoading,
    required this.onRefresh,
    this.initialSection = 'branding',
  });

  @override
  State<CmsWebsitePanel> createState() => CmsWebsitePanelState();
}

class CmsWebsitePanelState extends State<CmsWebsitePanel> {
  static const List<Map<String, dynamic>> _sections = [
    {'id': 'branding', 'label': 'Branding', 'icon': Icons.palette_outlined},
    {'id': 'hero', 'label': 'Hero', 'icon': Icons.web_outlined},
    {'id': 'about', 'label': 'Tentang & Misi', 'icon': Icons.info_outline_rounded},
    {'id': 'services', 'label': 'Layanan', 'icon': Icons.grid_view_rounded},
    {'id': 'gallery', 'label': 'Galeri', 'icon': Icons.photo_library_outlined},
    {'id': 'officers', 'label': 'Pengurus', 'icon': Icons.groups_outlined},
    {'id': 'contact', 'label': 'Kontak', 'icon': Icons.location_on_outlined},
    {'id': 'faqs', 'label': 'FAQ', 'icon': Icons.help_outline_rounded},
  ];

  late String _activeSection;
  bool _isSaving = false;

  // Branding controllers
  final _brandSiteTitleCtrl = TextEditingController();
  final _brandTaglineCtrl = TextEditingController();
  final _brandLogoUrlCtrl = TextEditingController();
  final _brandFaviconUrlCtrl = TextEditingController();

  // Hero controllers
  final _heroBadgeCtrl = TextEditingController();
  final _heroLine1Ctrl = TextEditingController();
  final _heroHighlightCtrl = TextEditingController();
  final _heroLine2Ctrl = TextEditingController();
  final _heroDescCtrl = TextEditingController();
  final _heroCtaCtrl = TextEditingController();
  final _heroMemberBadgeCtrl = TextEditingController();
  final _heroTaglineBadgeCtrl = TextEditingController();
  final _heroImageUrlCtrl = TextEditingController();

  // About controllers
  final _aboutBadgeCtrl = TextEditingController();
  final _aboutHeadlineCtrl = TextEditingController();
  final _aboutDescCtrl = TextEditingController();
  final _aboutImageUrlCtrl = TextEditingController();
  final _aboutImageCaptionCtrl = TextEditingController();
  final _aboutLegalNumberCtrl = TextEditingController();
  final _aboutLegalDateCtrl = TextEditingController();
  final _aboutJurisdictionCtrl = TextEditingController();
  final _aboutPrincipleCtrl = TextEditingController();
  final _aboutVisionCtrl = TextEditingController();

  // Contact controllers
  final _contactAddressCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _contactWhatsappCtrl = TextEditingController();
  final _contactEmailCtrl = TextEditingController();
  final _contactHoursCtrl = TextEditingController();
  final _contactMapsUrlCtrl = TextEditingController();
  final _contactMapTitleCtrl = TextEditingController();
  final _contactMapAddressCtrl = TextEditingController();
  final _contactLatCtrl = TextEditingController();
  final _contactLngCtrl = TextEditingController();
  final _contactZoomCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _activeSection = _sections.any((s) => s['id'] == widget.initialSection)
        ? widget.initialSection
        : 'branding';
    _hydrateFromContent(widget.adminContent);
  }

  @override
  void didUpdateWidget(covariant CmsWebsitePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adminContent != widget.adminContent) {
      _hydrateFromContent(widget.adminContent);
    }
  }

  @override
  void dispose() {
    _brandSiteTitleCtrl.dispose();
    _brandTaglineCtrl.dispose();
    _brandLogoUrlCtrl.dispose();
    _brandFaviconUrlCtrl.dispose();
    _heroBadgeCtrl.dispose();
    _heroLine1Ctrl.dispose();
    _heroHighlightCtrl.dispose();
    _heroLine2Ctrl.dispose();
    _heroDescCtrl.dispose();
    _heroCtaCtrl.dispose();
    _heroMemberBadgeCtrl.dispose();
    _heroTaglineBadgeCtrl.dispose();
    _heroImageUrlCtrl.dispose();
    _aboutBadgeCtrl.dispose();
    _aboutHeadlineCtrl.dispose();
    _aboutDescCtrl.dispose();
    _aboutImageUrlCtrl.dispose();
    _aboutImageCaptionCtrl.dispose();
    _aboutLegalNumberCtrl.dispose();
    _aboutLegalDateCtrl.dispose();
    _aboutJurisdictionCtrl.dispose();
    _aboutPrincipleCtrl.dispose();
    _aboutVisionCtrl.dispose();
    _contactAddressCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _contactWhatsappCtrl.dispose();
    _contactEmailCtrl.dispose();
    _contactHoursCtrl.dispose();
    _contactMapsUrlCtrl.dispose();
    _contactMapTitleCtrl.dispose();
    _contactMapAddressCtrl.dispose();
    _contactLatCtrl.dispose();
    _contactLngCtrl.dispose();
    _contactZoomCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is! List) return <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  String _str(Map<String, dynamic> m, String key, [String fallback = '']) {
    final val = m[key];
    if (val == null) return fallback;
    final text = val.toString();
    return text.isNotEmpty ? text : fallback;
  }

  void _hydrateFromContent(Map<String, dynamic> content) {
    final pub = widget.appState.cmsData;

    final branding = _asMap(content['branding']);
    _brandSiteTitleCtrl.text = _str(
      branding,
      'site_title',
      pub?.siteTitle ?? 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu',
    );
    _brandTaglineCtrl.text = _str(
      branding,
      'tagline',
      pub?.tagline ?? 'Perkumpulan Indonesia untuk Buruh Migran Berdaulat',
    );
    _brandLogoUrlCtrl.text = _str(
      branding,
      'logo_url',
      pub?.logoUrl ?? '/assets/logo.png',
    );
    _brandFaviconUrlCtrl.text = _str(
      branding,
      'favicon_url',
      '/assets/logo.png',
    );

    final hero = _asMap(content['hero']);
    _heroBadgeCtrl.text = _str(
      hero,
      'badge',
      pub?.hero.badge ?? 'Koperasi Konsumen Berizin Akta No. 29 tanggal 17 Mei 2023',
    );
    _heroLine1Ctrl.text = _str(hero, 'title_line1', pub?.hero.titleLine1 ?? '');
    _heroHighlightCtrl.text = _str(
      hero,
      'title_highlight',
      pub?.hero.titleHighlight ?? '',
    );
    _heroLine2Ctrl.text = _str(hero, 'title_line2', pub?.hero.titleLine2 ?? '');
    _heroDescCtrl.text = _str(hero, 'description', pub?.hero.description ?? '');
    _heroCtaCtrl.text = _str(
      hero,
      'cta_text',
      pub?.hero.ctaText ?? 'Daftar Calon Anggota',
    );
    _heroMemberBadgeCtrl.text = _str(
      hero,
      'member_count_badge',
      pub?.hero.memberCountBadge ?? '48 Anggota DESBUMI',
    );
    _heroTaglineBadgeCtrl.text = _str(
      hero,
      'tagline_badge',
      'Pemberdayaan Purna PMI & Desa',
    );
    _heroImageUrlCtrl.text = _str(hero, 'image_url', pub?.hero.imageUrl ?? '');

    final about = _asMap(content['about']);
    _aboutBadgeCtrl.text = _str(about, 'badge', pub?.about.badge ?? '( Tentang Kami )');
    _aboutHeadlineCtrl.text = _str(about, 'headline', pub?.about.headline ?? '');
    _aboutDescCtrl.text = _str(about, 'description', pub?.about.description ?? '');
    _aboutImageUrlCtrl.text = _str(about, 'image_url', '');
    _aboutImageCaptionCtrl.text = _str(
      about,
      'image_caption',
      'Akta Pendirian No. 29 Tanggal 17 Mei 2023',
    );
    _aboutLegalNumberCtrl.text = _str(
      about,
      'legal_number',
      pub?.about.legalNumber ?? 'Akta Pendirian Nomor 29',
    );
    _aboutLegalDateCtrl.text = _str(
      about,
      'legal_date',
      pub?.about.legalDate ?? '17 Mei 2023',
    );
    _aboutJurisdictionCtrl.text = _str(
      about,
      'jurisdiction',
      pub?.about.jurisdiction ?? 'Desa Juntinyuat, Kec. Juntinyuat, Kab. Indramayu',
    );
    _aboutPrincipleCtrl.text = _str(
      about,
      'foundation_principle',
      pub?.about.foundationPrinciple ?? 'Pancasila, UUD 1945 & Asas Kekeluargaan',
    );
    _aboutVisionCtrl.text = _str(about, 'vision', pub?.about.vision ?? '');

    final contact = _asMap(content['contact']);
    _contactAddressCtrl.text = _str(contact, 'address', pub?.contact.address ?? '');
    _contactPhoneCtrl.text = _str(contact, 'phone', pub?.contact.phone ?? '');
    _contactWhatsappCtrl.text = _str(contact, 'whatsapp', pub?.contact.whatsapp ?? '');
    _contactEmailCtrl.text = _str(contact, 'email', pub?.contact.email ?? '');
    _contactHoursCtrl.text = _str(
      contact,
      'operating_hours',
      pub?.contact.operatingHours ?? 'Senin - Jumat: 08:30 - 16:00 WIB',
    );
    _contactMapsUrlCtrl.text = _str(contact, 'google_maps_url', '');
    _contactMapTitleCtrl.text = _str(
      contact,
      'map_title',
      _str(contact, 'mapTitle', 'Kantor Koperasi Peduli Buruh Migran'),
    );
    _contactMapAddressCtrl.text = _str(
      contact,
      'map_address',
      _str(contact, 'mapAddress', _contactAddressCtrl.text),
    );
    _contactLatCtrl.text = contact['latitude']?.toString() ?? '-6.4633';
    _contactLngCtrl.text = contact['longitude']?.toString() ?? '108.4527';
    _contactZoomCtrl.text = contact['zoom']?.toString() ?? '16';
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    if (isError) {
      TopNotification.error(context, message);
    } else {
      TopNotification.success(context, message);
    }
  }

  Future<void> _syncAfterMutation() async {
    await widget.onRefresh();
    await widget.appState.fetchCmsContent();
  }

  Future<void> _pickImageInto(void Function(String dataUri) onPicked) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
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
                'Pilih Sumber Gambar',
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
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Otomatis dikompres maks. 5 MB',
                  style: TextStyle(fontSize: 11.5, color: AppColors.mutedText),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await ImagePickerHelper.pickImage(
                    fromCamera: false,
                    maxWidth: 1600,
                    maxHeight: 1600,
                    imageQuality: 82,
                  );
                  if (res != null && mounted) {
                    onPicked(res.dataUri);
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
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Ambil foto baru langsung dari perangkat',
                  style: TextStyle(fontSize: 11.5, color: AppColors.mutedText),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await ImagePickerHelper.pickImage(
                    fromCamera: true,
                    maxWidth: 1600,
                    maxHeight: 1600,
                    imageQuality: 82,
                  );
                  if (res != null && mounted) {
                    onPicked(res.dataUri);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ========================================================
  // SAVE HANDLERS (SINGLETON SECTIONS)
  // ========================================================

  Future<void> _saveBranding() async {
    if (_brandLogoUrlCtrl.text.trim().isEmpty) {
      _notify('URL atau gambar logo wajib diisi.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    final res = await widget.api.updateCmsBranding(
      logoUrl: _brandLogoUrlCtrl.text.trim(),
      siteTitle: _brandSiteTitleCtrl.text.trim(),
      tagline: _brandTaglineCtrl.text.trim(),
      faviconUrl: _brandFaviconUrlCtrl.text.trim().isNotEmpty
          ? _brandFaviconUrlCtrl.text.trim()
          : null,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (res['success'] == true) {
      _notify(res['message']?.toString() ?? 'Branding website diperbarui.');
      await _syncAfterMutation();
    } else {
      _notify(res['message']?.toString() ?? 'Gagal memperbarui branding.', isError: true);
    }
  }

  Future<void> _saveHero() async {
    if (_heroBadgeCtrl.text.trim().isEmpty ||
        _heroLine1Ctrl.text.trim().isEmpty ||
        _heroHighlightCtrl.text.trim().isEmpty ||
        _heroLine2Ctrl.text.trim().isEmpty ||
        _heroDescCtrl.text.trim().isEmpty ||
        _heroCtaCtrl.text.trim().isEmpty ||
        _heroImageUrlCtrl.text.trim().isEmpty) {
      _notify('Lengkapi seluruh kolom utama Hero dan foto banner.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    final res = await widget.api.updateCmsHero(
      badge: _heroBadgeCtrl.text.trim(),
      titleLine1: _heroLine1Ctrl.text.trim(),
      titleHighlight: _heroHighlightCtrl.text.trim(),
      titleLine2: _heroLine2Ctrl.text.trim(),
      description: _heroDescCtrl.text.trim(),
      ctaText: _heroCtaCtrl.text.trim(),
      imageUrl: _heroImageUrlCtrl.text.trim(),
      memberCountBadge: _heroMemberBadgeCtrl.text.trim(),
      taglineBadge: _heroTaglineBadgeCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (res['success'] == true) {
      _notify(res['message']?.toString() ?? 'Hero website berhasil diperbarui.');
      await _syncAfterMutation();
    } else {
      _notify(res['message']?.toString() ?? 'Gagal memperbarui hero.', isError: true);
    }
  }

  Future<void> _saveAbout() async {
    if (_aboutHeadlineCtrl.text.trim().isEmpty ||
        _aboutDescCtrl.text.trim().isEmpty ||
        _aboutVisionCtrl.text.trim().isEmpty ||
        _aboutLegalNumberCtrl.text.trim().isEmpty ||
        _aboutLegalDateCtrl.text.trim().isEmpty ||
        _aboutJurisdictionCtrl.text.trim().isEmpty ||
        _aboutPrincipleCtrl.text.trim().isEmpty) {
      _notify('Lengkapi judul, deskripsi, legalitas, dan visi koperasi.', isError: true);
      return;
    }
    final resolvedImg = _aboutImageUrlCtrl.text.trim().isNotEmpty
        ? _aboutImageUrlCtrl.text.trim()
        : 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=1200&auto=format&fit=crop&q=80';
    final resolvedCaption = _aboutImageCaptionCtrl.text.trim().isNotEmpty
        ? _aboutImageCaptionCtrl.text.trim()
        : 'Kegiatan Koperasi Desa Peduli Buruh Migran';

    setState(() => _isSaving = true);
    final res = await widget.api.updateCmsAbout(
      badge: _aboutBadgeCtrl.text.trim(),
      headline: _aboutHeadlineCtrl.text.trim(),
      description: _aboutDescCtrl.text.trim(),
      imageUrl: resolvedImg,
      imageCaption: resolvedCaption,
      legalNumber: _aboutLegalNumberCtrl.text.trim(),
      legalDate: _aboutLegalDateCtrl.text.trim(),
      jurisdiction: _aboutJurisdictionCtrl.text.trim(),
      foundationPrinciple: _aboutPrincipleCtrl.text.trim(),
      vision: _aboutVisionCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (res['success'] == true) {
      _notify(res['message']?.toString() ?? 'Tentang Kami berhasil diperbarui.');
      await _syncAfterMutation();
    } else {
      _notify(res['message']?.toString() ?? 'Gagal memperbarui Tentang Kami.', isError: true);
    }
  }

  Future<void> _saveContact() async {
    if (_contactAddressCtrl.text.trim().isEmpty ||
        _contactPhoneCtrl.text.trim().isEmpty ||
        _contactWhatsappCtrl.text.trim().isEmpty ||
        _contactEmailCtrl.text.trim().isEmpty ||
        _contactHoursCtrl.text.trim().isEmpty) {
      _notify('Alamat, telepon, WhatsApp, email, dan jam layanan wajib diisi.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    final res = await widget.api.updateCmsContact(
      address: _contactAddressCtrl.text.trim(),
      phone: _contactPhoneCtrl.text.trim(),
      whatsapp: _contactWhatsappCtrl.text.trim(),
      email: _contactEmailCtrl.text.trim(),
      operatingHours: _contactHoursCtrl.text.trim(),
      googleMapsUrl: _contactMapsUrlCtrl.text.trim(),
      mapTitle: _contactMapTitleCtrl.text.trim(),
      mapAddress: _contactMapAddressCtrl.text.trim(),
      latitude: double.tryParse(_contactLatCtrl.text.trim()),
      longitude: double.tryParse(_contactLngCtrl.text.trim()),
      zoom: int.tryParse(_contactZoomCtrl.text.trim()),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (res['success'] == true) {
      _notify(res['message']?.toString() ?? 'Informasi kontak diperbarui.');
      await _syncAfterMutation();
    } else {
      _notify(res['message']?.toString() ?? 'Gagal memperbarui kontak.', isError: true);
    }
  }

  // ========================================================
  // CRUD SHEETS (MISSIONS, SERVICES, GALLERY, OFFICERS, FAQS)
  // ========================================================

  Future<void> _openMissionSheet({Map<String, dynamic>? item}) async {
    final isEdit = item != null;
    final about = _asMap(widget.adminContent['about']);
    final currentCount = _asList(about['missions']).length;
    final numCtrl = TextEditingController(
      text: item?['num_label']?.toString() ??
          (currentCount + 1).toString().padLeft(2, '0'),
    );
    final titleCtrl = TextEditingController(text: item?['title']?.toString() ?? '');
    final tagCtrl = TextEditingController(
      text: item?['tag']?.toString() ?? 'Tata Kelola Amanah',
    );
    final descCtrl = TextEditingController(
      text: item?['description']?.toString() ?? '',
    );
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHeader(ctx, isEdit ? 'Edit Butir Misi' : 'Tambah Butir Misi'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: _field('Nomor', numCtrl, hint: '01'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field('Label / Tag', tagCtrl, hint: 'Kemandirian Finansial'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Judul Misi', titleCtrl, hint: 'Contoh: Profesionalisme Pengelola'),
                  const SizedBox(height: 12),
                  _field('Deskripsi Misi', descCtrl, maxLines: 3, hint: 'Uraian misi koperasi...'),
                  const SizedBox(height: 18),
                  _primaryButton(
                    label: isEdit ? 'Simpan Perubahan' : 'Tambah Misi',
                    loading: submitting,
                    onPressed: () async {
                      if (numCtrl.text.trim().isEmpty ||
                          titleCtrl.text.trim().isEmpty ||
                          descCtrl.text.trim().isEmpty ||
                          tagCtrl.text.trim().isEmpty) {
                        _notify('Semua kolom misi wajib diisi.', isError: true);
                        return;
                      }
                      setS(() => submitting = true);
                      final res = isEdit
                          ? await widget.api.updateCmsMission(
                              id: item['id'].toString(),
                              numLabel: numCtrl.text.trim(),
                              title: titleCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              tag: tagCtrl.text.trim(),
                            )
                          : await widget.api.postCmsMission(
                              numLabel: numCtrl.text.trim(),
                              title: titleCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              tag: tagCtrl.text.trim(),
                            );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res['success'] == true) {
                        _notify(res['message']?.toString() ?? 'Misi tersimpan.');
                        await _syncAfterMutation();
                      } else {
                        _notify(res['message']?.toString() ?? 'Gagal menyimpan misi.', isError: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openServiceSheet({
    Map<String, dynamic>? item,
    bool isNewFromDraft = false,
  }) async {
    final isEdit = item != null && !isNewFromDraft;
    final currentServices = _asList(widget.adminContent['services']);
    final codeCtrl = TextEditingController(
      text: item?['code']?.toString() ??
          'SP-${(currentServices.length + 1).toString().padLeft(2, '0')}',
    );
    final tagCtrl = TextEditingController(
      text: item?['tag']?.toString() ?? 'LAYANAN KOPERASI',
    );
    final titleCtrl = TextEditingController(text: item?['title']?.toString() ?? '');
    final descCtrl = TextEditingController(
      text: item?['description']?.toString() ?? item?['desc']?.toString() ?? '',
    );
    final existingPoints = (item?['points'] is List)
        ? (item!['points'] as List).map((e) => e.toString()).join('\n')
        : '';
    final pointsCtrl = TextEditingController(text: existingPoints);
    final footerCtrl = TextEditingController(
      text: item?['footer_note']?.toString() ?? item?['footerNote']?.toString() ?? '',
    );
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHeader(ctx, isEdit ? 'Edit Layanan Website' : 'Tambah Layanan Website'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 100,
                        child: _field('Kode', codeCtrl, hint: 'SP-01'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field('Tag Kategori', tagCtrl, hint: 'SIMPAN PINJAM'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Judul Layanan', titleCtrl, hint: 'Simpanan Pokok & Wajib'),
                  const SizedBox(height: 12),
                  _field('Deskripsi', descCtrl, maxLines: 3, hint: 'Penjelasan layanan...'),
                  const SizedBox(height: 12),
                  _field(
                    'Poin Keunggulan (1 baris = 1 poin)',
                    pointsCtrl,
                    maxLines: 3,
                    hint: 'Proses cepat\nTransparan via aplikasi',
                  ),
                  const SizedBox(height: 12),
                  _field('Catatan Kaki (Opsional)', footerCtrl, hint: 'Keterangan tambahan'),
                  const SizedBox(height: 18),
                  _primaryButton(
                    label: isEdit ? 'Simpan Layanan' : 'Tambah Layanan',
                    loading: submitting,
                    onPressed: () async {
                      if (codeCtrl.text.trim().isEmpty ||
                          tagCtrl.text.trim().isEmpty ||
                          titleCtrl.text.trim().isEmpty ||
                          descCtrl.text.trim().isEmpty) {
                        _notify('Kode, tag, judul, dan deskripsi layanan wajib diisi.', isError: true);
                        return;
                      }
                      final pts = pointsCtrl.text
                          .split('\n')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();
                      setS(() => submitting = true);
                      final res = isEdit
                          ? await widget.api.updateCmsService(
                              id: item['id'].toString(),
                              code: codeCtrl.text.trim(),
                              tag: tagCtrl.text.trim(),
                              title: titleCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              points: pts,
                              footerNote: footerCtrl.text.trim(),
                            )
                          : await widget.api.postCmsService(
                              code: codeCtrl.text.trim(),
                              tag: tagCtrl.text.trim(),
                              title: titleCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              points: pts,
                              footerNote: footerCtrl.text.trim(),
                            );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res['success'] == true) {
                        _notify(res['message']?.toString() ?? 'Layanan tersimpan.');
                        await _syncAfterMutation();
                      } else {
                        _notify(res['message']?.toString() ?? 'Gagal menyimpan layanan.', isError: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openGallerySheet({
    Map<String, dynamic>? item,
    bool isNewFromDraft = false,
  }) async {
    final isEdit = item != null && !isNewFromDraft;
    final now = DateTime.now();
    final titleCtrl = TextEditingController(text: item?['title']?.toString() ?? '');
    final catCtrl = TextEditingController(
      text: item?['category']?.toString() ?? 'Kegiatan Desa',
    );
    final dateCtrl = TextEditingController(
      text: item?['date']?.toString() ?? '${now.day}/${now.month}/${now.year}',
    );
    final locCtrl = TextEditingController(
      text: item?['location']?.toString() ?? 'Indramayu',
    );
    final imgCtrl = TextEditingController(
      text: item?['image_url']?.toString() ?? item?['imageUrl']?.toString() ?? '',
    );
    final descCtrl = TextEditingController(
      text: item?['description']?.toString() ?? '',
    );
    bool isFeatured = item?['is_featured'] == true || item?['isFeatured'] == true;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHeader(ctx, isEdit ? 'Edit Galeri Website' : 'Tambah Foto Galeri'),
                  const SizedBox(height: 12),
                  _imageFieldSection(
                    label: 'Foto Kegiatan',
                    controller: imgCtrl,
                    onPick: () => _pickImageInto((uri) {
                      setS(() => imgCtrl.text = uri);
                    }),
                  ),
                  const SizedBox(height: 12),
                  _field('Judul Kegiatan', titleCtrl, hint: 'Pelatihan UMKM Anggota DESBUMI'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _field('Kategori', catCtrl, hint: 'Kegiatan Desa')),
                      const SizedBox(width: 10),
                      Expanded(child: _field('Tanggal', dateCtrl, hint: '27 Nov 2026')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Lokasi', locCtrl, hint: 'Desa Juntinyuat, Indramayu'),
                  const SizedBox(height: 12),
                  _field('Deskripsi', descCtrl, maxLines: 3, hint: 'Ceritakan kegiatan koperasi...'),
                  const SizedBox(height: 8),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Jadikan Unggulan (Featured)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      value: isFeatured,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setS(() => isFeatured = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _primaryButton(
                    label: isEdit ? 'Simpan Perubahan' : 'Publikasikan Galeri',
                    loading: submitting,
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty || dateCtrl.text.trim().isEmpty) {
                        _notify('Judul dan tanggal galeri wajib diisi.', isError: true);
                        return;
                      }
                      final resolvedImg = imgCtrl.text.trim().isNotEmpty
                          ? imgCtrl.text.trim()
                          : 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800&q=80';
                      setS(() => submitting = true);
                      final res = isEdit
                          ? await widget.api.updateCmsGallery(
                              id: item['id'].toString(),
                              title: titleCtrl.text.trim(),
                              category: catCtrl.text.trim(),
                              date: dateCtrl.text.trim(),
                              location: locCtrl.text.trim(),
                              imageUrl: resolvedImg,
                              description: descCtrl.text.trim(),
                              isFeatured: isFeatured,
                            )
                          : await widget.api.postCmsGallery(
                              title: titleCtrl.text.trim(),
                              category: catCtrl.text.trim(),
                              date: dateCtrl.text.trim(),
                              location: locCtrl.text.trim(),
                              imageUrl: resolvedImg,
                              description: descCtrl.text.trim(),
                              isFeatured: isFeatured,
                            );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res['success'] == true) {
                        _notify(res['message']?.toString() ?? 'Galeri tersimpan.');
                        await _syncAfterMutation();
                      } else {
                        _notify(res['message']?.toString() ?? 'Gagal menyimpan galeri.', isError: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openOfficerSheet({Map<String, dynamic>? item}) async {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: item?['fullName']?.toString() ?? '');
    final posCtrl = TextEditingController(text: item?['positionTitle']?.toString() ?? '');
    final roleTagCtrl = TextEditingController(
      text: item?['roleTag']?.toString() ?? 'Pengurus Operasional',
    );
    final dutyCtrl = TextEditingController(text: item?['duty']?.toString() ?? '');
    final skCtrl = TextEditingController(text: item?['skNumber']?.toString() ?? '');
    final startCtrl = TextEditingController(
      text: item?['termStartYear']?.toString() ?? '2023',
    );
    final endCtrl = TextEditingController(
      text: item?['termEndYear']?.toString() ?? '2028',
    );
    final avatarCtrl = TextEditingController(text: item?['avatarUrl']?.toString() ?? '');
    String selectedRole = item?['role']?.toString() ?? 'pengurus';
    const validRoles = ['ketua', 'sekretaris', 'bendahara', 'pengawas', 'pengurus'];
    if (!validRoles.contains(selectedRole)) selectedRole = 'pengurus';
    bool isPublic = item?['isPublicDisplayed'] != false;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHeader(ctx, isEdit ? 'Edit Pengurus Website' : 'Tambah Pengurus Website'),
                  const SizedBox(height: 12),
                  _imageFieldSection(
                    label: 'Foto Profil Pengurus (Opsional)',
                    controller: avatarCtrl,
                    onPick: () => _pickImageInto((uri) {
                      setS(() => avatarCtrl.text = uri);
                    }),
                  ),
                  const SizedBox(height: 12),
                  _field('Nama Lengkap', nameCtrl, hint: 'Nama pengurus koperasi'),
                  const SizedBox(height: 12),
                  _field('Jabatan Tampil', posCtrl, hint: 'Ketua Koperasi / Bendahara'),
                  const SizedBox(height: 12),
                  const Text(
                    'Peran Struktural',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: validRoles.map((role) {
                      final active = selectedRole == role;
                      return ChoiceChip(
                        label: Text(
                          role[0].toUpperCase() + role.substring(1),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : AppColors.textMain,
                          ),
                        ),
                        selected: active,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceMuted,
                        side: BorderSide(
                          color: active ? AppColors.primary : AppColors.cardBorder,
                        ),
                        onSelected: (_) => setS(() => selectedRole = role),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  _field('Tag Peran', roleTagCtrl, hint: 'Pimpinan Umum / Pengawas'),
                  const SizedBox(height: 12),
                  _field('Tugas & Tanggung Jawab', dutyCtrl, maxLines: 2, hint: 'Ringkasan tugas...'),
                  const SizedBox(height: 12),
                  _field('Nomor SK', skCtrl, hint: 'SK-01/KOP-DESBUMI/2023'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          'Mulai Jabatan',
                          startCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field(
                          'Akhir Jabatan',
                          endCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Tampilkan di Website Publik',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      value: isPublic,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setS(() => isPublic = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _primaryButton(
                    label: isEdit ? 'Simpan Pengurus' : 'Tambah Pengurus',
                    loading: submitting,
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty || posCtrl.text.trim().isEmpty) {
                        _notify('Nama lengkap dan jabatan wajib diisi.', isError: true);
                        return;
                      }
                      setS(() => submitting = true);
                      final res = isEdit
                          ? await widget.api.updateCmsOfficer(
                              id: item['id'].toString(),
                              fullName: nameCtrl.text.trim(),
                              positionTitle: posCtrl.text.trim(),
                              role: selectedRole,
                              roleTag: roleTagCtrl.text.trim(),
                              avatarUrl: avatarCtrl.text.trim().isNotEmpty
                                  ? avatarCtrl.text.trim()
                                  : null,
                              duty: dutyCtrl.text.trim(),
                              skNumber: skCtrl.text.trim(),
                              termStartYear: int.tryParse(startCtrl.text.trim()),
                              termEndYear: int.tryParse(endCtrl.text.trim()),
                              isPublicDisplayed: isPublic,
                            )
                          : await widget.api.postCmsOfficer(
                              fullName: nameCtrl.text.trim(),
                              positionTitle: posCtrl.text.trim(),
                              role: selectedRole,
                              roleTag: roleTagCtrl.text.trim(),
                              avatarUrl: avatarCtrl.text.trim().isNotEmpty
                                  ? avatarCtrl.text.trim()
                                  : null,
                              duty: dutyCtrl.text.trim(),
                              skNumber: skCtrl.text.trim(),
                              termStartYear: int.tryParse(startCtrl.text.trim()),
                              termEndYear: int.tryParse(endCtrl.text.trim()),
                              isPublicDisplayed: isPublic,
                            );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res['success'] == true) {
                        _notify(res['message']?.toString() ?? 'Data pengurus tersimpan.');
                        await _syncAfterMutation();
                      } else {
                        _notify(res['message']?.toString() ?? 'Gagal menyimpan pengurus.', isError: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openFaqSheet({
    Map<String, dynamic>? item,
    bool isNewFromDraft = false,
  }) async {
    final isEdit = item != null && !isNewFromDraft;
    final qCtrl = TextEditingController(text: item?['question']?.toString() ?? '');
    final aCtrl = TextEditingController(text: item?['answer']?.toString() ?? '');
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHeader(ctx, isEdit ? 'Edit FAQ Website' : 'Tambah FAQ Website'),
                  const SizedBox(height: 12),
                  _field('Pertanyaan', qCtrl, maxLines: 2, hint: 'Bagaimana cara mendaftar anggota?'),
                  const SizedBox(height: 12),
                  _field('Jawaban', aCtrl, maxLines: 4, hint: 'Tulis jawaban yang jelas...'),
                  const SizedBox(height: 18),
                  _primaryButton(
                    label: isEdit ? 'Simpan FAQ' : 'Tambah FAQ',
                    loading: submitting,
                    onPressed: () async {
                      if (qCtrl.text.trim().isEmpty || aCtrl.text.trim().isEmpty) {
                        _notify('Pertanyaan dan jawaban wajib diisi.', isError: true);
                        return;
                      }
                      setS(() => submitting = true);
                      final res = isEdit
                          ? await widget.api.updateCmsFaq(
                              id: item['id'].toString(),
                              question: qCtrl.text.trim(),
                              answer: aCtrl.text.trim(),
                            )
                          : await widget.api.postCmsFaq(
                              question: qCtrl.text.trim(),
                              answer: aCtrl.text.trim(),
                            );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res['success'] == true) {
                        _notify(res['message']?.toString() ?? 'FAQ tersimpan.');
                        await _syncAfterMutation();
                      } else {
                        _notify(res['message']?.toString() ?? 'Gagal menyimpan FAQ.', isError: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete({
    required String title,
    required String message,
    required Future<Map<String, dynamic>> Function() onDelete,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.mutedText)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.alertRed,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await onDelete();
    if (res['success'] == true) {
      _notify(res['message']?.toString() ?? 'Berhasil dihapus.');
      await _syncAfterMutation();
    } else {
      _notify(res['message']?.toString() ?? 'Gagal menghapus data.', isError: true);
    }
  }

  String get activeSection => _activeSection;

  void applyAiDraft(CmsAiDraftResult draft) {
    if (!widget.canManageCms) return;
    switch (_activeSection) {
      case 'hero':
        setState(() {
          if (draft.title.isNotEmpty) _heroLine1Ctrl.text = draft.title;
          if (draft.description.isNotEmpty) _heroDescCtrl.text = draft.description;
          if (draft.ctaText.isNotEmpty) _heroCtaCtrl.text = draft.ctaText;
          if (draft.imageUrl.isNotEmpty) _heroImageUrlCtrl.text = draft.imageUrl;
        });
        _notify('Draf Hero & foto diterapkan. Klik Simpan untuk menerbitkan.');
        break;
      case 'about':
        setState(() {
          if (draft.title.isNotEmpty) _aboutHeadlineCtrl.text = draft.title;
          if (draft.description.isNotEmpty) _aboutDescCtrl.text = draft.description;
          if (draft.imageUrl.isNotEmpty) _aboutImageUrlCtrl.text = draft.imageUrl;
        });
        _notify('Draf Tentang Kami diterapkan ke form.');
        break;
      case 'branding':
        setState(() {
          if (draft.title.isNotEmpty) _brandTaglineCtrl.text = draft.title;
        });
        _notify('Draf tagline branding diterapkan ke form.');
        break;
      case 'services':
        _openServiceSheet(
          isNewFromDraft: true,
          item: {
            'tag': draft.category,
            'title': draft.title,
            'description': draft.description,
          },
        );
        break;
      case 'faqs':
        _openFaqSheet(
          isNewFromDraft: true,
          item: {
            'question': draft.title,
            'answer': draft.description,
          },
        );
        break;
      case 'gallery':
      default:
        _openGallerySheet(
          isNewFromDraft: true,
          item: {
            'title': draft.title,
            'category': draft.category,
            'location': draft.location,
            'description': draft.description,
            'image_url': draft.imageUrl,
            'is_featured': true,
          },
        );
        break;
    }
  }

  // ========================================================
  // BUILD UI
  // ========================================================

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Bar chip 8 bagian CMS Website (persis urutan Website Pengurus)
        Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _sections.map((sec) {
                final id = sec['id'] as String;
                final label = sec['label'] as String;
                final icon = sec['icon'] as IconData;
                final active = _activeSection == id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => _activeSection = id),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? AppColors.primary : AppColors.cardBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 15,
                            color: active ? Colors.white : AppColors.mutedText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : AppColors.textMain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

        Expanded(
          child: widget.isLoading && widget.adminContent.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: widget.onRefresh,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    children: [
                      if (!widget.canManageCms) _buildReadOnlyNotice(),
                      _buildActiveSectionBody(),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyNotice() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentBorder),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.accentDark),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Mode baca-saja. Pengeditan CMS Website hanya tersedia untuk Admin, Ketua, dan Sekretaris.',
              style: TextStyle(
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

  Widget _buildActiveSectionBody() {
    switch (_activeSection) {
      case 'branding':
        return _buildBrandingSection();
      case 'hero':
        return _buildHeroSection();
      case 'about':
        return _buildAboutSection();
      case 'services':
        return _buildServicesSection();
      case 'gallery':
        return _buildGallerySection();
      case 'officers':
        return _buildOfficersSection();
      case 'contact':
        return _buildContactSection();
      case 'faqs':
        return _buildFaqsSection();
      default:
        return _buildBrandingSection();
    }
  }

  // --- 1. BRANDING ---
  Widget _buildBrandingSection() {
    return _sectionCard(
      icon: Icons.palette_outlined,
      title: 'Branding & Identitas Website',
      subtitle: 'Logo utama navbar, judul situs, dan tagline website koperasi.',
      children: [
        _imageFieldSection(
          label: 'Logo Koperasi',
          controller: _brandLogoUrlCtrl,
          onPick: widget.canManageCms
              ? () => _pickImageInto((uri) => setState(() => _brandLogoUrlCtrl.text = uri))
              : null,
        ),
        const SizedBox(height: 12),
        _field('Nama Situs (Site Title)', _brandSiteTitleCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Tagline Website', _brandTaglineCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('URL Favicon (Opsional)', _brandFaviconUrlCtrl, enabled: widget.canManageCms),
        if (widget.canManageCms) ...[
          const SizedBox(height: 18),
          _primaryButton(
            label: 'Simpan Branding Website',
            loading: _isSaving,
            onPressed: _saveBranding,
          ),
        ],
      ],
    );
  }

  // --- 2. HERO ---
  Widget _buildHeroSection() {
    return _sectionCard(
      icon: Icons.web_outlined,
      title: 'Hero Banner Landing Page',
      subtitle: 'Teks pembuka, tombol utama, dan foto banner di bagian paling atas website.',
      children: [
        _imageFieldSection(
          label: 'Foto Banner Hero',
          controller: _heroImageUrlCtrl,
          onPick: widget.canManageCms
              ? () => _pickImageInto((uri) => setState(() => _heroImageUrlCtrl.text = uri))
              : null,
        ),
        const SizedBox(height: 12),
        _field('Badge Legalitas Atas', _heroBadgeCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Judul Baris 1', _heroLine1Ctrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Kata Sorotan (Highlight)', _heroHighlightCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Judul Baris 2', _heroLine2Ctrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Deskripsi Singkat', _heroDescCtrl, maxLines: 3, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Teks Tombol CTA', _heroCtaCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _field('Badge Anggota', _heroMemberBadgeCtrl, enabled: widget.canManageCms),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field('Badge Tagline', _heroTaglineBadgeCtrl, enabled: widget.canManageCms),
            ),
          ],
        ),
        if (widget.canManageCms) ...[
          const SizedBox(height: 18),
          _primaryButton(
            label: 'Simpan Hero Website',
            loading: _isSaving,
            onPressed: _saveHero,
          ),
        ],
      ],
    );
  }

  // --- 3. ABOUT & MISSIONS ---
  Widget _buildAboutSection() {
    final about = _asMap(widget.adminContent['about']);
    final missions = _asList(about['missions']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionCard(
          icon: Icons.info_outline_rounded,
          title: 'Tentang Kami, Legalitas & Visi',
          subtitle: 'Profil sejarah, akta pendirian, dan visi koperasi di landing page.',
          children: [
            _imageFieldSection(
              label: 'Foto Profil Koperasi',
              controller: _aboutImageUrlCtrl,
              onPick: widget.canManageCms
                  ? () => _pickImageInto((uri) => setState(() => _aboutImageUrlCtrl.text = uri))
                  : null,
            ),
            const SizedBox(height: 12),
            _field('Keterangan Foto (Caption)', _aboutImageCaptionCtrl, enabled: widget.canManageCms),
            const SizedBox(height: 12),
            _field('Label Badge', _aboutBadgeCtrl, enabled: widget.canManageCms),
            const SizedBox(height: 12),
            _field('Headline Utama', _aboutHeadlineCtrl, enabled: widget.canManageCms),
            const SizedBox(height: 12),
            _field('Deskripsi Profil', _aboutDescCtrl, maxLines: 4, enabled: widget.canManageCms),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _field('Nomor Akta', _aboutLegalNumberCtrl, enabled: widget.canManageCms),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field('Tanggal Akta', _aboutLegalDateCtrl, enabled: widget.canManageCms),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _field('Wilayah Kerja / Domisili', _aboutJurisdictionCtrl, enabled: widget.canManageCms),
            const SizedBox(height: 12),
            _field('Asas Koperasi', _aboutPrincipleCtrl, enabled: widget.canManageCms),
            const SizedBox(height: 12),
            _field('Visi Koperasi', _aboutVisionCtrl, maxLines: 3, enabled: widget.canManageCms),
            if (widget.canManageCms) ...[
              const SizedBox(height: 18),
              _primaryButton(
                label: 'Simpan Tentang Kami',
                loading: _isSaving,
                onPressed: _saveAbout,
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        _listHeaderRow(
          title: 'Daftar Butir Misi (${missions.length})',
          actionLabel: 'Tambah Misi',
          onAdd: widget.canManageCms ? () => _openMissionSheet() : null,
        ),
        const SizedBox(height: 10),
        if (missions.isEmpty)
          _emptyBox('Belum ada butir misi tercatat.')
        else
          ...missions.map((m) {
            final id = m['id']?.toString() ?? '';
            return _itemCard(
              badge: m['num_label']?.toString() ?? '01',
              title: m['title']?.toString() ?? '-',
              subtitle: m['description']?.toString() ?? '',
              meta: m['tag']?.toString() ?? '',
              onEdit: widget.canManageCms ? () => _openMissionSheet(item: m) : null,
              onDelete: widget.canManageCms && id.isNotEmpty
                  ? () => _confirmDelete(
                        title: 'Hapus Butir Misi?',
                        message: 'Misi "${m['title']}" akan dihapus dari website.',
                        onDelete: () => widget.api.deleteCmsMission(id),
                      )
                  : null,
            );
          }),
      ],
    );
  }

  // --- 4. SERVICES ---
  Widget _buildServicesSection() {
    final services = _asList(widget.adminContent['services']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _listHeaderRow(
          title: 'Layanan & Kegiatan Website (${services.length})',
          actionLabel: 'Tambah Layanan',
          onAdd: widget.canManageCms ? () => _openServiceSheet() : null,
        ),
        const SizedBox(height: 10),
        if (services.isEmpty)
          _emptyBox('Belum ada layanan website yang terdaftar.')
        else
          ...services.map((svc) {
            final id = svc['id']?.toString() ?? '';
            final pts = (svc['points'] is List) ? (svc['points'] as List).length : 0;
            final tag = svc['tag']?.toString() ?? '';
            return _itemCard(
              badge: svc['code']?.toString() ?? 'LAYANAN',
              title: svc['title']?.toString() ?? '-',
              subtitle: svc['description']?.toString() ?? svc['desc']?.toString() ?? '',
              meta: pts > 0 ? '$tag • $pts poin fitur' : tag,
              onEdit: widget.canManageCms ? () => _openServiceSheet(item: svc) : null,
              onDelete: widget.canManageCms && id.isNotEmpty
                  ? () => _confirmDelete(
                        title: 'Hapus Layanan?',
                        message: 'Layanan "${svc['title']}" akan dihapus dari landing page.',
                        onDelete: () => widget.api.deleteCmsService(id),
                      )
                  : null,
            );
          }),
      ],
    );
  }

  // --- 5. GALLERY ---
  Widget _buildGallerySection() {
    final gallery = _asList(widget.adminContent['gallery']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _listHeaderRow(
          title: 'Galeri Kegiatan Website (${gallery.length})',
          actionLabel: 'Tambah Foto',
          onAdd: widget.canManageCms ? () => _openGallerySheet() : null,
        ),
        const SizedBox(height: 10),
        if (gallery.isEmpty)
          _emptyBox('Belum ada foto kegiatan di galeri.')
        else
          ...gallery.map((g) {
            final id = g['id']?.toString() ?? '';
            final img = g['image_url']?.toString() ?? g['imageUrl']?.toString() ?? '';
            final featured = g['is_featured'] == true || g['isFeatured'] == true;
            return _itemCard(
              leading: _thumbPreview(img, size: 54),
              badge: featured ? 'UNGGULAN' : (g['category']?.toString() ?? 'GALERI'),
              title: g['title']?.toString() ?? '-',
              subtitle: g['description']?.toString() ?? '',
              meta: '${g['date'] ?? ''} • ${g['location'] ?? 'Indramayu'}',
              onEdit: widget.canManageCms ? () => _openGallerySheet(item: g) : null,
              onDelete: widget.canManageCms && id.isNotEmpty
                  ? () => _confirmDelete(
                        title: 'Hapus Foto Galeri?',
                        message: 'Foto "${g['title']}" akan dihapus dari Website & Mobile.',
                        onDelete: () => widget.api.deleteCmsGallery(id),
                      )
                  : null,
            );
          }),
      ],
    );
  }

  // --- 6. OFFICERS ---
  Widget _buildOfficersSection() {
    final officers = _asList(widget.adminContent['officers']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _listHeaderRow(
          title: 'Struktur Pengurus Website (${officers.length})',
          actionLabel: 'Tambah Pengurus',
          onAdd: widget.canManageCms ? () => _openOfficerSheet() : null,
        ),
        const SizedBox(height: 10),
        if (officers.isEmpty)
          _emptyBox('Belum ada data pengurus ditampilkan di website.')
        else
          ...officers.map((off) {
            final id = off['id']?.toString() ?? '';
            final avatar = off['avatarUrl']?.toString() ?? off['avatar_url']?.toString() ?? '';
            final name = off['fullName']?.toString() ?? off['full_name']?.toString() ?? '-';
            final pos = off['positionTitle']?.toString() ?? off['position_title']?.toString() ?? '';
            final role = (off['role']?.toString() ?? 'pengurus').toUpperCase();
            final period = (off['termStartYear'] != null && off['termEndYear'] != null)
                ? 'Periode ${off['termStartYear']}–${off['termEndYear']}'
                : '';
            return _itemCard(
              leading: _thumbPreview(avatar, size: 48, fallbackIcon: Icons.person_rounded),
              badge: role,
              title: name,
              subtitle: pos,
              meta: [
                if (period.isNotEmpty) period,
                if (off['isPublicDisplayed'] == false) 'Disembunyikan',
              ].join(' • '),
              onEdit: widget.canManageCms ? () => _openOfficerSheet(item: off) : null,
              onDelete: widget.canManageCms && id.isNotEmpty
                  ? () => _confirmDelete(
                        title: 'Hapus Pengurus dari Website?',
                        message: 'Profil "$name" akan dihapus dari struktur publik website.',
                        onDelete: () => widget.api.deleteCmsOfficer(id),
                      )
                  : null,
            );
          }),
      ],
    );
  }

  // --- 7. CONTACT ---
  Widget _buildContactSection() {
    return _sectionCard(
      icon: Icons.location_on_outlined,
      title: 'Kontak, Jam Layanan & Lokasi Kantor',
      subtitle: 'Data alamat, WhatsApp, email, dan koordinat peta di Website & Mobile.',
      children: [
        _field('Alamat Lengkap Kantor', _contactAddressCtrl, maxLines: 2, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _field('Telepon', _contactPhoneCtrl, enabled: widget.canManageCms),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field('WhatsApp', _contactWhatsappCtrl, enabled: widget.canManageCms),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _field('Email Resmi', _contactEmailCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Jam Operasional', _contactHoursCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Link Google Maps', _contactMapsUrlCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Judul Pin Peta', _contactMapTitleCtrl, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        _field('Alamat di Peta', _contactMapAddressCtrl, maxLines: 2, enabled: widget.canManageCms),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _field(
                'Latitude',
                _contactLatCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                enabled: widget.canManageCms,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _field(
                'Longitude',
                _contactLngCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                enabled: widget.canManageCms,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 72,
              child: _field(
                'Zoom',
                _contactZoomCtrl,
                keyboardType: TextInputType.number,
                enabled: widget.canManageCms,
              ),
            ),
          ],
        ),
        if (widget.canManageCms) ...[
          const SizedBox(height: 18),
          _primaryButton(
            label: 'Simpan Informasi Kontak',
            loading: _isSaving,
            onPressed: _saveContact,
          ),
        ],
      ],
    );
  }

  // --- 8. FAQS ---
  Widget _buildFaqsSection() {
    final faqs = _asList(widget.adminContent['faqs']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _listHeaderRow(
          title: 'Tanya-Jawab / FAQ Website (${faqs.length})',
          actionLabel: 'Tambah FAQ',
          onAdd: widget.canManageCms ? () => _openFaqSheet() : null,
        ),
        const SizedBox(height: 10),
        if (faqs.isEmpty)
          _emptyBox('Belum ada daftar FAQ.')
        else
          ...faqs.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final faq = entry.value;
            final id = faq['id']?.toString() ?? '';
            return _itemCard(
              badge: 'FAQ #$idx',
              title: faq['question']?.toString() ?? '-',
              subtitle: faq['answer']?.toString() ?? '',
              onEdit: widget.canManageCms ? () => _openFaqSheet(item: faq) : null,
              onDelete: widget.canManageCms && id.isNotEmpty
                  ? () => _confirmDelete(
                        title: 'Hapus FAQ?',
                        message: 'Pertanyaan "${faq['question']}" akan dihapus dari website.',
                        onDelete: () => widget.api.deleteCmsFaq(id),
                      )
                  : null,
            );
          }),
      ],
    );
  }

  // ========================================================
  // SHARED UI PRIMITIVES (CLEAN, CONSISTENT WITH APP THEME)
  // ========================================================

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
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
          ...children,
        ],
      ),
    );
  }

  Widget _listHeaderRow({
    required String title,
    required String actionLabel,
    VoidCallback? onAdd,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
        ),
        if (onAdd != null) ...[
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(
              actionLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _itemCard({
    Widget? leading,
    required String badge,
    required String title,
    required String subtitle,
    String meta = '',
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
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
          if (leading != null) ...[
            leading,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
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
                    if (onEdit != null)
                      InkWell(
                        onTap: onEdit,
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
                    if (onDelete != null) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: onDelete,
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
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedText,
                      height: 1.4,
                    ),
                  ),
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.lightText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imageFieldSection({
    required String label,
    required TextEditingController controller,
    VoidCallback? onPick,
  }) {
    final currentUrl = controller.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.mutedText,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _thumbPreview(currentUrl, size: 58),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                enabled: onPick != null,
                style: const TextStyle(fontSize: 12.5, color: AppColors.dark),
                decoration: InputDecoration(
                  hintText: 'Tempel URL gambar atau pilih foto',
                  hintStyle: const TextStyle(fontSize: 12, color: AppColors.lightText),
                  filled: true,
                  fillColor: AppColors.surfaceMuted,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (onPick != null) ...[
              const SizedBox(width: 8),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: onPick,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Icon(Icons.upload_rounded, size: 18),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _thumbPreview(
    String rawUrl, {
    double size = 54,
    IconData fallbackIcon = Icons.image_outlined,
  }) {
    final trimmed = rawUrl.trim();
    Widget child;
    if (trimmed.startsWith('data:image')) {
      try {
        final commaIdx = trimmed.indexOf(',');
        final b64 = commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
        child = Image.memory(
          base64Decode(b64.replaceAll(RegExp(r'\s+'), '')),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(fallbackIcon, color: AppColors.lightText, size: 22),
        );
      } catch (_) {
        child = Icon(fallbackIcon, color: AppColors.lightText, size: 22);
      }
    } else if (trimmed.isNotEmpty) {
      final resolved = widget.api.resolveMediaUrl(trimmed);
      child = Image.network(
        resolved,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(fallbackIcon, color: AppColors.lightText, size: 22),
      );
    } else {
      child = Icon(fallbackIcon, color: AppColors.lightText, size: 22);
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

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    String? hint,
    bool enabled = true,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.mutedText,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          enabled: enabled,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 13, color: AppColors.dark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.lightText),
            filled: true,
            fillColor: AppColors.surfaceMuted,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
        ),
      ],
    );
  }

  Widget _primaryButton({
    required String label,
    required bool loading,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(
                label,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }

  Widget _sheetHeader(BuildContext ctx, String title) {
    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dark,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close_rounded, color: AppColors.mutedText),
            ),
          ],
        ),
      ],
    );
  }

  Widget _emptyBox(String text) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(fontSize: 12.5, color: AppColors.lightText),
        ),
      ),
    );
  }
}
