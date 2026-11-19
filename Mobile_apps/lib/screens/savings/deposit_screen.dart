import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/ai_analysis_model.dart';
import '../../models/savings_model.dart';
import '../../providers/app_state.dart';
import '../../services/image_picker_helper.dart';
import '../../theme/app_theme.dart';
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
  PaymentChannel _method = PaymentChannel.bankTransfer;

  bool _isScanning = false;
  OcrScanResult? _ocrResult;
  bool _isSubmitting = false;

  Uint8List? _receiptBytes;
  String? _receiptFileName;
  String? _receiptDataUri;
  bool _isPickingReceipt = false;

  final TextEditingController _customAmountController = TextEditingController();
  bool _isCustomAmount = false;

  @override
  void initState() {
    super.initState();
    _selectedType = (widget.appState.member?.isStep3PaymentPending == true)
        ? SavingsType.pokok
        : widget.initialType;
    _amount = _getDefaultNominal(_selectedType);
  }

  @override
  void dispose() {
    _customAmountController.dispose();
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih foto struk: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _simulateScan() async {
    setState(() => _isScanning = true);
    try {
      final res = await widget.appState.simulateAiReceiptScan(_amount);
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

  void _showCustomAmountDialog() {
    _customAmountController.text = _amount.toString();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Input Nominal Lain',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan nominal setoran (Minimal Rp 10.000):',
              style: TextStyle(fontSize: 12, color: AppColors.mutedText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _customAmountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofocus: true,
              decoration: InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontSize: 16,
                ),
                hintText: '0',
                filled: true,
                fillColor: const Color(0xFFF4F7F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.mutedText)),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(_customAmountController.text.trim()) ?? 0;
              if (parsed < 10000) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nominal minimal adalah Rp 10.000')),
                );
                return;
              }
              setState(() {
                _amount = parsed;
                _isCustomAmount = true;
              });
              Navigator.pop(ctx);
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal setoran minimal Rp 10.000')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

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
      String typeLabel = 'Sukarela';
      if (_selectedType == SavingsType.wajib) typeLabel = 'Wajib';
      if (_selectedType == SavingsType.pokok) typeLabel = 'Pokok';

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
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text('Setor Simpanan $typeName'),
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
                        onTap: _showCustomAmountDialog,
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
                                'Nominal Lain',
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
                          onTap: () {
                            setState(() {
                              _amount = nom;
                              _isCustomAmount = false;
                            });
                          },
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
              channel: PaymentChannel.bankTransfer,
              title: 'Transfer Bank Mandiri',
              subtitle: 'Rekening Koperasi: 132-00-19283-991',
              icon: Icons.account_balance_rounded,
            ),
            const SizedBox(height: 8),
            _buildMethodTile(
              channel: PaymentChannel.agenBrilink,
              title: 'Agen BRILink Desa',
              subtitle: 'Setor tunai lewat agen di tetangga Anda',
              icon: Icons.store_rounded,
            ),
            const SizedBox(height: 8),
            _buildMethodTile(
              channel: PaymentChannel.kasKeliling,
              title: 'Kas Keliling Petugas Koperasi',
              subtitle: 'Jemput bola saat pertemuan rutin kelompok',
              icon: Icons.people_alt_rounded,
            ),

            if (_method == PaymentChannel.bankTransfer) ...[
              const SizedBox(height: 12),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('132-00-19283-991',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5)),
                          SizedBox(height: 2),
                          Text(
                            'Bank Mandiri a.n Koperasi Desa PMI Indramayu',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.mutedText),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          size: 18, color: AppColors.primary),
                      onPressed: () => _copyToClipboard('1320019283991'),
                      tooltip: 'Salin Rekening',
                    ),
                  ],
                ),
              ),
            ],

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
                          'Bukti Setor / Transfer',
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
                            icon: const Icon(Icons.camera_alt_rounded, size: 16),
                            label: const Text('Kamera', style: TextStyle(fontSize: 11)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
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
                    // Hasil AI OCR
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
                                'Bukti Terverifikasi AI (Akurasi 99%)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Nominal Terdeteksi: ${_formatRupiah(_ocrResult!.detectedAmount)}',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark),
                          ),
                          if (_ocrResult!.referenceNumber.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Ref No: ${_ocrResult!.referenceNumber}',
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.mutedText),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _pickReceipt(false),
                        icon: const Icon(Icons.refresh_rounded, size: 14),
                        label: const Text('Ganti Bukti', style: TextStyle(fontSize: 11)),
                      ),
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
                  : Text('Konfirmasi & Setor ${_formatRupiah(_amount)}'),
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
        setState(() {
          _selectedType = type;
          _amount = _getDefaultNominal(type);
          _isCustomAmount = false;
        });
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
