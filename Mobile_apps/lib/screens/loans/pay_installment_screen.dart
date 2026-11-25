import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/ai_analysis_model.dart';
import '../../providers/app_state.dart';
import '../../services/image_picker_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/doku_checkout_sheet.dart';
import '../../widgets/ocr_result_card.dart';
import '../../widgets/top_notification.dart';

class PayInstallmentScreen extends StatefulWidget {
  final AppState appState;

  const PayInstallmentScreen({super.key, required this.appState});

  @override
  State<PayInstallmentScreen> createState() => _PayInstallmentScreenState();
}

class _PayInstallmentScreenState extends State<PayInstallmentScreen> {
  int _paymentMethod = 0; // 0: DOKU QRIS, 1: Bayar di Tempat
  bool _isScanning = false;
  bool _isPickingReceipt = false;
  OcrScanResult? _ocrResult;
  bool _isSubmitting = false;

  Uint8List? _receiptBytes;
  String? _receiptFileName;
  String? _receiptDataUri;

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  BoxDecoration _sectionCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.cardBorder),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Future<void> _pickReceipt(bool fromCamera, int amount) async {
    setState(() => _isPickingReceipt = true);
    try {
      final res = await ImagePickerHelper.pickImage(
        fromCamera: fromCamera,
        maxWidth: 1200,
        maxHeight: 1600,
        imageQuality: 82,
      );

      if (res != null) {
        setState(() {
          _receiptBytes = res.bytes;
          _receiptFileName = res.fileName;
          _receiptDataUri = res.dataUri;
          _isPickingReceipt = false;
        });

        _simulateScan(amount);
      } else {
        setState(() => _isPickingReceipt = false);
      }
    } catch (e) {
      setState(() => _isPickingReceipt = false);
      if (mounted) {
        TopNotification.error(context, 'Gagal memproses struk: $e');
      }
    }
  }

  void _simulateScan(int amount) async {
    setState(() => _isScanning = true);
    try {
      final res = await widget.appState.simulateAiReceiptScan(
        amount,
        proofImageDataUri: _receiptDataUri,
      );
      setState(() => _ocrResult = res);
      if (mounted) {
        final isOk = res.isAmountMatching && res.confidenceScore > 0;
        if (res.confidenceScore <= 0) {
          TopNotification.warning(
            context,
            'AI OCR belum menemukan nominal yang jelas di foto struk.',
          );
        } else if (isOk) {
          TopNotification.success(
            context,
            'AI Vision memvalidasi struk! Nominal cocok (${_formatRupiah(res.detectedAmount)}).',
          );
        } else {
          TopNotification.warning(
            context,
            'Terbaca ${_formatRupiah(res.detectedAmount)}, berbeda dengan tagihan ${_formatRupiah(amount)}.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _confirmPayment(int monthIndex, int amount) async {
    setState(() => _isSubmitting = true);

    if (_paymentMethod == 0) {
      final res = await widget.appState.createDokuCheckout(
        purposeType: 'pinjaman',
        amount: amount,
        monthIndex: monthIndex,
        catatan: 'Angsuran Bulan ke-$monthIndex via DOKU Sandbox',
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final invoice = (data['invoice_number'] ?? '').toString();
        final checkoutUrl = (data['checkout_url'] ?? '').toString();
        final paid = await showDokuCheckoutSheet(
          context: context,
          appState: widget.appState,
          invoiceNumber: invoice,
          checkoutUrl: checkoutUrl,
          amount: amount,
          title: 'Bayar Angsuran ke-$monthIndex',
        );
        if (!mounted) return;
        if (paid == true) {
          Navigator.pop(context);
          TopNotification.success(
            context,
            'Pembayaran Angsuran ke-$monthIndex sebesar ${_formatRupiah(amount)} via DOKU lunas & dibukukan!',
          );
        } else {
          TopNotification.info(
            context,
            'Invoice $invoice aktif. Selesaikan di Checkout DOKU atau gunakan AI OCR untuk verifikasi manual.',
          );
        }
      } else {
        TopNotification.error(
          context,
          res['message']?.toString() ?? 'Gagal membuat sesi DOKU Checkout.',
          title: 'DOKU Gagal',
        );
      }
      return;
    }

    const methodStr = 'TUNAI';

    final res = await widget.appState.payInstallment(
      monthIndex,
      amount,
      receiptNumber: _ocrResult?.referenceNumber,
      proofDataUri: _receiptDataUri,
      paymentMethod: methodStr,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      TopNotification.success(
        context,
        res['message']?.toString() ??
            'Pembayaran Angsuran ke-$monthIndex sebesar ${_formatRupiah(amount)} berhasil dikirim!',
      );
    } else {
      TopNotification.error(
        context,
        res['message']?.toString() ?? 'Pembayaran angsuran gagal diproses.',
        title: 'Pembayaran Gagal',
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
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. HERO HEADER EMERALD-TO-CANVAS + TAGIHAN HERO CARD
                  _buildHeroHeader(
                    monthIndex: monthIndex,
                    amountToPay: amountToPay,
                    dueDate: due?.dueDate ?? '10 Nov 2026',
                    businessName:
                        loan?.businessName ?? 'Warung Sembako Purna',
                  ),

                  // 2. KONTEN PEMBAYARAN & AI OCR
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Metode Pembayaran Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _sectionCardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Metode Pembayaran'),
                              const SizedBox(height: 14),
                              _buildMethodOptionCard(
                                value: 0,
                                title: 'DOKU QRIS Instan',
                                subtitle:
                                    'Bayar online otomatis lewat DOKU Checkout',
                                icon: Icons.qr_code_scanner_rounded,
                              ),
                              const SizedBox(height: 10),
                              _buildMethodOptionCard(
                                value: 1,
                                title: 'Bayar di Tempat (Kantor Desa)',
                                subtitle:
                                    'Tunai di Kantor Koperasi / petugas desa',
                                icon: Icons.storefront_rounded,
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.primaryBorder,
                                  ),
                                ),
                                child: Text(
                                  _paymentMethod == 0
                                      ? 'Membuka DOKU Checkout Sandbox secara realtime dan melunasi angsuran otomatis setelah status SUCCESS.'
                                      : 'Pembayaran tunai langsung di Kantor Koperasi Desa PMI Indramayu (Senin–Jumat 08.00–16.00 WIB).',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w600,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // AI Vision OCR Scanner Card (Gaya Onboarding Slide 3)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _sectionCardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    padding: const EdgeInsets.all(2.5),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: AppColors.primaryGradient,
                                    ),
                                    child: ClipOval(
                                      child: Image.asset(
                                        'assets/images/sahabat_ai_orb.jpg',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.auto_awesome_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Bukti Bayar / Struk (AI OCR)',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.dark,
                                          ),
                                        ),
                                        Text(
                                          'Pindai struk otomatis bersama Sahabat AI',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.mutedText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.primaryBorder,
                                      ),
                                    ),
                                    child: Text(
                                      'AI OCR',
                                      style: iOSTypography.pill(
                                        color: AppColors.primaryDark,
                                        fontSize: 9.5,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              if (_receiptBytes != null) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.memory(
                                          _receiptBytes!,
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _receiptFileName ??
                                                  'struk_transfer.jpg',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.dark,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${(_receiptBytes!.lengthInBytes / 1024).toStringAsFixed(0)} KB • Foto Struk Terpilih',
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors.primaryDark,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.alertRed,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _receiptBytes = null;
                                            _receiptFileName = null;
                                            _receiptDataUri = null;
                                            _ocrResult = null;
                                          });
                                        },
                                        tooltip: 'Hapus & Ganti Foto',
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              if (_isPickingReceipt || _isScanning) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Column(
                                    children: [
                                      SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'AI sedang memindai & memverifikasi struk...',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else if (_ocrResult == null) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () =>
                                            _pickReceipt(true, amountToPay),
                                        icon: const Icon(
                                          Icons.camera_alt_outlined,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Foto Kamera',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              AppColors.primaryLight,
                                          foregroundColor:
                                              AppColors.primaryDark,
                                          iconColor: AppColors.primaryDark,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            side: const BorderSide(
                                              color: AppColors.primaryBorder,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () =>
                                            _pickReceipt(false, amountToPay),
                                        icon: const Icon(
                                          Icons.photo_library_outlined,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Pilih Galeri',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              AppColors.primaryLight,
                                          foregroundColor:
                                              AppColors.primaryDark,
                                          iconColor: AppColors.primaryDark,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            side: const BorderSide(
                                              color: AppColors.primaryBorder,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: () => _simulateScan(amountToPay),
                                  icon: const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  label: const Text(
                                    'Simulasikan Scan AI Otomatis',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    side: const BorderSide(
                                      color: AppColors.primaryBorder,
                                      width: 1.2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ] else ...[
                                OcrResultCard(
                                  result: _ocrResult!,
                                  expectedAmount: amountToPay,
                                  resetLabel: 'Ganti',
                                  onReset: () =>
                                      setState(() => _ocrResult = null),
                                ),
                              ],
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

          // 3. STICKY THUMB-ZONE FOOTER CTA (#111827 ala Onboarding, Full Width Tetap)
          Container(
            width: double.infinity,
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
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        _confirmPayment(monthIndex, amountToPay);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF111827),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lanjutkan Pembayaran',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader({
    required int monthIndex,
    required int amountToPay,
    required String dueDate,
    required String businessName,
  }) {
    return Container(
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Migrant Care • Pelunasan Cicilan',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          'Bayar Angsuran Pinjaman',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Floating Tagihan Hero Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF064E3B).withValues(alpha: 0.12),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tagihan Bulan ke-$monthIndex',
                          style: iOSTypography.footnote(
                            color: AppColors.mutedText,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFFECDD3)),
                          ),
                          child: Text(
                            'Jatuh Tempo: $dueDate',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.alertRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _formatRupiah(amountToPay),
                      style: iOSTypography.heroBalance(
                        color: AppColors.dark,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Unit Usaha: $businessName',
                      style: iOSTypography.footnote(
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
          style: iOSTypography.subhead(
            color: AppColors.dark,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildMethodOptionCard({
    required int value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _paymentMethod == value;
    return InkWell(
      onTap: () => setState(() => _paymentMethod = value),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryBorder
                      : AppColors.cardBorder,
                ),
              ),
              child: Icon(
                icon,
                size: 19,
                color: isSelected ? AppColors.primaryDark : AppColors.mutedText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.primary : Colors.white,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.cardBorder,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
