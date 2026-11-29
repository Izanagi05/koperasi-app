class CmsPublicData {
  final String siteTitle;
  final String tagline;
  final String logoUrl;
  final CmsHero hero;
  final CmsAbout about;
  final List<CmsServiceItem> services;
  final List<CmsGalleryItem> gallery;
  final List<CmsGalleryItem> mobileNews;
  final List<CmsFaqItem> faqs;
  final CmsContact contact;

  CmsPublicData({
    required this.siteTitle,
    required this.tagline,
    required this.logoUrl,
    required this.hero,
    required this.about,
    required this.services,
    required this.gallery,
    this.mobileNews = const [],
    required this.faqs,
    required this.contact,
  });

  factory CmsPublicData.fromJson(Map<String, dynamic> json) {
    final rawMobileNews =
        (json['mobileNews'] ?? json['mobile_news']) as List<dynamic>? ?? [];
    return CmsPublicData(
      siteTitle: json['siteTitle'] ?? 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu',
      tagline: json['tagline'] ?? 'Peduli Buruh Migran Indramayu',
      logoUrl: json['logoUrl'] ?? '/assets/logo.png',
      hero: CmsHero.fromJson(json['hero'] ?? {}),
      about: CmsAbout.fromJson(json['about'] ?? {}),
      services: (json['services'] as List<dynamic>? ?? [])
          .map((item) => CmsServiceItem.fromJson(item))
          .toList(),
      gallery: (json['gallery'] as List<dynamic>? ?? [])
          .map((item) => CmsGalleryItem.fromJson(item))
          .toList(),
      mobileNews: rawMobileNews
          .map((item) => CmsGalleryItem.fromJson(item))
          .toList(),
      faqs: (json['faqs'] as List<dynamic>? ?? [])
          .map((item) => CmsFaqItem.fromJson(item))
          .toList(),
      contact: CmsContact.fromJson(json['contact'] ?? {}),
    );
  }
}

class CmsHero {
  final String badge;
  final String titleLine1;
  final String titleHighlight;
  final String titleLine2;
  final String description;
  final String ctaText;
  final String imageUrl;
  final String memberCountBadge;

  CmsHero({
    required this.badge,
    required this.titleLine1,
    required this.titleHighlight,
    required this.titleLine2,
    required this.description,
    required this.ctaText,
    required this.imageUrl,
    required this.memberCountBadge,
  });

  factory CmsHero.fromJson(Map<String, dynamic> json) {
    return CmsHero(
      badge: json['badge'] ?? '',
      titleLine1: json['titleLine1'] ?? '',
      titleHighlight: json['titleHighlight'] ?? '',
      titleLine2: json['titleLine2'] ?? '',
      description: json['description'] ?? '',
      ctaText: json['ctaText'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      memberCountBadge: json['memberCountBadge'] ?? '48 Anggota DESBUMI',
    );
  }
}

class CmsAbout {
  final String badge;
  final String headline;
  final String description;
  final String legalNumber;
  final String legalDate;
  final String jurisdiction;
  final String foundationPrinciple;
  final String vision;

  CmsAbout({
    required this.badge,
    required this.headline,
    required this.description,
    required this.legalNumber,
    required this.legalDate,
    required this.jurisdiction,
    required this.foundationPrinciple,
    required this.vision,
  });

  factory CmsAbout.fromJson(Map<String, dynamic> json) {
    return CmsAbout(
      badge: json['badge'] ?? '',
      headline: json['headline'] ?? '',
      description: json['description'] ?? '',
      legalNumber: json['legalNumber'] ?? 'Nomor 29 Tanggal 17 Mei 2023',
      legalDate: json['legalDate'] ?? '17 Mei 2023',
      jurisdiction: json['jurisdiction'] ?? 'Kabupaten Indramayu',
      foundationPrinciple: json['foundationPrinciple'] ?? 'Pancasila & Gotong Royong',
      vision: json['vision'] ?? '',
    );
  }
}

class CmsServiceItem {
  final String id;
  final String code;
  final String tag;
  final String title;
  final String description;
  final List<String> points;
  final String footerNote;
  final String icon;
  final String badge;

  String get desc => description;

  CmsServiceItem({
    required this.id,
    this.code = '',
    this.tag = '',
    required this.title,
    required this.description,
    this.points = const [],
    this.footerNote = '',
    required this.icon,
    required this.badge,
  });

  factory CmsServiceItem.fromJson(Map<String, dynamic> json) {
    final code = json['code']?.toString() ?? '';
    final tag = json['tag']?.toString() ?? json['badge']?.toString() ?? '';
    final rawId = json['id']?.toString() ?? '';
    final rawPoints = json['points'];
    return CmsServiceItem(
      id: rawId.isNotEmpty ? rawId : code,
      code: code,
      tag: tag,
      title: json['title']?.toString() ?? '',
      description:
          json['desc']?.toString() ?? json['description']?.toString() ?? '',
      points: rawPoints is List
          ? rawPoints.map((e) => e.toString()).toList()
          : const [],
      footerNote:
          json['footerNote']?.toString() ?? json['footer_note']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'Sparkles',
      badge: tag,
    );
  }
}

class CmsGalleryItem {
  final String id;
  final String title;
  final String category;
  final String imageUrl;
  final String date;
  final String description;
  final String location;
  final bool isFeatured;

  CmsGalleryItem({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.date,
    this.description = '',
    this.location = '',
    this.isFeatured = false,
  });

  factory CmsGalleryItem.fromJson(Map<String, dynamic> json) {
    return CmsGalleryItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Kegiatan Desa',
      imageUrl: json['imageUrl']?.toString() ?? json['image_url']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      isFeatured: json['isFeatured'] == true || json['is_featured'] == true,
    );
  }
}

class CmsFaqItem {
  final String id;
  final String question;
  final String answer;

  CmsFaqItem({
    required this.id,
    required this.question,
    required this.answer,
  });

  factory CmsFaqItem.fromJson(Map<String, dynamic> json) {
    return CmsFaqItem(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      answer: json['answer']?.toString() ?? '',
    );
  }
}

class CmsContact {
  final String address;
  final String phone;
  final String whatsapp;
  final String email;
  final String operatingHours;

  CmsContact({
    required this.address,
    required this.phone,
    required this.whatsapp,
    required this.email,
    required this.operatingHours,
  });

  factory CmsContact.fromJson(Map<String, dynamic> json) {
    return CmsContact(
      address: json['address'] ?? '',
      phone: json['phone'] ?? '',
      whatsapp: json['whatsapp'] ?? '',
      email: json['email'] ?? '',
      operatingHours: json['operatingHours'] ?? 'Senin - Jumat: 08.00 - 16.00 WIB',
    );
  }
}
