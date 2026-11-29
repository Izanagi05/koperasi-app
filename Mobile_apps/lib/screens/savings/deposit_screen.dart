import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/ai_analysis_model.dart';
import '../../models/savings_model.dart';
import '../../providers/app_state.dart';
import '../../services/image_picker_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/doku_checkout_sheet.dart';
import '../../widgets/ocr_result_card.dart';
import '../../widgets/top_notification.dart';

class DepositScreen extends StatefulWidget {
  final AppState appState;
  final SavingsType initialType;

  const DepositScreen({
    super.key,
    required this.appState,
    this.initialType = SavingsType.sukarela,
  });

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  late SavingsType _selectedType;
  late int _amount;
  PaymentChannel _method = PaymentChannel.dokuGateway;

  bool _isScanning = false;
  OcrScanResult? _ocrResult;
  bool _isSubmitting = false;

  Uint8List? _receiptBytes;
  String? _receiptFileName;
  String? _receiptDataUri;
  bool _isPickingReceipt = false;

  final TextEditingController _customAmountController = TextEditingController();
  final FocusNode _manualAmountFocusNode = FocusNode();
  bool _isCustomAmount = false;

  @override
  void initState() {
    super.initState();
    _selectedType = (widget.appState.member?.isStep3PaymentPending == true)
        ? SavingsType.pokok
        : widget.initialType;
    _amount = _getDefaultNominal(_selectedType);
    _customAmountController.text = _amount.toString();
  }

  @override
  void dispose() {
    _customAmountController.dispose();
    _manualAmountFocusNode.dispose();
    super.dispose();
  }

  int _getDefaultNominal(SavingsType type) {
    switch (type) {
      case SavingsType.pokok:
        return 250000;
      case SavingsType.wajib:
        return 50000;
      case SavingsType.sukarela:
        return 250000;
    }
  }

  List<int> _getQuickNominals(SavingsType type) {
    switch (type) {
      case SavingsType.pokok:
        return [100000, 250000, 500000, 1000000];
      case SavingsType.wajib:
        return [50000, 100000, 150000, 300000, 600000];
      case SavingsType.sukarela:
        return [50000, 100000, 250000, 500000, 1000000];
    }
  }

  String _formatRupiah(int amount) {
    final formatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(amount);
  }

  Future<void> _pickReceipt(bool fromCamera) async {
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

        // Jalankan AI OCR Vision otomatis terhadap struk yang diunggah
        _simulateScan();
      } else {
        setState(() => _isPickingReceipt = false);
      }
    } catch (e) {
      setState(() => _isPickingReceipt = false);
      if (mounted) {
        TopNotification.error(context, 'Gagal memilih foto struk: $e');
      }
    }
  }

  void _simulateScan() async {
    setState(() => _isScanning = true);
    try {
      final res = await widget.appState.simulateAiReceiptScan(
        _amount,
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
            'AI Vision memvalidasi bukti! Nominal cocok (${_formatRupiah(res.detectedAmount)}).',
          );
        } else {
          TopNotification.warning(
            context,
            'Peringatan AI: Terbaca ${_formatRupiah(res.detectedAmount)}, berbeda dengan setoran ${_formatRupiah(_amount)}.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _applyNominal(int nominal, {required bool isCustom}) {
    setState(() {
      _amount = nominal;
      _isCustomAmount = isCustom;
    });
    if (!isCustom) {
      _customAmountController.text = nominal.toString();
      _customAmountController.selection = TextSelection.fromPosition(
        TextPosition(offset: _customAmountController.text.length),
      );
    }
  }

  void _confirmDeposit() async {
    final member = widget.appState.member;
    final bool isStep3WaitingSp = member?.isStep3PaymentPending == true;
    if (widget.appState.isCalon) {
      if (!isStep3WaitingSp) {
        TopNotification.warning(
          context,
          'Berkas pendaftaran Anda masih menunggu verifikasi administrasi dari Sekretariat Koperasi sebelum dapat menyetor Simpanan Pokok.',
          title: 'Verifikasi Diperlukan',
        );
        return;
      }
      if (_selectedType != SavingsType.pokok) {
        TopNotification.warning(
          context,
          'Calon Anggota hanya dapat menyetor Simpanan Pokok awal (min Rp 100.000) untuk mengaktifkan keanggotaan penuh.',
          title: 'Pilih Simpanan Pokok',
        );
        return;
      }
    }

    if (_amount < 10000) {
      TopNotification.warning(
        context,
        'Nominal setoran minimal Rp 10.000.',
        title: 'Nominal Kurang',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    String typeLabel = 'Sukarela';
    if (_selectedType == SavingsType.wajib) typeLabel = 'Wajib';
    if (_selectedType == SavingsType.pokok) typeLabel = 'Pokok';

    if (_method == PaymentChannel.dokuGateway) {
      final res = await widget.appState.createDokuCheckout(
        purposeType: 'simpanan',
        amount: _amount,
        savingsType: _selectedType,
        catatan: 'Setoran Simpanan $typeLabel via DOKU Sandbox',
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
          amount: _amount,
          title: 'Setoran Simpanan $typeLabel',
        );
        if (!mounted) return;
        if (paid == true) {
          Navigator.pop(context);
          TopNotification.success(
            context,
            'Setoran Simpanan $typeLabel ${_formatRupiah(_amount)} via DOKU terverifikasi lunas & langsung menambah saldo!',
          );
        } else {
          TopNotification.info(
            context,
            'Invoice $invoice dibuat. Selesaikan pembayaran di DOKU atau unggah bukti ke AI OCR.',
          );
        }
      } else {
        TopNotification.error(
          context,
          res['message']?.toString() ?? 'Gagal membuat link pembayaran DOKU.',
          title: 'DOKU Gagal',
        );
      }
      return;
    }

    final res = await widget.appState.submitDepositTransaction(
      amount: _amount,
      type: _selectedType,
      method: _method,
      proofImage: _receiptDataUri,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      Navigator.pop(context);

      TopNotification.success(
        context,
        res['message']?.toString() ??
            'Ajuan Setoran Simpanan $typeLabel ${_formatRupiah(_amount)} berhasil dikirim dan menunggu verifikasi Bendahara.',
      );
    } else {
      TopNotification.error(
        context,
        res['message']?.toString() ?? 'Setoran gagal dikirim ke server.',
        title: 'Setoran Gagal',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.appState.member;
    final quickNominals = _getQuickNominals(_selectedType);

    String typeName = 'Sukarela';
    int currentTypeBalance = member?.simpananSukarela ?? 0;
    String typeDescription =
        'Simpanan yang dapat disetor dan ditarik sewaktu-waktu. Bebas biaya administrasi.';

    if (_selectedType == SavingsType.wajib) {
      typeName = 'Wajib';
      currentTypeBalance = member?.simpananWajib ?? 0;
      typeDescription =
          'Iuran rutin anggota koperasi (Rp 50.000/bulan) untuk memperkuat permodalan bersama.';
    } else if (_selectedType == SavingsType.pokok) {
      typeName = 'Pokok';
      currentTypeBalance = member?.simpananPokok ?? 0;
      typeDescription =
          'Simpanan awal keanggotaan koperasi sebesar Rp 1.000.000. Dapat diangsur bertahap.';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        title: Text(
          'Setor Simpanan $typeName',
          style: iOSTypography.headline(
            color: AppColors.dark,
            weight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.dark,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.cardBorder),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Selector Kategori Simpanan (Sukarela, Wajib, Pokok)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTypeSegmentItem(
                      label: 'Sukarela',
                      type: SavingsType.sukarela,
                      icon: Icons.savings_rounded,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildTypeSegmentItem(
                      label: 'Wajib',
                      type: SavingsType.wajib,
                      icon: Icons.date_range_rounded,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildTypeSegmentItem(
                      label: 'Pokok',
                      type: SavingsType.pokok,
                      icon: Icons.account_balance_wallet_rounded,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Deskripsi Kategori
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      typeDescription,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Info Saldo Kategori Saat Ini
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.account_balance_rounded,
                              size: 20, color: AppColors.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member?.fullName ?? 'Anggota Purna',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w800),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                member?.memberNumber ?? 'AGT-2024-002',
                                style: const TextStyle(
                                    fontSize: 10, color: AppColors.lightText),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Saldo $typeName Saat Ini',
                          style: const TextStyle(
                              fontSize: 9, color: AppColors.lightText)),
                      Text(
                        _formatRupiah(currentTypeBalance),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Nominal Card
            Container(
              padding: const EdgeInsets.all(16),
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
                      const Expanded(
                        child: Text(
                          'Pilih Nominal Setoran',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          _manualAmountFocusNode.requestFocus();
                          _customAmountController.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: _customAmountController.text.length,
                          );
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.edit_note_rounded,
                                  size: 16, color: AppColors.primary),
                              SizedBox(width: 4),
                              Text(
                                'Input Manual',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _formatRupiah(_amount),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.dark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Quick Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...quickNominals.map((nom) {
                        final isSelected = _amount == nom && !_isCustomAmount;
                        String chipLabel = 'Rp ${(nom / 1000).toStringAsFixed(0)}rb';
                        if (_selectedType == SavingsType.wajib) {
                          final months = nom ~/ 50000;
                          chipLabel = 'Rp ${(nom / 1000).toStringAsFixed(0)}rb ($months Bln)';
                        }
                        return InkWell(
                          onTap: () => _applyNominal(nom, isCustom: false),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : const Color(0xFFF4F7F5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Text(
                              chipLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.mutedText,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _customAmountController,
                    focusNode: _manualAmountFocusNode,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (raw) {
                      final parsed = int.tryParse(raw.trim()) ?? 0;
                      setState(() {
                        _amount = parsed;
                        _isCustomAmount = true;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'Atau ketik nominal manual',
                      hintText: 'Contoh: 75000',
                      helperText:
                          'Minimal Rp 10.000 • Nominal otomatis terkunci di DOKU QRIS',
                      helperStyle: const TextStyle(
                        fontSize: 10,
                        color: AppColors.mutedText,
                      ),
                      prefixText: 'Rp ',
                      prefixStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontSize: 15,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 1.6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. Metode Penyetoran
            const Text(
              'Pilih Kanal Penyetoran',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),

            _buildMethodTile(
              channel: PaymentChannel.dokuGateway,
              title: 'DOKU QRIS',
              subtitle: 'Bayar instan online via halaman DOKU Checkout Sandbox',
              icon: Icons.qr_code_scanner_rounded,
            ),
            const SizedBox(height: 8),
            _buildMethodTile(
              channel: PaymentChannel.kasKeliling,
              title: 'Bayar di Tempat',
              subtitle: 'Setor tunai langsung di Kantor Koperasi / petugas desa',
              icon: Icons.storefront_rounded,
            ),

            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _method == PaymentChannel.dokuGateway
                    ? AppColors.primaryLight
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _method == PaymentChannel.dokuGateway
                      ? AppColors.primaryBorder
                      : AppColors.cardBorder,
                ),
              ),
              child: Text(
                _method == PaymentChannel.dokuGateway
                    ? 'Membuka DOKU Checkout Sandbox secara realtime & otomatis membukukan saldo setelah status SUCCESS.'
                    : 'Pembayaran tunai langsung di Kantor Koperasi Desa PMI Indramayu (Senin–Jumat 08.00–16.00 WIB).',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.dark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 18),

            // 5. Bukti Setoran AI OCR & Upload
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
                      const Expanded(
                        child: Text(
                          'Bukti Setor / Struk (AI OCR)',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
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

                  // Preview Foto Struk yang Dipilih
                  if (_receiptBytes != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _receiptFileName ?? 'struk_setoran.jpg',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.dark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${(_receiptBytes!.lengthInBytes / 1024).toStringAsFixed(0)} KB • Foto Terpilih',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: Colors.redAccent, size: 20),
                            onPressed: () {
                              setState(() {
                                _receiptBytes = null;
                                _receiptFileName = null;
                                _receiptDataUri = null;
                                _ocrResult = null;
                              });
                            },
                            tooltip: 'Hapus Struk',
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_isPickingReceipt || _isScanning) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      alignment: Alignment.center,
                      child: Column(
                        children: const [
                          SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: AppColors.primary),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'AI sedang memindai & memverifikasi struk...',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_ocrResult == null) ...[
                    // Pilihan Upload Foto: Kamera atau Galeri
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _pickReceipt(true),
                            icon: const Icon(Icons.camera_alt_rounded,
                                size: 16, color: Colors.white),
                            label: const Text('Kamera', style: TextStyle(fontSize: 11)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              iconColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickReceipt(false),
                            icon: const Icon(Icons.photo_library_rounded, size: 16),
                            label: const Text('Galeri', style: TextStyle(fontSize: 11)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryDark,
                              side: const BorderSide(color: AppColors.primary, width: 1.2),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: _simulateScan,
                        icon: const Icon(Icons.auto_awesome_rounded, size: 14, color: AppColors.primary),
                        label: const Text(
                          'Simulasi Scan AI (Tanpa Kamera)',
                          style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Hasil AI Vision OCR
                    OcrResultCard(
                      result: _ocrResult!,
                      expectedAmount: _amount,
                      onReset: () => _pickReceipt(false),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 6. Submit Button
            ElevatedButton(
              onPressed: _isSubmitting ? null : _confirmDeposit,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : Text(
                      _method == PaymentChannel.dokuGateway
                          ? 'Lanjut ke DOKU QRIS (${_formatRupiah(_amount)})'
                          : 'Konfirmasi Bayar di Tempat (${_formatRupiah(_amount)})',
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSegmentItem({
    required String label,
    required SavingsType type,
    required IconData icon,
  }) {
    final isSelected = _selectedType == type;

    return InkWell(
      onTap: () {
        _selectedType = type;
        _applyNominal(_getDefaultNominal(type), isCustom: false);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.mutedText,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodTile({
    required PaymentChannel channel,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _method == channel;

    return InkWell(
      onTap: () => setState(() => _method = channel),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryLight
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppColors.primary : AppColors.mutedText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.lightText)),
                ],
              ),
            ),
            Radio<PaymentChannel>(
              value: channel,
              groupValue: _method,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _method = val!),
            ),
          ],
        ),
      ),
    );
  }
}
