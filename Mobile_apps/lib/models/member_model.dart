import '../services/api_service.dart';

enum MemberCategory { pmiPurna, keluargaPmi }

class MemberProfile {
  final String id;
  final String memberNumber;
  final String fullName;
  final String nik;
  final MemberCategory category;
  final String countryOrigin;
  final String phone;
  final String email;
  final String address;
  final String subdistrict;
  final String avatarUrl;
  int simpananPokok;
  int simpananWajib;
  int simpananSukarela;
  String activeBusinessName;
  String activeBusinessSector;
  final String status;
  final String occupation;
  final bool isWajibSavingsUnlocked;
  final bool isLoanFeatureUnlocked;
  final bool isAllFeaturesUnlocked;

  MemberProfile({
    required this.id,
    required this.memberNumber,
    required this.fullName,
    required this.nik,
    required this.category,
    required this.countryOrigin,
    required this.phone,
    required this.email,
    required this.address,
    required this.subdistrict,
    required this.avatarUrl,
    required this.simpananPokok,
    required this.simpananWajib,
    required this.simpananSukarela,
    required this.activeBusinessName,
    required this.activeBusinessSector,
    this.status = 'ACTIVE',
    this.occupation = 'Purna Pekerja Migran Indonesia (PMI)',
    this.isWajibSavingsUnlocked = false,
    this.isLoanFeatureUnlocked = false,
    this.isAllFeaturesUnlocked = false,
  });

  factory MemberProfile.fromApi({
    required Map<String, dynamic> user,
    Map<String, dynamic>? member,
    Map<String, dynamic>? savingsSummary,
  }) {
    final m = member ?? user['member'] as Map<String, dynamic>? ?? {};

    MemberCategory parseCategory(String? cat, String? occ) {
      final combined = '${cat ?? ''} ${occ ?? ''}'.toLowerCase();
      if (combined.contains('keluarga')) return MemberCategory.keluargaPmi;
      return MemberCategory.pmiPurna;
    }

    int parseIntVal(dynamic val, int defaultVal) {
      if (val == null) return defaultVal;
      if (val is int) return val;
      if (val is double) return val.toInt();
      if (val is String) return (double.tryParse(val) ?? defaultVal).toInt();
      return defaultVal;
    }

    final paidPokok = parseIntVal(m['simpanan_pokok_paid_amount'] ?? m['simpananPokokPaidAmount'], 0);
    final summaryPokok = savingsSummary != null ? parseIntVal(savingsSummary['pokok'], 0) : 0;
    final pokok = summaryPokok > paidPokok ? summaryPokok : paidPokok;

    final paidWajib = parseIntVal(m['simpanan_wajib_total'] ?? m['simpananWajibTotal'], 0);
    final summaryWajib = savingsSummary != null ? parseIntVal(savingsSummary['wajib'], 0) : 0;
    final wajib = summaryWajib > paidWajib ? summaryWajib : paidWajib;

    final paidSukarela = parseIntVal(m['simpanan_sukarela_total'] ?? m['simpananSukarelaTotal'], 0);
    final summarySukarela = savingsSummary != null ? parseIntVal(savingsSummary['sukarela'], 0) : 0;
    final sukarela = summarySukarela > paidSukarela ? summarySukarela : paidSukarela;

    final occupationStr = (m['occupation'] ?? 'Wirausaha Purna PMI').toString();
    final rawStatus = (m['status'] ?? (user['role'] == 'calon_anggota' ? 'PENDING_VERIFICATION' : 'ACTIVE')).toString();
    final statusStr = (user['role'] == 'anggota' && pokok >= 100000) ? 'ACTIVE' : rawStatus;
    final totalPW = pokok + wajib;
    final bool wajibUnlocked = (m['isWajibSavingsUnlocked'] ?? m['is_wajib_savings_unlocked']) == true ||
        statusStr.toUpperCase() == 'ACTIVE' ||
        pokok >= 100000;
    final bool loanUnlocked = (m['isLoanFeatureUnlocked'] ?? m['is_loan_feature_unlocked']) == true ||
        totalPW >= 500000;
    final bool allUnlocked = (m['isAllFeaturesUnlocked'] ?? m['is_all_features_unlocked']) == true ||
        totalPW >= 1000000;

    final String rawAvatar = (user['avatar_url'] ?? '').toString().trim();
    final String resolvedAvatar;
    if (rawAvatar.isEmpty) {
      resolvedAvatar = '';
    } else if (rawAvatar.startsWith('http://') || rawAvatar.startsWith('https://')) {
      resolvedAvatar = rawAvatar;
    } else if (rawAvatar.startsWith('/')) {
      final origin = ApiService().baseUrl.replaceAll('/api', '');
      resolvedAvatar = '$origin$rawAvatar';
    } else {
      resolvedAvatar = rawAvatar;
    }

    return MemberProfile(
      id: m['id']?.toString() ?? user['id']?.toString() ?? '1',
      memberNumber: m['member_number'] ?? m['memberNumber'] ?? 'CALON-2026',
      fullName: m['full_name'] ?? m['fullName'] ?? user['name'] ?? 'Anggota Koperasi',
      nik: m['nik'] ?? '-',
      category: parseCategory(m['category'], occupationStr),
      countryOrigin: m['country_of_placement'] ?? occupationStr,
      phone: m['phone'] ?? user['phone'] ?? '-',
      email: m['email'] ?? user['email'] ?? '-',
      address: m['address'] ?? 'Indramayu',
      subdistrict: m['subdistrict'] ?? 'Kabupaten Indramayu',
      avatarUrl: resolvedAvatar,
      simpananPokok: pokok,
      simpananWajib: wajib,
      simpananSukarela: sukarela,
      activeBusinessName: m['business_name'] ?? occupationStr,
      activeBusinessSector: m['business_sector'] ?? occupationStr,
      status: statusStr,
      occupation: occupationStr,
      isWajibSavingsUnlocked: wajibUnlocked,
      isLoanFeatureUnlocked: loanUnlocked,
      isAllFeaturesUnlocked: allUnlocked,
    );
  }

  int get totalPokokWajib => simpananPokok + simpananWajib;
  int get totalSimpanan => simpananPokok + simpananWajib + simpananSukarela;

  bool get hasWajibUnlocked =>
      isWajibSavingsUnlocked || status.toUpperCase() == 'ACTIVE' || totalPokokWajib >= 100000;

  bool get hasLoanUnlocked =>
      isLoanFeatureUnlocked || totalPokokWajib >= 500000;

  bool get hasAllFeaturesUnlocked =>
      isAllFeaturesUnlocked || totalPokokWajib >= 1000000;

  bool get isVerified => status.toUpperCase() == 'ACTIVE';

  bool get isCalon =>
      status.toUpperCase() == 'PENDING_VERIFICATION' ||
      status.toUpperCase() == 'PAYMENT_PENDING' ||
      status.toUpperCase() == 'UNVERIFIED' ||
      status.toUpperCase().contains('CALON') ||
      !isVerified;

  // Status Tahapan Verifikasi Calon Anggota
  bool get isStep2PhysicalPending =>
      status.toUpperCase() == 'PENDING_VERIFICATION' ||
      status.toUpperCase() == 'UNVERIFIED';

  bool get isStep2PhysicalDone =>
      status.toUpperCase() == 'PAYMENT_PENDING' ||
      status.toUpperCase() == 'ACTIVE';

  bool get isStep3PaymentPending =>
      status.toUpperCase() == 'PAYMENT_PENDING';

  bool get isStep3PaymentDone =>
      status.toUpperCase() == 'ACTIVE' || hasWajibUnlocked || simpananPokok >= 100000;

  String get categoryLabel =>
      category == MemberCategory.pmiPurna ? 'Purna PMI' : 'Keluarga PMI';
}
