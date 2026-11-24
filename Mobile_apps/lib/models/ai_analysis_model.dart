class CostItem {
  final String label;
  final int amount;

  CostItem({required this.label, required this.amount});
}

class RevenueItem {
  final String label;
  final int amount;

  RevenueItem({required this.label, required this.amount});
}

class AiBusinessAnalysis {
  final String businessName;
  final String sector;
  final int capitalNeeded;
  final int feasibilityScore; // 0-100
  final String scoreLabel; // e.g. "Sangat Layak Dibiayai"
  final List<CostItem> costItems;
  final List<RevenueItem> revenueItems;
  final int projectedMonthlyRevenue;
  final int projectedMonthlyCost;
  final int projectedNetProfit;
  final int monthlyInstallment;
  final int surplusMargin;
  final String aiAdvice;

  AiBusinessAnalysis({
    required this.businessName,
    required this.sector,
    required this.capitalNeeded,
    required this.feasibilityScore,
    required this.scoreLabel,
    required this.costItems,
    required this.revenueItems,
    required this.projectedMonthlyRevenue,
    required this.projectedMonthlyCost,
    required this.projectedNetProfit,
    required this.monthlyInstallment,
    required this.surplusMargin,
    required this.aiAdvice,
  });
}

class OcrScanResult {
  final int detectedAmount;
  final String detectedDate;
  final String referenceNumber;
  final String senderBank;
  final String recipientBank;
  final double confidenceScore;
  final bool isAmountMatching;
  final String? summaryNote;

  OcrScanResult({
    required this.detectedAmount,
    required this.detectedDate,
    required this.referenceNumber,
    required this.senderBank,
    required this.recipientBank,
    required this.confidenceScore,
    required this.isAmountMatching,
    this.summaryNote,
  });
}
