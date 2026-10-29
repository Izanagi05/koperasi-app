import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/ai_analysis_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class ApplyLoanScreen extends StatefulWidget {
  final AppState appState;

  const ApplyLoanScreen({super.key, required this.appState});

  @override
  State<ApplyLoanScreen> createState() => _ApplyLoanScreenState();
}

class _ApplyLoanScreenState extends State<ApplyLoanScreen> {
  final _businessNameController =
      TextEditingController(text: 'Warung Sembako & Olahan Hasil Tani');
  final _descController = TextEditingController(
      text:
          'Pengadaan stok beras, minyak goreng, dan pengembangan produk olahan keripik mangga kemasan khas Indramayu.');

  String _selectedSector = 'Perdagangan Sembako & Pangan Desa';
  int _capitalAmount = 5000000;
  int _tenureMonths = 3;

  bool _isGeneratingAi = false;
  AiBusinessAnalysis? _aiAnalysis;
  bool _isSubmitting = false;

  final List<String> _sectors = [
    'Perdagangan Sembako & Pangan Desa',
    'Peternakan Bebek Petelur & Unggas',
    'Olahan Hortikultura & Mangga Indramayu',
    'Perikanan Tambak & Pengasinan Ikan',
  ];

  final List<int> _quickCapitals = [3000000, 5000000, 10000000, 15000000];

  String _formatRupiah(int amount) {
    final formatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(amount);
  }

  void _runAiAnalysis() async {
    setState(() => _isGeneratingAi = true);
    try {
      final res = await widget.appState.generateAiBusinessAnalysis(
        _descController.text,
        _capitalAmount,
        _selectedSector,
        tenureMonths: _tenureMonths,
      );
      setState(() => _aiAnalysis = res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✨ Analisis Kelayakan Gemini AI selesai dihitung!'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingAi = false);
    }
  }

  void _submitApplication() async {
    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 700));

    widget.appState.submitLoanApplication(
      _businessNameController.text,
      _selectedSector,
      _capitalAmount,
      _tenureMonths,
      analysis: _aiAnalysis,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '🎉 Pengajuan Pinjaman Modal Usaha & Proposal AI berhasil dikirim ke Pengurus!'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Ajukan Pinjaman Modal'),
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
            // Banner Info Koperasi
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                children: const [
                  Icon(Icons.verified_user_rounded,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pinjaman produktif bergulir bunga ringan bagi anggota Purna & Keluarga PMI Indramayu.',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Nama Usaha
            const Text(
              'Nama Usaha Produktif',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _businessNameController,
              decoration: const InputDecoration(
                hintText: 'Contoh: Warung Sembako Berkah Purna',
              ),
            ),
            const SizedBox(height: 16),

            // Sektor Usaha
            const Text(
              'Sektor Bidang Usaha',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAF7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedSector,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  items: _sectors.map((s) {
                    return DropdownMenuItem(
                      value: s,
                      child: Text(s,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedSector = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Nominal Kebutuhan Modal
            const Text(
              'Nominal Kebutuhan Modal',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              children: _quickCapitals.map((cap) {
                final isSelected = _capitalAmount == cap;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      onTap: () => setState(() => _capitalAmount = cap),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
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
                          '${(cap / 1000000).toStringAsFixed(0)} Jt',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : AppColors.mutedText,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Tenor
            const Text(
              'Tenor Pengembalian',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              children: [1, 2, 3].map((t) {
                final isSelected = _tenureMonths == t;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      onTap: () => setState(() => _tenureMonths = t),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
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
                          '$t Bulan',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : AppColors.mutedText,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Deskripsi Usaha
            const Text(
              'Rencana Penggunaan Modal Usaha',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Jelaskan rencana pembelian barang dan penjualan...',
              ),
            ),
            const SizedBox(height: 20),

            // Box AI Generator
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5ED),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.auto_awesome_rounded,
                          color: AppColors.primary, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Generator Proposal & Kelayakan AI',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'AI akan mensimulasikan arus kas pedesaan di Indramayu untuk mempercepat persetujuan pinjaman.',
                    style: TextStyle(fontSize: 11, color: AppColors.primary),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _isGeneratingAi ? null : _runAiAnalysis,
                    icon: _isGeneratingAi
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.flash_on_rounded, size: 16),
                    label: Text(_isGeneratingAi
                        ? 'Sedang Menghitung Arus Kas AI...'
                        : 'Jalankan Analisis Kelayakan Gemini AI'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(42),
                    ),
                  ),

                  // Hasil Analisis AI
                  if (_aiAnalysis != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Skor: ${_aiAnalysis!.feasibilityScore}/100',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _aiAnalysis!.scoreLabel.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Proyeksi Laba Bersih: ${_formatRupiah(_aiAnalysis!.projectedNetProfit)} / bulan',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark),
                          ),
                          Text(
                            'Angsuran Koperasi: ${_formatRupiah(_aiAnalysis!.monthlyInstallment)} / bulan',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mutedText),
                          ),
                          Text(
                            'Surplus Aman Kas: ${_formatRupiah(_aiAnalysis!.surplusMargin)} / bulan',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _aiAnalysis!.aiAdvice,
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.mutedText,
                                height: 1.4),
                          ),
                          const Divider(height: 18),
                          const Text(
                            'Alokasi Anggaran Belanja Modal:',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ..._aiAnalysis!.costItems.map((ci) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('• ${ci.label}',
                                        style: const TextStyle(
                                            fontSize: 9,
                                            color: AppColors.mutedText)),
                                    Text(_formatRupiah(ci.amount),
                                        style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.dark)),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitApplication,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _isSubmitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text('Kirim Pengajuan ${_formatRupiah(_capitalAmount)}'),
            ),
          ],
        ),
      ),
    );
  }
}
