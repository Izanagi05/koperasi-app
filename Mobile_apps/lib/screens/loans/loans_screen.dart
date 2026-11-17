import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/loan_model.dart';
import '../../theme/app_theme.dart';

class LoansScreen extends StatefulWidget {
  final LoanRecord? activeLoan;
  final List<LoanRecord> loanHistory;
  final VoidCallback onOpenApplyLoan;
  final VoidCallback onOpenPayInstallment;
  final Future<void> Function()? onRefresh;

  const LoansScreen({
    super.key,
    required this.activeLoan,
    required this.loanHistory,
    required this.onOpenApplyLoan,
    required this.onOpenPayInstallment,
    this.onRefresh,
  });

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  int _selectedTab = 0; // 0: Aktif, 1: Riwayat

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final loan = widget.activeLoan;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Pinjaman Modal Usaha'),
        automaticallyImplyLeading: false,
        actions: [
          if (widget.onRefresh != null)
            IconButton(
              onPressed: () async {
                await widget.onRefresh!();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data pinjaman disinkronkan dengan website.'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.sync_rounded),
              tooltip: 'Sinkronisasi Realtime',
            ),
          IconButton(
            onPressed: widget.onOpenApplyLoan,
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
            tooltip: 'Ajukan Pinjaman Baru',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: widget.onRefresh ?? () async {},
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tab Selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSegmentButton(
                      index: 0,
                      label: 'Pinjaman Aktif (${loan != null ? 1 : 0})',
                    ),
                  ),
                  Expanded(
                    child: _buildSegmentButton(
                      index: 1,
                      label: 'Riwayat Lunas (${widget.loanHistory.length})',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_selectedTab == 0) ...[
              if (loan != null) ...[
                // Card Pinjaman Aktif
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                                  child: const Icon(Icons.business_center_rounded,
                                      size: 18, color: AppColors.primary),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        loan.businessSector,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        loan.loanNumber,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.dark,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'BERJALAN',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        loan.businessName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildLoanDataCol('Pokok Pinjaman', _formatRupiah(loan.principalAmount)),
                          ),
                          Expanded(
                            child: _buildLoanDataCol('Sisa Pelunasan', _formatRupiah(loan.remainingBalance), isHighlight: true),
                          ),
                          Expanded(
                            child: _buildLoanDataCol('Tenor', '${loan.tenureMonths} Bulan', alignEnd: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Proposal AI Score Card
                      if (loan.aiProposalSummary != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded,
                                  size: 16, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Skor Kelayakan AI: ${loan.aiProposalSummary!['feasibilityScore']}/100 • ${loan.aiProposalSummary!['recommendation']}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Timeline 3 Bulan Cicilan
                      const Text(
                        'Jadwal Angsuran & Pelunasan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...loan.installments.map((inst) => _buildInstallmentTile(inst)),
                      const SizedBox(height: 16),

                      // CTA Bayar Cicilan
                      ElevatedButton.icon(
                        onPressed: widget.onOpenPayInstallment,
                        icon: const Icon(Icons.payment_rounded, size: 18),
                        label: const Text('Bayar Angsuran Aktif (AI OCR)'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Text(
                          'Info SHU & Rollover: Admin awal ${_formatRupiah(loan.adminFee)} masuk 100% ke SHU. Jika belum lunas lewat 3 bulan, otomatis diperpanjang (+Rp 30.000/siklus 3 bulan) masuk ke SHU anggota.',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF166534),
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Kosong: Belum ada pinjaman
                _buildEmptyLoanCard(),
              ],
            ] else ...[
              // Tab Riwayat
              if (widget.loanHistory.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Column(
                    children: const [
                      Icon(Icons.history_edu_rounded, size: 48, color: AppColors.lightText),
                      SizedBox(height: 12),
                      Text(
                        'Belum Ada Riwayat Pinjaman',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.dark),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Pinjaman modal usaha yang telah lunas 100% akan tercatat di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppColors.mutedText),
                      ),
                    ],
                  ),
                )
              else
                ...widget.loanHistory.map((lh) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      child: InkWell(
                        onTap: () => _showLoanDetailSheet(lh),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lh.businessName,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.dark),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${lh.loanNumber} • Lunas 100% • Ketuk rincian',
                                      style: const TextStyle(fontSize: 10.5, color: AppColors.mutedText),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _formatRupiah(lh.principalAmount),
                                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary, fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 2),
                                  const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.lightText),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )),
            ],

            const SizedBox(height: 20),
            // Floating Apply Loan Card
            OutlinedButton.icon(
              onPressed: widget.onOpenApplyLoan,
              icon: const Icon(Icons.add_business_rounded, color: AppColors.primary),
              label: const Text(
                '+ Ajukan Pinjaman Modal Usaha Baru (AI)',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildSegmentButton({required int index, required String label}) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.mutedText,
          ),
        ),
      ),
    );
  }

  Widget _buildLoanDataCol(String label, String value, {bool isHighlight = false, bool alignEnd = false}) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.lightText),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: isHighlight ? AppColors.primary : AppColors.dark,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildInstallmentTile(LoanInstallment inst) {
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (inst.status) {
      case InstallmentStatus.paid:
        statusColor = AppColors.primary;
        statusLabel = 'Lunas';
        statusIcon = Icons.check_circle_rounded;
        break;
      case InstallmentStatus.due:
        statusColor = const Color(0xFFE11D48);
        statusLabel = 'Jatuh Tempo';
        statusIcon = Icons.error_outline_rounded;
        break;
      case InstallmentStatus.upcoming:
        statusColor = AppColors.lightText;
        statusLabel = 'Mendatang';
        statusIcon = Icons.schedule_rounded;
        break;
    }

    final isClickable = inst.status == InstallmentStatus.due || inst.status == InstallmentStatus.paid;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (inst.status == InstallmentStatus.due) {
            widget.onOpenPayInstallment();
          } else if (inst.status == InstallmentStatus.paid) {
            _showPaidReceiptSheet(inst);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Angsuran Bulan ke-${inst.monthIndex} jatuh tempo pada ${inst.dueDate}.'),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: inst.status == InstallmentStatus.due ? const Color(0xFFFFF1F2) : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: inst.status == InstallmentStatus.due ? const Color(0xFFFECDD3) : AppColors.cardBorder,
            ),
          ),
          child: Row(
            children: [
              Icon(statusIcon, size: 18, color: statusColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Bulan ke-${inst.monthIndex}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      inst.status == InstallmentStatus.paid
                          ? 'Ketuk untuk bukti bayar'
                          : (inst.status == InstallmentStatus.due
                              ? 'Jatuh tempo • Bayar →'
                              : inst.dueDate),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: inst.status == InstallmentStatus.paid
                            ? AppColors.primary
                            : (inst.status == InstallmentStatus.due
                                ? const Color(0xFFE11D48)
                                : AppColors.mutedText),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatRupiah(inst.nominal),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: inst.status == InstallmentStatus.paid
                          ? AppColors.primary
                          : AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (isClickable) ...[
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppColors.lightText),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showPaidReceiptSheet(LoanInstallment inst) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.receipt_rounded, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bukti Pelunasan Angsuran ke-${inst.monthIndex}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.dark),
                      ),
                      const Text(
                        'Telah diverifikasi oleh AI Vision & Bendahara Koperasi',
                        style: TextStyle(fontSize: 10.5, color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  _buildReceiptRow('Nominal Dibayar', _formatRupiah(inst.nominal), isBold: true),
                  const Divider(height: 18),
                  _buildReceiptRow('Jatuh Tempo', inst.dueDate),
                  const SizedBox(height: 8),
                  _buildReceiptRow('Tanggal Terbayar', inst.paidAt ?? inst.dueDate),
                  const SizedBox(height: 8),
                  _buildReceiptRow('No. Referensi Struk', inst.receiptNumber ?? 'REC-2026-PMI-${inst.monthIndex}88'),
                  const SizedBox(height: 8),
                  _buildReceiptRow('Status Verifikasi', '✓ Lunas Terverifikasi', statusColor: AppColors.primary),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoanDetailSheet(LoanRecord lh) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.verified_rounded, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lh.businessName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.dark),
                      ),
                      Text(
                        '${lh.loanNumber} • Lunas 100%',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.primary, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  _buildReceiptRow('Plafon Pokok', _formatRupiah(lh.principalAmount), isBold: true),
                  const Divider(height: 18),
                  _buildReceiptRow('Sektor Usaha', lh.businessSector),
                  const SizedBox(height: 8),
                  _buildReceiptRow('Tenor', '${lh.tenureMonths} Bulan'),
                  const SizedBox(height: 8),
                  _buildReceiptRow('Sisa Pelunasan', 'Rp 0 (Lunas Total)', statusColor: AppColors.primary),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Rincian Cicilan Terselesaikan:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.dark),
            ),
            const SizedBox(height: 8),
            ...lh.installments.map((inst) => Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Bulan ke-${inst.monthIndex} • Lunas', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                  Text(_formatRupiah(inst.nominal), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
            )),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, Color? statusColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.mutedText)),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: statusColor ?? AppColors.dark,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyLoanCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: const [
          Icon(Icons.business_center_outlined, size: 48, color: AppColors.primary),
          SizedBox(height: 12),
          Text(
            'Tidak Ada Pinjaman Aktif',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.dark),
          ),
          SizedBox(height: 6),
          Text(
            'Ajukan fasilitas pinjaman modal usaha produktif bergulir dengan bunga ringan khusus bagi anggota Purna PMI.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.mutedText, height: 1.4),
          ),
        ],
      ),
    );
  }
}
