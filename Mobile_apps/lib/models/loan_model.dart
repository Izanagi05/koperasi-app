enum InstallmentStatus { paid, due, upcoming }
enum LoanStatus { submitted, approved, active, paidOff }

class LoanInstallment {
  final int monthIndex;
  final int nominal;
  final String dueDate;
  InstallmentStatus status;
  String? paidAt;
  String? receiptNumber;

  LoanInstallment({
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
      if (st.contains('PAID') || st.contains('LUNAS')) return InstallmentStatus.paid;
      if (st.contains('DUE') || st.contains('JATUH')) return InstallmentStatus.due;
      return InstallmentStatus.upcoming;
    }

    final rawNominal = json['amount'] ?? json['nominal'];
    final int nominal = rawNominal is int
        ? rawNominal
        : (double.tryParse(rawNominal?.toString() ?? '0') ?? 0).toInt();

    final monthIdx = json['monthNumber'] ?? json['monthIndex'] ?? 1;

    return LoanInstallment(
      monthIndex: monthIdx is int ? monthIdx : int.tryParse(monthIdx.toString()) ?? 1,
      nominal: nominal,
      dueDate: json['dueDate'] ?? json['due_date'] ?? '',
      status: parseStatus(json['status']),
      paidAt: json['paidAt'] ?? json['paid_at'],
      receiptNumber: json['receiptNumber'] ?? json['receipt_number'],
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
      final st = (s ?? '').toUpperCase();
      if (st.contains('ACTIVE') || st.contains('BERJALAN')) return LoanStatus.active;
      if (st.contains('PAID') || st.contains('LUNAS')) return LoanStatus.paidOff;
      if (st.contains('APPROV')) return LoanStatus.approved;
      return LoanStatus.submitted;
    }

    final rawPrincipal = json['principalAmount'] ?? json['principal_amount'];
    final int principal = rawPrincipal is int
        ? rawPrincipal
        : (double.tryParse(rawPrincipal?.toString() ?? '0') ?? 0).toInt();

    final rawMonthly = json['monthlyInstallment'] ?? json['monthly_installment'];
    final int monthly = rawMonthly is int
        ? rawMonthly
        : (double.tryParse(rawMonthly?.toString() ?? '0') ?? 0).toInt();

    final rawRemaining = json['remainingBalance'] ?? json['remaining_balance'];
    final int remaining = rawRemaining is int
        ? rawRemaining
        : (double.tryParse(rawRemaining?.toString() ?? '0') ?? 0).toInt();

    final rawAdmin = json['totalAdminFees'] ?? json['adminFee'] ?? json['admin_fee'] ?? 30000;
    final int adminFee = rawAdmin is int
        ? rawAdmin
        : (double.tryParse(rawAdmin?.toString() ?? '30000') ?? 30000).toInt();

    final rawTenor = json['tenorMonths'] ?? json['tenor_months'] ?? 6;
    final int tenor = rawTenor is int ? rawTenor : int.tryParse(rawTenor.toString()) ?? 6;

    final rawInstallments = json['installments'] as List<dynamic>? ?? [];
    final installmentsList = rawInstallments
        .map((i) => LoanInstallment.fromJson(i as Map<String, dynamic>))
        .toList();

    return LoanRecord(
      id: json['id']?.toString() ?? '',
      loanNumber: json['loanNumber'] ?? json['loan_number'] ?? 'LOAN-001',
      businessName: json['businessName'] ?? json['purpose'] ?? 'Usaha Produktif Purna PMI',
      businessSector: json['businessSector'] ?? 'Perdagangan & Kuliner Desa',
      principalAmount: principal,
      tenureMonths: tenor,
      adminFee: adminFee,
      monthlyInstallment: monthly > 0 ? monthly : (tenor > 0 ? (principal / tenor).round() : 0),
      remainingBalance: remaining,
      disbursedDate: json['applicationDate'] ?? json['disbursedDate'] ?? json['createdAt'] ?? '',
      status: parseLoanStatus(json['status']),
      installments: installmentsList,
      aiProposalSummary: json['aiProposalSummary'],
    );
  }

  bool get hasDueInstallment =>
      installments.any((i) => i.status == InstallmentStatus.due);

  LoanInstallment? get currentDueInstallment => installments.cast<LoanInstallment?>().firstWhere(
        (i) => i?.status == InstallmentStatus.due,
        orElse: () => null,
      );
}
