import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/ai_analysis_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/formatted_ai_text.dart';
import '../../widgets/top_notification.dart';

class ApplyLoanScreen extends StatefulWidget {
  final AppState appState;

  const ApplyLoanScreen({super.key, required this.appState});

  @override
  State<ApplyLoanScreen> createState() => _ApplyLoanScreenState();
}

class _ApplyLoanScreenState extends State<ApplyLoanScreen> {
  final _businessNameController = TextEditingController(
    text: 'Warung Sembako & Olahan Hasil Tani',
  );
  final _descController = TextEditingController(
    text:
        'Pengadaan stok beras, minyak goreng, dan pengembangan produk olahan keripik mangga kemasan khas Indramayu.',
  );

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

  @override
  void dispose() {
    _businessNameController.dispose();
    _descController.dispose();
    super.dispose();
  }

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
        TopNotification.success(
          context,
          'Analisis Kelayakan Gemini AI selesai dihitung!',
          title: 'Sahabat AI Koperasi',
        );
      }
    } catch (_) {
      if (mounted) {
        TopNotification.error(
          context,
          'Gagal melakukan analisis AI. Silakan periksa koneksi dan coba lagi.',
          title: 'Analisis AI',
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingAi = false);
    }
  }

  void _submitApplication() async {
    if (widget.appState.isCalon) {
      TopNotification.warning(
        context,
        'Akun Anda masih berstatus Calon Anggota. Pengajuan pinjaman hanya dapat dilakukan setelah verifikasi berkas dan penyetoran Simpanan Pokok di kantor Koperasi.',
        title: 'Akses Dibatasi',
      );
      return;
    }

    if (_businessNameController.text.trim().isEmpty) {
      TopNotification.error(
        context,
        'Nama usaha produktif wajib diisi sebelum mengajukan pinjaman.',
        title: 'Form Belum Lengkap',
      );
      return;
    }
    setState(() => _isSubmitting = true);

    final res = await widget.appState.submitLoanApplication(
      _businessNameController.text.trim(),
      _selectedSector,
      _capitalAmount,
      _tenureMonths,
      analysis: _aiAnalysis,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      TopNotification.success(
        context,
        res['message']?.toString() ??
            'Pengajuan Pinjaman Modal Usaha berhasil dikirim ke Pengurus!',
      );
    } else {
      TopNotification.error(
        context,
        res['message']?.toString() ??
            'Pengajuan pinjaman gagal diproses server.',
        title: 'Pengajuan Gagal',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final estimatedMonthly = (_capitalAmount / _tenureMonths).round();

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
                  // 1. HERO HEADER EMERALD-TO-CANVAS + SIMULASI PINJAMAN CARD
                  _buildHeroHeader(estimatedMonthly),

                  // 2. FORM PENGAJUAN & ANALISIS AI
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Card Data Usaha
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _sectionCardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Profil Usaha Produktif'),
                              const SizedBox(height: 14),
                              _buildFieldLabel('Nama Usaha'),
                              TextField(
                                controller: _businessNameController,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Contoh: Warung Sembako Berkah Purna',
                                ),
                              ),
                              const SizedBox(height: 14),
                              _buildFieldLabel('Sektor Bidang Usaha'),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedSector,
                                    isExpanded: true,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                    ),
                                    items: _sectors.map((s) {
                                      return DropdownMenuItem(
                                        value: s,
                                        child: Text(
                                          s,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.dark,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedSector = val);
                                      }
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _buildFieldLabel('Rencana Penggunaan Modal'),
                              TextField(
                                controller: _descController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Jelaskan rencana pembelian barang dan penjualan...',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Card Plafon & Tenor
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _sectionCardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Nominal & Tenor Pengembalian'),
                              const SizedBox(height: 14),
                              _buildFieldLabel('Pilih Nominal Modal'),
                              Row(
                                children: _quickCapitals.map((cap) {
                                  final isSelected = _capitalAmount == cap;
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: InkWell(
                                        onTap: () =>
                                            setState(() => _capitalAmount = cap),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? const Color(0xFF111827)
                                                : AppColors.background,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? const Color(0xFF111827)
                                                  : AppColors.cardBorder,
                                            ),
                                          ),
                                          child: Text(
                                            '${(cap / 1000000).toStringAsFixed(0)} Jt',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected
                                                  ? Colors.white
                                                  : AppColors.dark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 14),
                              _buildFieldLabel('Tenor Pengembalian'),
                              Row(
                                children: [1, 2, 3].map((t) {
                                  final isSelected = _tenureMonths == t;
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: InkWell(
                                        onTap: () =>
                                            setState(() => _tenureMonths = t),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? const Color(0xFF111827)
                                                : AppColors.background,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? const Color(0xFF111827)
                                                  : AppColors.cardBorder,
                                            ),
                                          ),
                                          child: Text(
                                            '$t Bulan',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected
                                                  ? Colors.white
                                                  : AppColors.dark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Card Sahabat AI Kelayakan (Gaya Onboarding Slide 3)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _sectionCardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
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
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Generator Proposal Sahabat AI',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.dark,
                                          ),
                                        ),
                                        SizedBox(height: 1),
                                        Text(
                                          'Simulasikan arus kas usaha sebelum mengirim',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.mutedText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 46,
                                child: TextButton.icon(
                                  onPressed:
                                      _isGeneratingAi ? null : _runAiAnalysis,
                                  icon: _isGeneratingAi
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.primary,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.auto_awesome_rounded,
                                          size: 17,
                                        ),
                                  label: Text(
                                    _isGeneratingAi
                                        ? 'Menghitung Arus Kas AI...'
                                        : 'Analisis Kelayakan Gemini AI',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    backgroundColor: AppColors.primaryLight,
                                    foregroundColor: AppColors.primaryDark,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: const BorderSide(
                                        color: AppColors.primaryBorder,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              if (_aiAnalysis != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Skor: ${_aiAnalysis!.feasibilityScore}/100',
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primaryDark,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryLight,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: AppColors.primaryBorder,
                                              ),
                                            ),
                                            child: Text(
                                              _aiAnalysis!.scoreLabel
                                                  .toUpperCase(),
                                              style: iOSTypography.pill(
                                                color: AppColors.primaryDark,
                                                fontSize: 9.5,
                                                weight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Proyeksi Laba Bersih: ${_formatRupiah(_aiAnalysis!.projectedNetProfit)} / bulan',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.dark,
                                        ),
                                      ),
                                      Text(
                                        'Estimasi Angsuran: ${_formatRupiah(_aiAnalysis!.monthlyInstallment)} / bulan',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.mutedText,
                                        ),
                                      ),
                                      Text(
                                        'Surplus Kas Aman: ${_formatRupiah(_aiAnalysis!.surplusMargin)} / bulan',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      FormattedAiText(
                                        text: _aiAnalysis!.aiAdvice,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.mutedText,
                                          height: 1.45,
                                        ),
                                        boldColor: AppColors.dark,
                                        boldWeight: FontWeight.w700,
                                      ),
                                      const Divider(
                                        height: 18,
                                        color: AppColors.cardBorder,
                                      ),
                                      const Text(
                                        'Alokasi Anggaran Belanja Modal',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.dark,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      ..._aiAnalysis!.costItems.map(
                                        (ci) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 4,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '• ${ci.label}',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    color: AppColors.mutedText,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                _formatRupiah(ci.amount),
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.dark,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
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
                        _submitApplication();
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
                            'Lanjutkan Pengajuan',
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

  Widget _buildHeroHeader(int estimatedMonthly) {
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
                          'Migrant Care • Modal Produktif',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          'Ajukan Pinjaman Usaha',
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

              // Floating Hero Summary Card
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.primaryBorder),
                          ),
                          child: Text(
                            'SIMULASI PENGAJUAN',
                            style: iOSTypography.pill(
                              color: AppColors.primaryDark,
                              fontSize: 10,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Tenor $_tenureMonths Bulan',
                          style: iOSTypography.footnote(
                            color: AppColors.mutedText,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _formatRupiah(_capitalAmount),
                      style: iOSTypography.heroBalance(
                        color: AppColors.dark,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Estimasi cicilan pokok ± ${_formatRupiah(estimatedMonthly)} / bulan',
                      style: iOSTypography.footnote(
                        color: AppColors.primaryDark,
                        weight: FontWeight.w600,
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

  Widget _buildFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedText,
        ),
      ),
    );
  }
}
