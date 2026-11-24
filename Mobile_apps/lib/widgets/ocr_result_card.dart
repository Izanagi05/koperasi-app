import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ai_analysis_model.dart';
import '../theme/app_theme.dart';

/// Kartu hasil pemindaian AI Vision OCR untuk struk transfer / bukti bayar DOKU.
class OcrResultCard extends StatelessWidget {
  final OcrScanResult result;
  final int expectedAmount;
  final VoidCallback onReset;
  final String resetLabel;

  const OcrResultCard({
    super.key,
    required this.result,
    required this.expectedAmount,
    required this.onReset,
    this.resetLabel = 'Ganti Bukti',
  });

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final isMatch = result.isAmountMatching && result.confidenceScore > 0;
    final pct = (result.confidenceScore * 100).round();

    final bgColor =
        isMatch ? AppColors.primaryLight : const Color(0xFFFFFBEB);
    final borderColor =
        isMatch ? AppColors.primaryBorder : const Color(0xFFFCD34D);
    final accentColor =
        isMatch ? AppColors.primary : const Color(0xFFB45309);

    final headerTitle = result.confidenceScore <= 0
        ? 'Nominal Tidak Terbaca Jelas AI'
        : (isMatch
            ? 'Bukti Cocok & Terverifikasi AI (Akurasi $pct%)'
            : 'Peringatan AI: Nominal Struk Berbeda ($pct%)');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          isMatch
                              ? Icons.check_circle_rounded
                              : Icons.warning_amber_rounded,
                          size: 16,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            headerTitle,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: accentColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: onReset,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        resetLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Nominal Terdeteksi: ${_formatRupiah(result.detectedAmount)} (Target: ${_formatRupiah(expectedAmount)})',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              if (result.senderBank.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Kanal: ${result.senderBank} • ${result.detectedDate}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
              if (result.referenceNumber.isNotEmpty &&
                  result.referenceNumber != '-') ...[
                const SizedBox(height: 2),
                Text(
                  'Ref No: ${result.referenceNumber}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.mutedText,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
              if (result.summaryNote != null &&
                  result.summaryNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  result.summaryNote!,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontStyle: FontStyle.italic,
                    color: accentColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
