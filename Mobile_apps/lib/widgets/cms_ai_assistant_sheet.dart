import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'top_notification.dart';

class CmsAiDraftResult {
  final String target;
  final String title;
  final String category;
  final String description;
  final String location;
  final String ctaText;
  final String imageUrl;

  const CmsAiDraftResult({
    required this.target,
    required this.title,
    required this.category,
    required this.description,
    this.location = 'Desa Juntinyuat, Indramayu',
    this.ctaText = 'Pelajari Layanan',
    this.imageUrl = '',
  });
}

Future<CmsAiDraftResult?> showCmsAiAssistantSheet(
  BuildContext context, {
  required ApiService api,
  required String target,
  required String targetLabel,
}) {
  return showModalBottomSheet<CmsAiDraftResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CmsAiAssistantSheet(
      api: api,
      target: target,
      targetLabel: targetLabel,
    ),
  );
}

class _CmsAiChatMessage {
  final bool isUser;
  final String text;
  final Map<String, dynamic>? draft;
  final List<Map<String, dynamic>> recommendedImages;
  final String imageSource;
  String selectedImageUrl;

  _CmsAiChatMessage({
    required this.isUser,
    required this.text,
    this.draft,
    this.recommendedImages = const [],
    this.imageSource = 'none',
    this.selectedImageUrl = '',
  });
}

class _CmsAiAssistantSheet extends StatefulWidget {
  final ApiService api;
  final String target;
  final String targetLabel;

  const _CmsAiAssistantSheet({
    required this.api,
    required this.target,
    required this.targetLabel,
  });

  @override
  State<_CmsAiAssistantSheet> createState() => _CmsAiAssistantSheetState();
}

class _CmsAiAssistantSheetState extends State<_CmsAiAssistantSheet> {
  final _promptCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late bool _includePhoto;
  bool _isGenerating = false;
  late final List<_CmsAiChatMessage> _messages;

  @override
  void initState() {
    super.initState();
    _includePhoto = widget.target == 'news' || widget.target == 'hero';
    _messages = [
      _CmsAiChatMessage(
        isUser: false,
        text:
            'Tulis ide singkat untuk ${widget.targetLabel}, misalnya agenda kegiatan, pengumuman SHU, atau promo layanan. Saya akan buatkan draf siap pakai beserta opsi fotonya.',
      ),
    ];
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<String> get _quickPrompts {
    if (widget.target == 'notification') {
      return const [
        'Pengumuman pembagian SHU anggota tahun buku ini',
        'Undangan Rapat Anggota Tahunan (RAT) koperasi',
        'Pengingat setoran Simpanan Wajib bulan ini',
      ];
    }
    if (widget.target == 'faq') {
      return const [
        'Syarat daftar calon anggota hingga aktivasi Simpanan Pokok',
        'Cara mengajukan pinjaman modal usaha mikro di koperasi',
        'Jadwal layanan kantor koperasi DESBUMI',
      ];
    }
    if (widget.target == 'service') {
      return const [
        'Layanan pendampingan usaha UMKM bagi purna PMI',
        'Simpanan Sukarela aman dan fleksibel untuk keluarga',
        'Pembiayaan darurat kesejahteraan berbunga ringan',
      ];
    }
    return const [
      'Kabar pelatihan kemasan UMKM purna pekerja migran desa',
      'Berita persiapan Rapat Anggota Tahunan (RAT) DESBUMI',
      'Info pembukaan pendaftaran anggota baru periode ini',
    ];
  }

  Future<void> _sendPrompt([String? preset]) async {
    final text = (preset ?? _promptCtrl.text).trim();
    if (text.isEmpty || _isGenerating) return;

    if (preset == null) {
      _promptCtrl.clear();
    }

    final history = _messages
        .skip(1)
        .map((m) => {'role': m.isUser ? 'user' : 'model', 'text': m.text})
        .toList();

    setState(() {
      _messages.add(_CmsAiChatMessage(isUser: true, text: text));
      _isGenerating = true;
    });
    _scrollToBottom();

    final res = await widget.api.generateCmsAssistant(
      prompt: text,
      target: widget.target,
      generateImage: _includePhoto,
      history: history,
    );

    if (!mounted) return;
    setState(() {
      _isGenerating = false;
      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final draft = data['draft'] is Map
            ? Map<String, dynamic>.from(data['draft'] as Map)
            : <String, dynamic>{};
        final recs = (data['recommended_images'] is List)
            ? (data['recommended_images'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : <Map<String, dynamic>>[];
        final imgUrl = data['image_url']?.toString() ?? '';
        _messages.add(
          _CmsAiChatMessage(
            isUser: false,
            text: data['reply']?.toString() ??
                'Draf konten CMS sudah siap diterapkan ke form.',
            draft: draft,
            recommendedImages: recs,
            imageSource: data['image_source']?.toString() ?? 'none',
            selectedImageUrl: imgUrl,
          ),
        );
      } else {
        _messages.add(
          _CmsAiChatMessage(
            isUser: false,
            text: res['message']?.toString() ??
                'Maaf, gagal menghubungi Asisten AI. Silakan coba lagi.',
          ),
        );
      }
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _applyMessageDraft(_CmsAiChatMessage msg) {
    final draft = msg.draft;
    if (draft == null) return;
    Navigator.of(context).pop(
      CmsAiDraftResult(
        target: widget.target,
        title: draft['title']?.toString() ?? '',
        category: draft['category']?.toString() ?? '',
        description: draft['description']?.toString() ?? '',
        location: draft['location']?.toString() ?? 'Desa Juntinyuat, Indramayu',
        ctaText: draft['cta_text']?.toString() ?? 'Pelajari Layanan',
        imageUrl: msg.selectedImageUrl,
      ),
    );
  }

  void _copyDraft(_CmsAiChatMessage msg) {
    final draft = msg.draft;
    if (draft == null) return;
    final lines = [
      if ((draft['title']?.toString() ?? '').isNotEmpty)
        'Judul: ${draft['title']}',
      if ((draft['category']?.toString() ?? '').isNotEmpty)
        'Kategori: ${draft['category']}',
      if ((draft['description']?.toString() ?? '').isNotEmpty)
        'Isi:\n${draft['description']}',
      if (msg.selectedImageUrl.isNotEmpty)
        'Foto: ${msg.selectedImageUrl}',
    ].join('\n\n');
    Clipboard.setData(ClipboardData(text: lines));
    TopNotification.info(context, 'Draf konten disalin ke clipboard.');
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetHeight = MediaQuery.of(context).size.height * 0.85;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: sheetHeight,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
                child: Column(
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
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Asisten Konten CMS',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark,
                                ),
                              ),
                              Text(
                                'Target: ${widget.targetLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () =>
                              setState(() => _includePhoto = !_includePhoto),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _includePhoto
                                  ? AppColors.primaryLight
                                  : AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _includePhoto
                                    ? AppColors.primary.withValues(alpha: 0.4)
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.image_outlined,
                                  size: 13,
                                  color: _includePhoto
                                      ? AppColors.primaryDark
                                      : AppColors.mutedText,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _includePhoto ? 'Dengan Foto' : 'Teks Saja',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _includePhoto
                                        ? AppColors.primaryDark
                                        : AppColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

              // Quick prompt chips
              Container(
                width: double.infinity,
                color: AppColors.surfaceMuted,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _quickPrompts.map((p) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          label: Text(
                            p,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          onPressed: _isGenerating ? null : () => _sendPrompt(p),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

              // Chat history list
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  itemCount: _messages.length + (_isGenerating ? 1 : 0),
                  itemBuilder: (ctx, index) {
                    if (_isGenerating && index == _messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  _includePhoto
                                      ? 'Menyusun draf konten & menyiapkan foto...'
                                      : 'Menyusun draf konten CMS...',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final msg = _messages[index];
                    return _buildMessageBubble(msg);
                  },
                ),
              ),

              // Input bar
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: AppColors.cardBorder, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promptCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendPrompt(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.dark,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Tanya ide konten atau minta buat draf...',
                          hintStyle: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.lightText,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceMuted,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _isGenerating ? null : () => _sendPrompt(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(Icons.send_rounded, size: 19),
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

  Widget _buildMessageBubble(_CmsAiChatMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 270),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            msg.text,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ),
      );
    }

    final draft = msg.draft;
    final hasImage =
        msg.selectedImageUrl.isNotEmpty || msg.recommendedImages.isNotEmpty;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: const TextStyle(
                fontSize: 12.8,
                color: AppColors.dark,
                height: 1.45,
              ),
            ),
            if (draft != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((draft['category']?.toString() ?? '').isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          draft['category'].toString(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    if ((draft['title']?.toString() ?? '').isNotEmpty)
                      Text(
                        draft['title'].toString(),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                    if ((draft['description']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        draft['description'].toString(),
                        style: const TextStyle(
                          fontSize: 12.2,
                          color: AppColors.mutedText,
                          height: 1.42,
                        ),
                      ),
                    ],
                    if ((draft['location']?.toString() ?? '').isNotEmpty &&
                        widget.target == 'news') ...[
                      const SizedBox(height: 5),
                      Text(
                        'Lokasi: ${draft['location']}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.lightText,
                        ),
                      ),
                    ],
                    if (hasImage) ...[
                      const SizedBox(height: 10),
                      if (msg.selectedImageUrl.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: _buildImagePreview(msg.selectedImageUrl),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          msg.imageSource == 'ai_generated'
                              ? 'Sumber: Hasil Generate AI'
                              : 'Sumber: Rekomendasi Foto Siap Pakai',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                      if (msg.recommendedImages.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Pilih Foto:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.mutedText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 54,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: msg.recommendedImages.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final rec = msg.recommendedImages[idx];
                              final url = rec['url']?.toString() ?? '';
                              final selected = url == msg.selectedImageUrl;
                              return InkWell(
                                onTap: () => setState(() {
                                  msg.selectedImageUrl = url;
                                }),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  width: 72,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.cardBorder,
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: _buildImagePreview(url),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: () => _applyMessageDraft(msg),
                        icon: const Icon(Icons.check_rounded, size: 17),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Terapkan ke Form',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 40,
                    child: OutlinedButton.icon(
                      onPressed: () => _copyDraft(msg),
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Salin',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.dark,
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('data:image')) {
      try {
        final commaIdx = trimmed.indexOf(',');
        final b64 = commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
        return Image.memory(
          base64Decode(b64.replaceAll(RegExp(r'\s+'), '')),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _imageFallback(),
        );
      } catch (_) {
        return _imageFallback();
      }
    }
    if (trimmed.isNotEmpty) {
      return Image.network(
        widget.api.resolveMediaUrl(trimmed),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _imageFallback(),
      );
    }
    return _imageFallback();
  }

  Widget _imageFallback() {
    return Container(
      color: AppColors.surfaceMuted,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.lightText,
        size: 24,
      ),
    );
  }
}
