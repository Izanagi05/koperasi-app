import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../models/savings_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/top_notification.dart';
import 'deposit_screen.dart';

class SavingsScreen extends StatefulWidget {
  final MemberProfile member;
  final List<SavingsTransaction> savingsHistory;
  final VoidCallback onOpenDeposit;
  final Future<void> Function()? onRefresh;
  final AppState? appState;

  const SavingsScreen({
    super.key,
    required this.member,
    required this.savingsHistory,
    required this.onOpenDeposit,
    this.onRefresh,
    this.appState,
  });

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  SavingsType? _filterType; // null for ALL
  bool _showShuDialog = false;

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    TopNotification.info(context, message);
  }

  void _openDepositWithType(SavingsType type) {
    if (widget.appState != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) =>
                  DepositScreen(appState: widget.appState!, initialType: type),
        ),
      );
    } else {
      widget.onOpenDeposit();
    }
  }

  void _showTransactionDetailSheet(SavingsTransaction tx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Status Icon & Title
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Setoran Simpanan Berhasil',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  '+${_formatRupiah(tx.amount)}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Detail List Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    _buildDetailRow(
                      label: 'Jenis Simpanan',
                      value: 'Simpanan ${tx.typeLabel}',
                      isBold: true,
                    ),
                    const Divider(height: 16, thickness: 0.8),
                    _buildDetailRow(label: 'Tanggal & Waktu', value: tx.date),
                    const Divider(height: 16, thickness: 0.8),
                    _buildDetailRow(
                      label: 'Kanal Pembayaran',
                      value: tx.methodLabel,
                    ),
                    const Divider(height: 16, thickness: 0.8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'No. Referensi',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mutedText,
                          ),
                        ),
                        InkWell(
                          onTap:
                              () => _copyToClipboard(
                                tx.referenceNumber,
                                'No. referensi berhasil disalin!',
                              ),
                          borderRadius: BorderRadius.circular(6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tx.referenceNumber,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, thickness: 0.8),
                    _buildDetailRow(
                      label: 'Status Mutasi',
                      value: tx.status,
                      valueColor: AppColors.primary,
                      isBold: true,
                    ),
                    if (tx.note != null && tx.note!.isNotEmpty) ...[
                      const Divider(height: 16, thickness: 0.8),
                      _buildDetailRow(label: 'Catatan', value: tx.note!),
                    ],
                  ],
                ),
              ),

              // Bukti Transfer Preview (jika ada)
              if (tx.proofImageUrl != null && tx.proofImageUrl!.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _buildProofThumbnail(tx.proofImageUrl!),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Struk Transfer Terlampir',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Telah diverifikasi oleh AI Vision & Koperasi',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Tombol Tutup
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Tutup Rincian'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProofThumbnail(String url) {
    if (url.startsWith('data:image')) {
      try {
        final commaIdx = url.indexOf(',');
        final base64Str = commaIdx != -1 ? url.substring(commaIdx + 1) : url;
        final bytes = base64Decode(base64Str);
        return Image.memory(bytes, width: 50, height: 50, fit: BoxFit.cover);
      } catch (_) {}
    }
    return Image.network(
      url,
      width: 50,
      height: 50,
      fit: BoxFit.cover,
      errorBuilder:
          (_, __, ___) => Container(
            width: 50,
            height: 50,
            color: AppColors.cardBorder,
            child: const Icon(
              Icons.receipt_rounded,
              size: 24,
              color: AppColors.primary,
            ),
          ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    Color? valueColor,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: valueColor ?? AppColors.dark,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final totalSimpanan = member.totalSimpanan;
    final shuAlloc = widget.appState?.myShuReport?['myAllocation'] as Map<String, dynamic>?;
    final estimatedShu = (shuAlloc?['totalShuDiterima'] as num?)?.round() ?? 0;
    final modalShu = (shuAlloc?['shuJasaModal'] as num?)?.round() ?? 0;
    final pinjamanShu = (shuAlloc?['shuJasaPinjaman'] as num?)?.round() ?? 0;

    final filtered =
        widget.savingsHistory.where((tx) {
          if (_filterType == null) return true;
          return tx.type == _filterType;
        }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Migrant Care • Rekening Anggota',
              style: iOSTypography.caption2(
                color: AppColors.mutedText,
                weight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Simpanan Anggota',
              style: iOSTypography.headline(
                color: AppColors.dark,
                weight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.cardBorder),
        ),
        actions: [
          if (widget.onRefresh != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Tooltip(
                message: 'Sinkronisasi Data',
                child: InkWell(
                  onTap: () async {
                    await widget.onRefresh!();
                    if (context.mounted) {
                      TopNotification.success(
                        context,
                        'Data simpanan berhasil disinkronkan!',
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Icon(
                      Icons.sync_rounded,
                      color: AppColors.textMain,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'Estimasi SHU & Bunga',
              child: InkWell(
                onTap: () => setState(() => _showShuDialog = !_showShuDialog),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _showShuDialog
                        ? AppColors.primaryLight
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _showShuDialog
                          ? AppColors.primaryBorder
                          : AppColors.cardBorder,
                    ),
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: widget.onRefresh ?? () async {},
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // SHU Info Banner jika di-tap
              if (_showShuDialog) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.trending_up_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Estimasi Bagi Hasil SHU Tahun 2026',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => setState(() => _showShuDialog = false),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pool SHU berasal 100% dari biaya admin pinjaman (Rp 30.000/siklus 3 bulan) & pendapatan koperasi: 60% Jasa Modal (Simpok+Simwa) + 40% Jasa Pinjaman. Estimasi SHU Anda saat ini: ${_formatRupiah(estimatedShu)} (Modal ${_formatRupiah(modalShu)} + Pinjaman ${_formatRupiah(pinjamanShu)}).',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryDark,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 1. Total Simpanan Hero Card
              Container(
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.20),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Flexible(
                                child: Text(
                                  'Total Saldo Simpanan',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white70,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                onTap:
                                    () =>
                                        widget.appState?.toggleBalanceSensor(),
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    (widget.appState?.isBalanceSensorActive ??
                                            false)
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 16,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'DIJAMIN KOPERASI',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (widget.appState?.isBalanceSensorActive ?? false)
                          ? 'Rp ••••••••••'
                          : _formatRupiah(totalSimpanan),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3 Interactive Mini Boxes (POKOK, WAJIB, SUKARELA)
                    Row(
                      children: [
                        Expanded(
                          child: _buildMiniSavingsBox(
                            title: 'POKOK',
                            amount:
                                (widget.appState?.isBalanceSensorActive ??
                                        false)
                                    ? 'Rp ••••••'
                                    : _formatRupiah(member.simpananPokok),
                            sub:
                                member.simpananPokok >= 1000000
                                    ? 'Lunas 100%'
                                    : (member.simpananPokok > 0
                                        ? 'Tahap 1'
                                        : 'Belum Setor'),
                            type: SavingsType.pokok,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMiniSavingsBox(
                            title: 'WAJIB',
                            amount:
                                (widget.appState?.isBalanceSensorActive ??
                                        false)
                                    ? 'Rp ••••••'
                                    : _formatRupiah(member.simpananWajib),
                            sub: 'Rp 50rb/bln',
                            type: SavingsType.wajib,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMiniSavingsBox(
                            title: 'SUKARELA',
                            amount:
                                (widget.appState?.isBalanceSensorActive ??
                                        false)
                                    ? 'Rp ••••••'
                                    : _formatRupiah(member.simpananSukarela),
                            sub: 'Bisa ditarik',
                            isHighlight: true,
                            type: SavingsType.sukarela,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Tombol Setor Simpanan
                    ElevatedButton.icon(
                      onPressed: () => _openDepositWithType(
                        _filterType ?? SavingsType.sukarela,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        _filterType == null
                            ? 'Setor Simpanan Sekarang'
                            : 'Setor Simpanan ${_filterType == SavingsType.sukarela ? "Sukarela" : (_filterType == SavingsType.wajib ? "Wajib" : "Pokok")}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primaryDark,
                        iconColor: AppColors.primaryDark,
                        minimumSize: const Size.fromHeight(46),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. AI Savings Coach
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sahabat AI Savings Coach',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '"Halo ${member.fullName}, konsistensi menabung di Simpanan Sukarela akan meningkatkan porsi pembagian SHU tahunan Anda sekaligus memperkuat skor kelayakan pinjaman usaha ${member.activeBusinessName}."',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primaryDark,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Mutasi Simpanan Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.dark.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Riwayat Mutasi Simpanan',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                              letterSpacing: -0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Text(
                            '${filtered.length} Transaksi',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('Semua', null),
                          const SizedBox(width: 6),
                          _buildFilterChip('Sukarela', SavingsType.sukarela),
                          const SizedBox(width: 6),
                          _buildFilterChip('Wajib', SavingsType.wajib),
                          const SizedBox(width: 6),
                          _buildFilterChip('Pokok', SavingsType.pokok),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Column(
                            children: const [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 36,
                                color: AppColors.lightText,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Belum ada transaksi pada kategori ini.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.lightText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...filtered.map((tx) => _buildTransactionTile(tx)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniSavingsBox({
    required String title,
    required String amount,
    required String sub,
    required SavingsType type,
    bool isHighlight = false,
  }) {
    final isFilteringThis = _filterType == type;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            if (_filterType == type) {
              _filterType = null; // Toggle off to show all
            } else {
              _filterType = type; // Filter by this category
            }
          });
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color:
                isFilteringThis
                    ? Colors.white.withValues(alpha: 0.28)
                    : (isHighlight
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.10)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  isFilteringThis
                      ? Colors.white
                      : (isHighlight ? Colors.white30 : Colors.transparent),
              width: isFilteringThis ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70,
                    ),
                  ),
                  if (isFilteringThis)
                    const Icon(
                      Icons.check_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                amount,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                style: TextStyle(
                  fontSize: 8,
                  color: isHighlight ? const Color(0xFF6EE7B7) : Colors.white60,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, SavingsType? type) {
    final isSelected = _filterType == type;
    return InkWell(
      onTap: () => setState(() => _filterType = type),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.mutedText,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTile(SavingsTransaction tx) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _showTransactionDetailSheet(tx),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.arrow_downward_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Simpanan ${tx.typeLabel}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${tx.date} • ${tx.methodLabel}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.lightText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    Text(
                      '+${_formatRupiah(tx.amount)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: AppColors.mutedText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
