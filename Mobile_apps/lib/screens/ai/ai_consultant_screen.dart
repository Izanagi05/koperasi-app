import 'package:flutter/material.dart';
import '../../models/chat_message_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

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

  final List<Map<String, String>> _promptSuggestions = [
    {
      'label': '📊 Hitung Modal Usaha',
      'prompt':
          'Bantu saya hitung modal usaha warung sembako dan bibit ternak di Indramayu'
    },
    {
      'label': '💳 Berapa Sisa Angsuran?',
      'prompt':
          'Berapa sisa pokok pinjaman dan jadwal angsuran saya berikutnya?'
    },
    {
      'label': '💰 Catat Kas Warung',
      'prompt':
          'Saya mau catat omset penjualan warung hari ini Rp 350.000 dan belanja stok Rp 200.000'
    },
    {
      'label': '📜 Aturan Pinjaman Koperasi',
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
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
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Karakter Sahabat AI diubah ke "$style"'),
                          backgroundColor: AppColors.primary,
                          duration: const Duration(seconds: 2),
                        ),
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
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Sahabat AI Usaha',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                Text('Konsultan Bisnis & Kas PMI Purna',
                    style: TextStyle(fontSize: 10, color: AppColors.mutedText)),
              ],
            ),
          ],
        ),
        automaticallyImplyLeading: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: const [
                Icon(Icons.circle, size: 8, color: AppColors.primary),
                SizedBox(width: 4),
                Text(
                  'Online 24/7',
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner Info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.primaryLight,
            child: Row(
              children: const [
                Icon(Icons.shield_outlined,
                    size: 16, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AI dilatih khusus peraturan Koperasi Desa Peduli Buruh Migran Indramayu.',
                    style: TextStyle(fontSize: 10, color: AppColors.primaryDark),
                  ),
                ),
              ],
            ),
          ),

          // Gaya Bahasa / Persona AI Switcher Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.psychology_outlined, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    const Text(
                      'Gaya Respon:',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mutedText),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.appState.aiLanguageStyle.split('(').first.trim(),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: _showStylePickerSheet,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Row(
                      children: const [
                        Text('Ganti', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        SizedBox(width: 2),
                        Icon(Icons.tune_rounded, size: 13, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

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
                  Text(
                    'Sahabat AI sedang menganalisis data usaha...',
                    style: TextStyle(fontSize: 10, color: AppColors.mutedText),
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
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    label: Text(item['label']!),
                    labelStyle: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    onPressed: () => _sendMessage(item['prompt']),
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
                  IconButton(
                    onPressed: _isSending ? null : () => _sendMessage(),
                    icon: const Icon(Icons.send_rounded,
                        color: AppColors.primary),
                    tooltip: 'Kirim Pesan',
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
                      Icon(Icons.auto_awesome_rounded,
                          size: 13, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'Sahabat AI Koperasi',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  msg.text,
                  style: TextStyle(
                    fontSize: 12,
                    color: isUser ? Colors.white : AppColors.dark,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    msg.timestamp,
                    style: TextStyle(
                      fontSize: 8,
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
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          qr,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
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
