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
  final String activeBusinessName;
  final String activeBusinessSector;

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
      if (val is int) return val;
      if (val is double) return val.toInt();
      if (val is String) return (double.tryParse(val) ?? defaultVal).toInt();
      return defaultVal;
    }

    final pokok = savingsSummary != null
        ? parseIntVal(savingsSummary['pokok'], 1000000)
        : parseIntVal(m['simpanan_pokok_paid_amount'], 1000000);

    final wajib = savingsSummary != null
        ? parseIntVal(savingsSummary['wajib'], 650000)
        : parseIntVal(m['simpanan_wajib_total'], 650000);

    final sukarela = savingsSummary != null
        ? parseIntVal(savingsSummary['sukarela'], 750000)
        : parseIntVal(m['simpanan_sukarela_total'], 750000);

    return MemberProfile(
      id: m['id']?.toString() ?? user['id']?.toString() ?? '1',
      memberNumber: m['member_number'] ?? m['memberNumber'] ?? 'AGT-2024-001',
      fullName: user['name'] ?? m['full_name'] ?? 'Anggota Koperasi',
      nik: m['nik'] ?? '3212015502900001',
      category: parseCategory(m['category'], m['occupation']),
      countryOrigin: m['country_of_placement'] ?? 'Eks-PMI Taiwan / Hong Kong',
      phone: user['phone'] ?? m['phone'] ?? '0812-3456-7890',
      email: user['email'] ?? 'anggota@koperasi.id',
      address: m['address'] ?? 'Desa Karanganyar, Indramayu',
      subdistrict: m['subdistrict'] ?? 'Kecamatan Pasekan, Indramayu',
      avatarUrl: user['avatar_url'] ??
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150&h=150&fit=crop&crop=face',
      simpananPokok: pokok,
      simpananWajib: wajib,
      simpananSukarela: sukarela,
      activeBusinessName: m['business_name'] ?? 'Warung Sembako & Olahan Mangga "Berkah Purna"',
      activeBusinessSector: m['business_sector'] ?? 'Perdagangan & Kuliner Desa',
    );
  }

  int get totalSimpanan => simpananPokok + simpananWajib + simpananSukarela;

  String get categoryLabel =>
      category == MemberCategory.pmiPurna ? 'Purna PMI' : 'Keluarga PMI';
}
