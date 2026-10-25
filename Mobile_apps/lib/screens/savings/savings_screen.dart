import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../models/savings_model.dart';
import '../../theme/app_theme.dart';

class SavingsScreen extends StatefulWidget {
  final MemberProfile member;
  final List<SavingsTransaction> savingsHistory;
  final VoidCallback onOpenDeposit;
  final Future<void> Function()? onRefresh;

  const SavingsScreen({
    super.key,
    required this.member,
    required this.savingsHistory,
    required this.onOpenDeposit,
    this.onRefresh,
  });

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  SavingsType? _filterType; // null for ALL
  bool _showShuDialog = false;

  String _formatRupiah(int amount) {
    final formatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final totalSimpanan = member.totalSimpanan;
    final estimatedShu = (totalSimpanan * 0.085).round();

    final filtered = widget.savingsHistory.where((tx) {
      if (_filterType == null) return true;
      return tx.type == _filterType;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Simpanan Anggota'),
        automaticallyImplyLeading: false,
        actions: [
          if (widget.onRefresh != null)
            IconButton(
              icon: const Icon(Icons.sync_rounded),
              onPressed: () async {
                await widget.onRefresh!();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data simpanan disinkronkan dengan website.'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              },
              tooltip: 'Sinkronisasi Realtime',
            ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded,
                color: AppColors.primary),
            onPressed: () => setState(() => _showShuDialog = !_showShuDialog),
            tooltip: 'Estimasi SHU & Bunga',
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
                      children: const [
                        Icon(Icons.trending_up_rounded,
                            size: 18, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text(
                          'Estimasi Bagi Hasil SHU Tahun 2026',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Berdasarkan akumulasi saldo simpanan Anda (${_formatRupiah(totalSimpanan)}), deviden SHU akhir tahun Anda diproyeksikan mencapai ${_formatRupiah(estimatedShu)}. Semakin aktif menabung sukarela dan bertransaksi, semakin besar porsi SHU yang Anda peroleh!',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF075D20), height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 1. Total Simpanan Card
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF075D20),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 14,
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
                    children: const [
                      Text(
                        'Total Saldo Simpanan',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70),
                      ),
                      Text(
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
                    _formatRupiah(totalSimpanan),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3 Grid Kategori Simpanan
                  Row(
                    children: [
                      Expanded(
                        child: _buildMiniSavingsBox(
                          title: 'POKOK',
                          amount: _formatRupiah(member.simpananPokok),
                          sub: '✓ Lunas 100%',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMiniSavingsBox(
                          title: 'WAJIB',
                          amount: _formatRupiah(member.simpananWajib),
                          sub: 'Rp 50rb/bln',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMiniSavingsBox(
                          title: 'SUKARELA',
                          amount: _formatRupiah(member.simpananSukarela),
                          sub: 'Bisa ditarik',
                          isHighlight: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Tombol Setor Sukarela
                  ElevatedButton.icon(
                    onPressed: widget.onOpenDeposit,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('+ Setor Simpanan Sukarela Sekarang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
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
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        size: 20, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Sahabat AI Savings Coach',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '"Hasil analisis kas warung Bu Siti menunjukkan surplus harian rata-rata Rp 45.000. Jika disisihkan Rp 25.000/hari ke Simpanan Sukarela, dalam sebulan terkumpul Rp 750.000 yang dapat melunasi separuh angsuran pinjaman!"',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF075D20),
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
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Mutasi Simpanan',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark),
                      ),
                      Text(
                        '${filtered.length} Transaksi',
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.lightText),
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
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Belum ada transaksi pada kategori ini.',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.lightText),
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
    bool isHighlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isHighlight
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: isHighlight
            ? Border.all(color: Colors.white30, width: 1)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70)),
          const SizedBox(height: 4),
          Text(amount,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
          const SizedBox(height: 2),
          Text(sub,
              style: TextStyle(
                  fontSize: 8,
                  color: isHighlight ? const Color(0xFF6EE7B7) : Colors.white60)),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, SavingsType? type) {
    final isSelected = _filterType == type;
    return InkWell(
      onTap: () => setState(() => _filterType = type),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF4F7F5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.mutedText,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTile(SavingsTransaction tx) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_downward_rounded,
                    size: 16, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simpanan ${tx.typeLabel}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark),
                  ),
                  Text(
                    '${tx.date} • ${tx.methodLabel}',
                    style: const TextStyle(
                        fontSize: 9, color: AppColors.lightText),
                  ),
                ],
              ),
            ],
          ),
          Text(
            '+${_formatRupiah(tx.amount)}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
