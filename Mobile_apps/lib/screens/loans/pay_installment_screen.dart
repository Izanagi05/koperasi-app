import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/ai_analysis_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class PayInstallmentScreen extends StatefulWidget {
  final AppState appState;

  const PayInstallmentScreen({super.key, required this.appState});

  @override
  State<PayInstallmentScreen> createState() => _PayInstallmentScreenState();
}

class _PayInstallmentScreenState extends State<PayInstallmentScreen> {
  int _paymentMethod = 0; // 0: Transfer Bank, 1: Agen BRILink
  bool _isScanning = false;
  OcrScanResult? _ocrResult;
  bool _isSubmitting = false;

  String _formatRupiah(int amount) {
    final formatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(amount);
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor rekening koperasi berhasil disalin!'),
        backgroundColor: AppColors.primary,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _simulateScan(int amount) async {
    setState(() => _isScanning = true);
    try {
      final res = await widget.appState.simulateAiReceiptScan(amount);
      setState(() => _ocrResult = res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✨ AI Vision berhasil memvalidasi bukti transfer!'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _confirmPayment(int monthIndex, int amount) async {
    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 700));

    widget.appState.payInstallment(
      monthIndex,
      amount,
      receiptNumber: _ocrResult?.referenceNumber,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '🎉 Pembayaran Angsuran ke-$monthIndex sebesar ${_formatRupiah(amount)} Berhasil Diverifikasi!'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loan = widget.appState.activeLoan;
    final due = loan?.currentDueInstallment ??
        (loan != null && loan.installments.isNotEmpty
            ? loan.installments.first
            : null);

    final amountToPay = due?.nominal ?? 1766666;
    final monthIndex = due?.monthIndex ?? 2;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Bayar Angsuran Pinjaman'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Rincian Tagihan Card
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tagihan Angsuran Bulan ke-$monthIndex',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedText,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Jatuh Tempo: ${due?.dueDate ?? "10 Nov 2026"}',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFE11D48),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _formatRupiah(amountToPay),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppColors.dark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Unit Usaha: ${loan?.businessName ?? "Warung Sembako Purna"}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.lightText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Kanal Pembayaran
            const Text(
              'Pilih Metode Pembayaran',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),

            // Option 1: Transfer Bank
            InkWell(
              onTap: () => setState(() => _paymentMethod = 0),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _paymentMethod == 0
                        ? AppColors.primary
                        : AppColors.cardBorder,
                    width: _paymentMethod == 0 ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _paymentMethod == 0
                            ? AppColors.primaryLight
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_rounded,
                        color: _paymentMethod == 0
                            ? AppColors.primary
                            : AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Transfer Bank Mandiri Koperasi',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Rekening Resmi Koperasi Desa Indramayu',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.lightText),
                          ),
                        ],
                      ),
                    ),
                    Radio<int>(
                      value: 0,
                      groupValue: _paymentMethod,
                      activeColor: AppColors.primary,
                      onChanged: (val) =>
                          setState(() => _paymentMethod = val!),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Option 2: Agen BRILink
            InkWell(
              onTap: () => setState(() => _paymentMethod = 1),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _paymentMethod == 1
                        ? AppColors.primary
                        : AppColors.cardBorder,
                    width: _paymentMethod == 1 ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _paymentMethod == 1
                            ? AppColors.primaryLight
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.store_rounded,
                        color: _paymentMethod == 1
                            ? AppColors.primary
                            : AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Setor Tunai Agen BRILink Desa',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Sebutkan NIK/No. Anggota ke Agen tetangga',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.lightText),
                          ),
                        ],
                      ),
                    ),
                    Radio<int>(
                      value: 1,
                      groupValue: _paymentMethod,
                      activeColor: AppColors.primary,
                      onChanged: (val) =>
                          setState(() => _paymentMethod = val!),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Detail Rekening Koperasi
            if (_paymentMethod == 0)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('132-00-19283-991',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5)),
                        SizedBox(height: 2),
                        Text(
                            'Bank Mandiri a.n Koperasi Desa PMI Indramayu',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.mutedText)),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          size: 18, color: AppColors.primary),
                      onPressed: () => _copyToClipboard('1320019283991'),
                      tooltip: 'Salin No. Rekening',
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 18),

            // AI Vision OCR Scanner Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Bukti Bayar / Struk Transfer',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.auto_awesome_rounded,
                                size: 12, color: AppColors.primary),
                            SizedBox(width: 4),
                            Text(
                              'AI OCR',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_ocrResult == null) ...[
                    OutlinedButton.icon(
                      onPressed: _isScanning
                          ? null
                          : () => _simulateScan(amountToPay),
                      icon: _isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.primary),
                            )
                          : const Icon(Icons.document_scanner_rounded,
                              size: 18, color: AppColors.primary),
                      label: Text(_isScanning
                          ? 'AI sedang memindai struk...'
                          : 'Pindai Struk / Upload Bukti Transfer'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Hasil OCR Berhasil
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.check_circle_rounded,
                                  size: 16, color: AppColors.primary),
                              SizedBox(width: 6),
                              Text(
                                'Struk Terverifikasi AI (Akurasi 98%)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Nominal Cocok: ${_formatRupiah(_ocrResult!.detectedAmount)}',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark),
                          ),
                          Text(
                            'No. Referensi: ${_ocrResult!.referenceNumber}',
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.mutedText,
                                fontFamily: 'monospace'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tombol Konfirmasi Bayar
            ElevatedButton(
              onPressed: _isSubmitting
                  ? null
                  : () => _confirmPayment(monthIndex, amountToPay),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _isSubmitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text('Konfirmasi Pembayaran ${_formatRupiah(amountToPay)}'),
            ),
          ],
        ),
      ),
    );
  }
}
