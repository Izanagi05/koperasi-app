import 'package:flutter/material.dart';

/// Widget pembaca teks AI pintar yang memformat teks Markdown secara visual:
/// - Mengubah tag **teks bold** menjadi teks tebal (FontWeight.w800/bold) yang sesungguhnya.
/// - Mengubah bullet asteris (* poin atau - poin) menjadi simbol butir rapi (• poin).
/// - Membersihkan asteris ganda nyasar (orphaned **) agar tidak tampak seperti format mentah.
/// - Mengubah teks *miring* menjadi FontStyle.italic.
class FormattedAiText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextStyle? boldStyle;
  final Color? boldColor;
  final FontWeight boldWeight;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow overflow;

  const FormattedAiText({
    super.key,
    required this.text,
    this.style,
    this.boldStyle,
    this.boldColor,
    this.boldWeight = FontWeight.w800,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow = TextOverflow.clip,
  });

  @override
  Widget build(BuildContext context) {
    final defaultStyle = DefaultTextStyle.of(context).style;
    final baseStyle = style ?? defaultStyle;

    if (text.isEmpty) {
      return Text('', style: baseStyle);
    }

    // Normalisasi teks awal: rapikan baris dan bullet poin
    final normalizedText = _preprocessText(text);

    // Parse inline tokens (bold, italic, code, plain)
    final spans = _parseInlineSpans(normalizedText, baseStyle);

    return Text.rich(
      TextSpan(children: spans),
      style: baseStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  /// Memproses baris bullet poin, heading, pemisah, dan membuang asteris cacat/bocor
  String _preprocessText(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
    final processed = <String>[];

    for (var line in lines) {
      var trimmed = line.trimRight();

      // Lewati garis pemisah Markdown "---", "***", "___"
      if (RegExp(r'^\s*([-*_]){3,}\s*$').hasMatch(trimmed)) {
        continue;
      }

      // Ubah heading Markdown "# Judul" / "### 1. Judul" menjadi baris tebal bersih
      final headingMatch = RegExp(r'^\s*#{1,6}\s+(.+)$').firstMatch(trimmed);
      if (headingMatch != null) {
        final headingText = headingMatch.group(1)!.replaceAll('**', '').trim();
        trimmed = '**$headingText**';
      }

      // Ubah "* ", "- ", "+ " di awal baris menjadi bullet cantik "• "
      if (RegExp(r'^\s*[\*\-\+]\s+').hasMatch(trimmed)) {
        trimmed = trimmed.replaceFirst(RegExp(r'^\s*[\*\-\+]\s+'), '• ');
      }

      // Bersihkan backtick kode dan asteris tripel
      trimmed = trimmed.replaceAll('`', '').replaceAll('***', '**');

      // Jika jumlah '**' ganjil (artinya ada penutup bold yang tertinggal), hapus '**' terakhir
      final count = RegExp(r'\*\*').allMatches(trimmed).length;
      if (count % 2 != 0) {
        final lastIdx = trimmed.lastIndexOf('**');
        if (lastIdx != -1) {
          trimmed = trimmed.substring(0, lastIdx) + trimmed.substring(lastIdx + 2);
        }
      }

      processed.add(trimmed);
    }

    return processed.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Memecah teks menjadi daftar TextSpan dengan styling yang tepat
  List<InlineSpan> _parseInlineSpans(String content, TextStyle baseStyle) {
    final spans = <InlineSpan>[];
    
    // Pattern untuk menangkap **bold** atau *italic*
    // Group 1: bold text (diapit **)
    // Group 2: italic text (diapit *)
    final pattern = RegExp(r'\*\*(.+?)\*\*|(?<!\*)\*([^\*\n]+?)\*(?!\*)');
    int lastMatchEnd = 0;

    for (final match in pattern.allMatches(content)) {
      // Teks biasa sebelum match
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: content.substring(lastMatchEnd, match.start),
          style: baseStyle,
        ));
      }

      if (match.group(1) != null) {
        // MATCH BOLD (**teks**)
        final boldContent = match.group(1)!;
        spans.add(TextSpan(
          text: boldContent,
          style: boldStyle ??
              baseStyle.copyWith(
                fontWeight: boldWeight,
                color: boldColor ?? baseStyle.color,
              ),
        ));
      } else if (match.group(2) != null) {
        // MATCH ITALIC (*teks*)
        final italicContent = match.group(2)!;
        spans.add(TextSpan(
          text: italicContent,
          style: baseStyle.copyWith(
            fontStyle: FontStyle.italic,
          ),
        ));
      }

      lastMatchEnd = match.end;
    }

    // Sisa teks setelah match terakhir
    if (lastMatchEnd < content.length) {
      spans.add(TextSpan(
        text: content.substring(lastMatchEnd),
        style: baseStyle,
      ));
    }

    return spans;
  }
}

