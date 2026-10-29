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
    final pokok = savingsSummary != null
        ? parseIntVal(savingsSummary['pokok'], paidPokok)
        : paidPokok;

    final wajib = savingsSummary != null
        ? parseIntVal(savingsSummary['wajib'], 0)
        : parseIntVal(m['simpanan_wajib_total'], 0);

    final sukarela = savingsSummary != null
        ? parseIntVal(savingsSummary['sukarela'], 0)
        : parseIntVal(m['simpanan_sukarela_total'], 0);

    final occupationStr = (m['occupation'] ?? 'Wirausaha Purna PMI').toString();
    final statusStr = (m['status'] ?? (user['role'] == 'calon_anggota' ? 'PENDING_VERIFICATION' : 'ACTIVE')).toString();

    final String rawAvatar = (user['avatar_url'] ?? '').toString().trim();
    final String resolvedAvatar;
    if (rawAvatar.isEmpty) {
      resolvedAvatar = 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150&h=150&fit=crop&crop=face';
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
    );
  }

  int get totalSimpanan => simpananPokok + simpananWajib + simpananSukarela;

  bool get isVerified => status.toUpperCase() == 'ACTIVE';

  String get categoryLabel =>
      category == MemberCategory.pmiPurna ? 'Purna PMI' : 'Keluarga PMI';
}
