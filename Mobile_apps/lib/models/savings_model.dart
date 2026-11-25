enum SavingsType { pokok, wajib, sukarela }
enum PaymentChannel { bankTransfer, agenBrilink, kasKeliling, dokuGateway }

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
    final simpananObj = json['simpanan'] is Map<String, dynamic>
        ? json['simpanan'] as Map<String, dynamic>
        : null;
    final jenisObj = (simpananObj?['jenis_simpanan'] ??
            simpananObj?['jenisSimpanan'] ??
            json['jenis_simpanan'] ??
            json['jenisSimpanan'])
        as Map<String, dynamic>?;

    SavingsType parseType(String? t) {
      final s = (t ?? '').toUpperCase();
      if (s.contains('POKOK')) return SavingsType.pokok;
      if (s.contains('WAJIB')) return SavingsType.wajib;
      return SavingsType.sukarela;
    }

    PaymentChannel parseMethod(String? m) {
      final s = (m ?? '').toUpperCase();
      if (s.contains('DOKU') || s.contains('GATEWAY') || s.contains('QRIS')) {
        return PaymentChannel.dokuGateway;
      }
      if (s.contains('BRILINK')) return PaymentChannel.agenBrilink;
      if (s.contains('TUNAI') || s.contains('KAS')) return PaymentChannel.kasKeliling;
      return PaymentChannel.bankTransfer;
    }

    String normalizeTxStatus(dynamic raw) {
      final s = (raw ?? 'diterima').toString().toLowerCase().trim();
      if (s == 'menunggu' || s == 'pending') return 'PENDING';
      if (s == 'ditolak' || s == 'rejected') return 'REJECTED';
      if (s == 'diterima' || s == 'confirmed' || s == 'terverifikasi') return 'CONFIRMED';
      return s.toUpperCase();
    }

    final rawAmount = json['nominal'] ?? json['amount'];
    final int amount = rawAmount is int
        ? rawAmount
        : (double.tryParse(rawAmount?.toString() ?? '0') ?? 0).toInt();

    final typeHint = (jenisObj?['kode'] ??
            jenisObj?['nama'] ??
            json['tipe'] ??
            json['type'] ??
            '')
        .toString();

    final idStr = (json['id_transaksi_simpanan'] ?? json['id'] ?? '').toString();
    final dateStr = (json['tanggal_pembayaran'] ??
            json['transactionDate'] ??
            json['date'] ??
            json['created_at'] ??
            '')
        .toString();

    return SavingsTransaction(
      id: idStr,
      date: dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr,
      type: parseType(typeHint),
      amount: amount,
      method: parseMethod((json['metode_pembayaran'] ??
              json['paymentMethod'] ??
              json['method'] ??
              json['source'])
          ?.toString()),
      referenceNumber: (json['referenceNumber'] ??
              json['reference_number'] ??
              (idStr.isNotEmpty ? 'SAV-$idStr' : 'SAV-REF'))
          .toString(),
      status: normalizeTxStatus(json['status']),
      proofImageUrl:
          (json['bukti_pembayaran'] ?? json['proofImageUrl'] ?? json['proof_image_url'])
              ?.toString(),
      note: (json['catatan'] ?? json['notes'] ?? json['note'])?.toString(),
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
        return 'Bayar di Tempat';
      case PaymentChannel.dokuGateway:
        return 'DOKU QRIS';
    }
  }
}
