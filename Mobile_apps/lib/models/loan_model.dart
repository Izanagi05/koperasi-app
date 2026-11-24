enum InstallmentStatus { paid, due, upcoming }
enum LoanStatus { submitted, approved, active, paidOff }

String _formatShortIndoDate(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return '';
  final dt = DateTime.tryParse(s);
  if (dt == null) return s.length >= 10 ? s.substring(0, 10) : s;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

class LoanInstallment {
  final int? installmentId;
  final int monthIndex;
  final int nominal;
  final String dueDate;
  InstallmentStatus status;
  String? paidAt;
  String? receiptNumber;

  LoanInstallment({
    this.installmentId,
    required this.monthIndex,
    required this.nominal,
    required this.dueDate,
    required this.status,
    this.paidAt,
    this.receiptNumber,
  });

  factory LoanInstallment.fromJson(Map<String, dynamic> json) {
    InstallmentStatus parseStatus(String? s) {
      final st = (s ?? '').toUpperCase();
      if (st.contains('PAID') || st.contains('LUNAS') || st.contains('DIBAYAR')) {
        return InstallmentStatus.paid;
      }
      if (st.contains('DUE') ||
          st.contains('JATUH') ||
          st.contains('TERLAMBAT') ||
          st.contains('BELUM')) {
        return InstallmentStatus.due;
      }
      return InstallmentStatus.upcoming;
    }

    final rawNominal = json['total_tagihan'] ??
        json['sisa_tagihan'] ??
        json['nominal_angsuran'] ??
        json['amount'] ??
        json['nominal'];
    final int nominal = rawNominal is int
        ? rawNominal
        : (double.tryParse(rawNominal?.toString() ?? '0') ?? 0).toInt();

    final monthIdx = json['nomor_angsuran'] ?? json['monthNumber'] ?? json['monthIndex'] ?? 1;
    final rawInstId = json['id_angsuran'] ?? json['id'];

    final rawDue = (json['tanggal_jatuh_tempo'] ?? json['dueDate'] ?? json['due_date'] ?? '').toString();
    final rawPaid = (json['tanggal_bayar'] ?? json['paidAt'] ?? json['paid_at'])?.toString();

    return LoanInstallment(
      installmentId: rawInstId is int ? rawInstId : int.tryParse(rawInstId?.toString() ?? ''),
      monthIndex: monthIdx is int ? monthIdx : int.tryParse(monthIdx.toString()) ?? 1,
      nominal: nominal,
      dueDate: _formatShortIndoDate(rawDue),
      status: parseStatus(json['status']?.toString()),
      paidAt: rawPaid != null ? _formatShortIndoDate(rawPaid) : null,
      receiptNumber: (json['receiptNumber'] ?? json['receipt_number'])?.toString(),
    );
  }
}

class LoanRecord {
  final String id;
  final String loanNumber;
  final String businessName;
  final String businessSector;
  final int principalAmount;
  final int tenureMonths;
  final int adminFee;
  final int monthlyInstallment;
  int remainingBalance;
  final String disbursedDate;
  LoanStatus status;
  final List<LoanInstallment> installments;
  final Map<String, dynamic>? aiProposalSummary;

  LoanRecord({
    required this.id,
    required this.loanNumber,
    required this.businessName,
    required this.businessSector,
    required this.principalAmount,
    required this.tenureMonths,
    required this.adminFee,
    required this.monthlyInstallment,
    required this.remainingBalance,
    required this.disbursedDate,
    required this.status,
    required this.installments,
    this.aiProposalSummary,
  });

  factory LoanRecord.fromJson(Map<String, dynamic> json) {
    LoanStatus parseLoanStatus(String? s) {
      final st = (s ?? '').toUpperCase().trim();
      if (st == 'AKTIF' || st.contains('ACTIVE') || st.contains('BERJALAN') || st == 'MACET') {
        return LoanStatus.active;
      }
      if (st == 'LUNAS' || st.contains('PAID')) return LoanStatus.paidOff;
      if (st == 'DISETUJUI' || st.contains('APPROV')) return LoanStatus.approved;
      return LoanStatus.submitted;
    }

    int toIntVal(dynamic val, [int fallback = 0]) {
      if (val == null) return fallback;
      if (val is int) return val;
      if (val is double) return val.toInt();
      return (double.tryParse(val.toString()) ?? fallback).toInt();
    }

    final jenisObj = (json['jenis_pinjaman'] ?? json['jenisPinjaman']) as Map<String, dynamic>?;
    final int principal = toIntVal(
      json['jumlah_pokok_disetujui'] ??
          json['jumlah_pokok_pengajuan'] ??
          json['principalAmount'] ??
          json['principal_amount'],
    );
    final int tenor = toIntVal(
      json['tenor_bulan_disetujui'] ??
          json['tenor_bulan_diajukan'] ??
          json['tenorMonths'] ??
          json['tenor_months'],
      6,
    );
    final int remaining = toIntVal(
      json['sisa_pinjaman'] ??
          json['total_kewajiban'] ??
          json['remainingBalance'] ??
          json['remaining_balance'],
      principal,
    );
    final int adminFee = toIntVal(
      jenisObj?['biaya_administrasi'] ??
          json['totalAdminFees'] ??
          json['adminFee'] ??
          json['admin_fee'],
      30000,
    );
    final int monthly = toIntVal(
      json['monthlyInstallment'] ?? json['monthly_installment'],
    );

    final List<LoanInstallment> installmentsList = [];
    if (json['installments'] is List) {
      for (final i in (json['installments'] as List)) {
        if (i is Map<String, dynamic>) {
          installmentsList.add(LoanInstallment.fromJson(i));
        }
      }
    } else if (json['periode'] is List) {
      for (final p in (json['periode'] as List)) {
        if (p is Map<String, dynamic> && p['angsuran'] is List) {
          for (final a in (p['angsuran'] as List)) {
            if (a is Map<String, dynamic>) {
              installmentsList.add(LoanInstallment.fromJson(a));
            }
          }
        }
      }
    }

    // Tandai 1 angsuran belum lunas pertama sebagai due jika semuanya upcoming pada pinjaman aktif
    final parsedStatus = parseLoanStatus(json['status']?.toString());
    if (parsedStatus == LoanStatus.active &&
        installmentsList.isNotEmpty &&
        !installmentsList.any((i) => i.status == InstallmentStatus.due)) {
      for (final inst in installmentsList) {
        if (inst.status != InstallmentStatus.paid) {
          inst.status = InstallmentStatus.due;
          break;
        }
      }
    }

    final int computedMonthly = monthly > 0
        ? monthly
        : (installmentsList.isNotEmpty && installmentsList.first.nominal > 0
            ? installmentsList.first.nominal
            : (tenor > 0 ? (principal / tenor).round() : 0));

    return LoanRecord(
      id: (json['id_pinjaman'] ?? json['id'] ?? '').toString(),
      loanNumber: (json['nomor_pengajuan'] ??
              json['loanNumber'] ??
              json['loan_number'] ??
              'LOAN-${json['id_pinjaman'] ?? '001'}')
          .toString(),
      businessName: (json['tujuan'] ??
              json['businessName'] ??
              json['purpose'] ??
              'Usaha Produktif Purna PMI')
          .toString(),
      businessSector: (jenisObj?['nama'] ??
              json['businessSector'] ??
              'Pinjaman Modal Usaha')
          .toString(),
      principalAmount: principal,
      tenureMonths: tenor,
      adminFee: adminFee,
      monthlyInstallment: computedMonthly,
      remainingBalance: remaining,
      disbursedDate: _formatShortIndoDate((json['tanggal_pengajuan'] ??
              json['applicationDate'] ??
              json['disbursedDate'] ??
              json['created_at'] ??
              '')
          .toString()),
      status: parsedStatus,
      installments: installmentsList,
      aiProposalSummary: json['aiProposalSummary'] as Map<String, dynamic>?,
    );
  }

  bool get hasDueInstallment =>
      installments.any((i) => i.status == InstallmentStatus.due);

  int get paidInstallmentsCount =>
      installments.where((i) => i.status == InstallmentStatus.paid).length;

  int get dueInstallmentsCount =>
      installments.where((i) => i.status == InstallmentStatus.due).length;

  LoanInstallment? get currentDueInstallment => installments.cast<LoanInstallment?>().firstWhere(
        (i) => i?.status == InstallmentStatus.due,
        orElse: () => null,
      );
}
