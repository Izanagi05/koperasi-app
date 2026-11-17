enum SavingsType { pokok, wajib, sukarela }
enum PaymentChannel { bankTransfer, agenBrilink, kasKeliling }

class SavingsTransaction {
  final String id;
  final String date;
  final SavingsType type;
  final int amount;
  final PaymentChannel method;
  final String referenceNumber;
  final String status;
  final String? proofImageUrl;
  final String? note;

  SavingsTransaction({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.method,
    required this.referenceNumber,
    this.status = 'CONFIRMED',
    this.proofImageUrl,
    this.note,
  });

  factory SavingsTransaction.fromJson(Map<String, dynamic> json) {
    SavingsType parseType(String? t) {
      final s = (t ?? '').toUpperCase();
      if (s.contains('POKOK')) return SavingsType.pokok;
      if (s.contains('WAJIB')) return SavingsType.wajib;
      return SavingsType.sukarela;
    }

    PaymentChannel parseMethod(String? m) {
      final s = (m ?? '').toUpperCase();
      if (s.contains('BRILINK')) return PaymentChannel.agenBrilink;
      if (s.contains('TUNAI') || s.contains('KAS')) return PaymentChannel.kasKeliling;
      return PaymentChannel.bankTransfer;
    }

    final rawAmount = json['amount'];
    final int amount = rawAmount is int
        ? rawAmount
        : (double.tryParse(rawAmount?.toString() ?? '0') ?? 0).toInt();

    return SavingsTransaction(
      id: json['id']?.toString() ?? '',
      date: json['transactionDate'] ?? json['date'] ?? '',
      type: parseType(json['type']),
      amount: amount,
      method: parseMethod(json['paymentMethod'] ?? json['method'] ?? json['source']),
      referenceNumber: json['referenceNumber'] ?? json['reference_number'] ?? 'SAV-REF',
      status: json['status'] ?? 'CONFIRMED',
      proofImageUrl: json['proofImageUrl'] ?? json['proof_image_url'],
      note: json['notes'] ?? json['note'],
    );
  }

  String get typeLabel {
    switch (type) {
      case SavingsType.pokok:
        return 'Pokok';
      case SavingsType.wajib:
        return 'Wajib';
      case SavingsType.sukarela:
        return 'Sukarela';
    }
  }

  String get methodLabel {
    switch (method) {
      case PaymentChannel.bankTransfer:
        return 'Transfer Bank Mandiri';
      case PaymentChannel.agenBrilink:
        return 'Agen BRILink Desa';
      case PaymentChannel.kasKeliling:
        return 'Kas Keliling Petugas';
    }
  }
}
