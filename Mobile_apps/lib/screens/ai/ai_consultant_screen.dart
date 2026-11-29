import 'package:flutter/material.dart';
import '../../models/chat_message_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/formatted_ai_text.dart';
import '../../widgets/kiko_mascot.dart';
import '../../widgets/top_notification.dart';

class AiConsultantScreen extends StatefulWidget {
  final AppState appState;

  const AiConsultantScreen({super.key, required this.appState});

  @override
  State<AiConsultantScreen> createState() => _AiConsultantScreenState();
}

class _AiConsultantScreenState extends State<AiConsultantScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;

  final List<Map<String, dynamic>> _promptSuggestions = [
    {
      'label': 'Hitung Modal Usaha',
      'icon': Icons.analytics_rounded,
      'color': AppColors.primary,
      'prompt':
          'Bantu saya hitung modal usaha warung sembako dan bibit ternak di Indramayu'
    },
    {
      'label': 'Sisa Angsuran',
      'icon': Icons.credit_score_rounded,
      'color': AppColors.primaryDark,
      'prompt':
          'Berapa sisa pokok pinjaman dan jadwal angsuran saya berikutnya?'
    },
    {
      'label': 'Catat Kas Warung',
      'icon': Icons.point_of_sale_rounded,
      'color': AppColors.accentDark,
      'prompt':
          'Saya mau catat omset penjualan warung hari ini Rp 350.000 dan belanja stok Rp 200.000'
    },
    {
      'label': 'Aturan Pinjaman',
      'icon': Icons.menu_book_rounded,
      'color': AppColors.primaryMedium,
      'prompt':
          'Bagaimana syarat dan bunga pinjaman modal usaha produktif bagi anggota purna PMI?'
    },
  ];

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage([String? predefinedText]) async {
    final text = (predefinedText ?? _textController.text).trim();
    if (text.isEmpty || _isSending) return;

    _textController.clear();
    setState(() => _isSending = true);

    await widget.appState.sendAiChatMessage(text);

    if (mounted) {
      setState(() => _isSending = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showStylePickerSheet() {
    final styles = [
      'Ramah Khas Indramayu (Sampurasun)',
      'Bahasa Indonesia Formal & Ringkas',
      'Mentor Bisnis UMKM & Keuangan',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
                const SizedBox(height: 16),
                const Text(
                  'Gaya Bahasa Konsultan Sahabat AI',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.dark),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ubah karakter respon AI saat berdiskusi seputar pinjaman modal dan pembukuan usaha.',
                  style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                const SizedBox(height: 14),
                ...styles.map((style) {
                  final selected = widget.appState.aiLanguageStyle == style;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.primary : AppColors.mutedText,
                    ),
                    title: Text(
                      style,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: AppColors.dark,
                      ),
                    ),
                    onTap: () async {
                      await widget.appState.setAiLanguageStyle(style);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!mounted) return;
                      setState(() {});
                      TopNotification.info(
                        context,
                        'Karakter Sahabat AI diubah ke "$style"',
                        title: 'Preferensi AI',
                      );
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = widget.appState.chatMessages;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        title: Row(
          children: [
            InkWell(
              onTap: () => showKikoMascotSheet(
                context,
                initialState: KikoState.aiConsultant,
                memberName: widget.appState.member?.fullName.split(' ').first ?? 'Anggota',
              ),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sahabat AI Usaha',
                    style: iOSTypography.headline(
                      color: AppColors.dark,
                      weight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Konsultan Bisnis & Kas PMI Purna',
                    style: iOSTypography.caption2(
                      color: AppColors.mutedText,
                      weight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.cardBorder),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'Gaya Bahasa AI',
              child: InkWell(
                onTap: _showStylePickerSheet,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Icon(Icons.tune_rounded, color: AppColors.textMain, size: 19),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Message List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                return _buildMessageBubble(msg);
              },
            ),
          ),

          // Typing Indicator
          if (_isSending)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Row(
                children: const [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary),
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Sahabat AI sedang menganalisis data usaha...',
                      style: TextStyle(fontSize: 10, color: AppColors.mutedText),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          // Suggestion Chips Carousel
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: _promptSuggestions.map((item) {
                final chipIcon = item['icon'] as IconData;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    avatar: Icon(chipIcon, size: 15, color: AppColors.primary),
                    label: Text(item['label'] as String),
                    labelStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    onPressed: () => _sendMessage(item['prompt'] as String),
                  ),
                );
              }).toList(),
            ),
          ),

          // Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.cardBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      decoration: const InputDecoration(
                        hintText: 'Tanyakan ide modal usaha, kas warung...',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _isSending ? null : () => _sendMessage(),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _isSending ? const Color(0xFFCBD5E1) : AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.8,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isUser ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(18).copyWith(
                bottomRight: isUser ? const Radius.circular(2) : null,
                bottomLeft: !isUser ? const Radius.circular(2) : null,
              ),
              border: isUser
                  ? null
                  : Border.all(color: AppColors.cardBorder, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isUser) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      KikoMascotAvatar(
                        state: KikoState.aiConsultant,
                        size: 16,
                        borderRadius: 5,
                      ),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Sahabat AI Koperasi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
                FormattedAiText(
                  text: msg.text,
                  style: TextStyle(
                    fontSize: 13,
                    color: isUser ? Colors.white : AppColors.dark,
                    height: 1.45,
                  ),
                  boldColor: isUser ? Colors.white : AppColors.dark,
                  boldWeight: FontWeight.w800,
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    msg.timestamp,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: isUser ? Colors.white70 : AppColors.lightText,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Quick Replies beneath AI message
          if (!isUser && msg.quickReplies != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: msg.quickReplies!.map((qr) {
                return InkWell(
                  onTap: () => _sendMessage(qr),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.65,
                          ),
                          child: Text(
                            qr,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_ios_rounded,
                            size: 9, color: AppColors.primary),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
