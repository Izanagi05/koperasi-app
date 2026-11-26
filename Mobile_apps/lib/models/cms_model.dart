class CmsPublicData {
  final String siteTitle;
  final String tagline;
  final String logoUrl;
  final CmsHero hero;
  final CmsAbout about;
  final List<CmsServiceItem> services;
  final List<CmsGalleryItem> gallery;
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
    required this.faqs,
    required this.contact,
  });

  factory CmsPublicData.fromJson(Map<String, dynamic> json) {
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
  final int id;
  final String title;
  final String description;
  final String icon;
  final String badge;

  CmsServiceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.badge,
  });

  factory CmsServiceItem.fromJson(Map<String, dynamic> json) {
    return CmsServiceItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      title: json['title'] ?? '',
      description: json['desc'] ?? json['description'] ?? '',
      icon: json['icon'] ?? 'Sparkles',
      badge: json['tag'] ?? json['badge'] ?? '',
    );
  }
}

class CmsGalleryItem {
  final int id;
  final String title;
  final String category;
  final String imageUrl;
  final String date;
  final String description;
  final String location;

  CmsGalleryItem({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.date,
    this.description = '',
    this.location = '',
  });

  factory CmsGalleryItem.fromJson(Map<String, dynamic> json) {
    return CmsGalleryItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      title: json['title'] ?? '',
      category: json['category'] ?? 'Kegiatan Desa',
      imageUrl: json['imageUrl'] ?? '',
      date: json['date'] ?? '',
      description: json['description'] ?? '',
      location: json['location'] ?? '',
    );
  }
}

class CmsFaqItem {
  final int id;
  final String question;
  final String answer;

  CmsFaqItem({
    required this.id,
    required this.question,
    required this.answer,
  });

  factory CmsFaqItem.fromJson(Map<String, dynamic> json) {
    return CmsFaqItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      question: json['question'] ?? '',
      answer: json['answer'] ?? '',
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
