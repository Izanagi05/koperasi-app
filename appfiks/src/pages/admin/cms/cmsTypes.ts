import type {
  CmsAboutPayload,
  CmsBrandingPayload,
  CmsContactPayload,
  CmsFaqPayload,
  CmsGalleryPayload,
  CmsHeroPayload,
  CmsMissionPayload,
  CmsOfficerPayload,
  CmsServicePayload,
  KontenCmsAdmin,
} from "@/services/api/cmsApi";

export type CmsTab =
  | "branding"
  | "hero"
  | "about"
  | "officers"
  | "services"
  | "gallery"
  | "contact"
  | "faqs";

export interface UnifiedCmsState {
  branding: CmsBrandingPayload;
  hero: CmsHeroPayload;
  about: CmsAboutPayload & { missions: CmsMissionPayload[] };
  officers: CmsOfficerPayload[];
  services: CmsServicePayload[];
  gallery: CmsGalleryPayload[];
  contact: CmsContactPayload;
  faqs: CmsFaqPayload[];
}

export const CMS_DRAFT_STORAGE_KEY = "simk_cms_draft_v1";

export const DEFAULT_CMS_STATE: UnifiedCmsState = {
  branding: {
    logo_url: "/assets/logo.png",
    site_title: "Koperasi Konsumen Desa Peduli Buruh Migran Indramayu",
    tagline: "Perkumpulan Indonesia untuk Buruh Migran Berdaulat • Indramayu",
    favicon_url: "/assets/logo.png",
  },
  hero: {
    badge: "Koperasi Konsumen Berizin Akta No. 29 tanggal 17 Mei 2023",
    title_line1: "Koperasi Peduli",
    title_highlight: "BURUH MIGRAN",
    title_line2: "INDRAMAYU.",
    description:
      "Wadah ekonomi bersama berlandaskan Pancasila, UUD 1945, dan asas kekeluargaan untuk meningkatkan kesejahteraan anggota serta pemberdayaan komunitas peduli buruh migran di Kabupaten Indramayu.",
    cta_text: "Daftar Calon Anggota",
    image_url:
      "https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=800&h=1060&fit=crop",
    member_count_badge: "48 Anggota DESBUMI",
    tagline_badge: "Pemberdayaan Purna PMI & Desa",
  },
  about: {
    badge: "( Tentang Kami )",
    headline: "Wadah Ekonomi Bersama Komunitas Peduli Buruh Migran",
    description:
      "Koperasi Konsumen Desa Peduli Buruh Migran Indramayu hadir sebagai wadah ekonomi bersama yang didirikan berdasarkan Akta Pendirian Nomor 29 tanggal 17 Mei 2023 dan berlokasi di Desa Juntinyuat, Kecamatan Juntinyuat, Kabupaten Indramayu. Berlandaskan Pancasila, UUD 1945, dan asas kekeluargaan, koperasi ini berkomitmen untuk meningkatkan kesejahteraan anggota serta masyarakat melalui pelayanan dan pengembangan usaha koperasi yang berkelanjutan. Dengan mengedepankan prinsip keterbukaan, demokrasi, kemandirian, dan partisipasi aktif anggota, koperasi menjadi ruang kolaborasi dalam memperkuat ekonomi masyarakat serta mendukung pemberdayaan komunitas peduli buruh migran di Kabupaten Indramayu.",
    image_url:
      "https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=1200&auto=format&fit=crop&q=80",
    image_caption: "Akta Pendirian No. 29 Tanggal 17 Mei 2023",
    legal_number: "Akta Pendirian Nomor 29",
    legal_date: "17 Mei 2023",
    jurisdiction: "Desa Juntinyuat, Kec. Juntinyuat, Kab. Indramayu",
    foundation_principle: "Pancasila, UUD 1945 & Asas Kekeluargaan",
    vision:
      "Menjadi Koperasi yang dapat mewujudkan pelayanan yang optimal untuk peningkatan kesejahteraan Anggota Koperasi.",
    missions: [
      {
        num_label: "01",
        title: "Profesionalisme Pengelola",
        description:
          "Meningkatkan profesionalisme pengelola koperasi (pengurus, pengawas dan karyawan).",
        tag: "Tata Kelola Amanah",
      },
      {
        num_label: "02",
        title: "Partisipasi Aktif Anggota",
        description:
          "Meningkatkan partisipasi aktif anggota sebagai pengguna jasa koperasi.",
        tag: "Demokrasi Ekonomi",
      },
      {
        num_label: "03",
        title: "Pelayanan & Usaha Koperasi",
        description: "Meningkatkan pelayanan dan usaha koperasi.",
        tag: "Kemandirian Finansial",
      },
      {
        num_label: "04",
        title: "Kerjasama Usaha Strategis",
        description:
          "Melakukan kerjasama usaha yang saling menguntungkan dalam rangka pengembangan koperasi.",
        tag: "Kolaborasi Luas",
      },
    ],
  },
  officers: [],
  services: [],
  gallery: [],
  contact: {
    address:
      "Perumahan Wijaya kusuma, Jalan Melati II Blok C1 Nomor 44, Karangampel - Indramayu",
    phone: "+62 813-2385-0043",
    whatsapp: "+62 813-2385-0043",
    email: "Indramayu@migrantcare.net",
    operating_hours: "Senin – Jumat: 08:30 – 16:00 WIB | Sabtu: 08:30 – 12:00 WIB",
    google_maps_url: "https://maps.google.com/?q=-6.4633,108.4527",
    map_title: "Kantor Koperasi Peduli Buruh Migran",
    map_address:
      "Perumahan Wijaya kusuma, Jalan Melati II Blok C1 Nomor 44, Karangampel - Indramayu",
    latitude: -6.4633,
    longitude: 108.4527,
    zoom: 16,
  },
  faqs: [],
};

export function mergeAdminContentToCmsState(
  kontenAdmin: KontenCmsAdmin
): UnifiedCmsState {
  return {
    branding: {
      ...DEFAULT_CMS_STATE.branding,
      ...(kontenAdmin.branding || {}),
    },
    hero: {
      ...DEFAULT_CMS_STATE.hero,
      ...(kontenAdmin.hero || {}),
    },
    about: {
      ...DEFAULT_CMS_STATE.about,
      ...(kontenAdmin.about || {}),
      missions:
        kontenAdmin.about?.missions && kontenAdmin.about.missions.length > 0
          ? (kontenAdmin.about.missions as CmsMissionPayload[])
          : DEFAULT_CMS_STATE.about.missions,
    },
    officers: Array.isArray(kontenAdmin.officers)
      ? (kontenAdmin.officers as CmsOfficerPayload[])
      : [],
    services: Array.isArray(kontenAdmin.services)
      ? (kontenAdmin.services as CmsServicePayload[])
      : [],
    gallery: Array.isArray(kontenAdmin.gallery)
      ? (kontenAdmin.gallery as CmsGalleryPayload[])
      : [],
    contact: {
      ...DEFAULT_CMS_STATE.contact,
      ...(kontenAdmin.contact || {}),
    },
    faqs: Array.isArray(kontenAdmin.faqs)
      ? (kontenAdmin.faqs as CmsFaqPayload[])
      : [],
  };
}

export function getModifiedTabs(
  draft: UnifiedCmsState,
  savedSnapshot: UnifiedCmsState
) {
  const branding =
    (draft.branding?.logo_url || "") !==
      (savedSnapshot.branding?.logo_url || "") ||
    (draft.branding?.site_title || "") !==
      (savedSnapshot.branding?.site_title || "") ||
    (draft.branding?.tagline || "") !==
      (savedSnapshot.branding?.tagline || "");

  const hero =
    (draft.hero?.badge || "") !== (savedSnapshot.hero?.badge || "") ||
    (draft.hero?.title_line1 || "") !==
      (savedSnapshot.hero?.title_line1 || "") ||
    (draft.hero?.title_highlight || "") !==
      (savedSnapshot.hero?.title_highlight || "") ||
    (draft.hero?.title_line2 || "") !==
      (savedSnapshot.hero?.title_line2 || "") ||
    (draft.hero?.description || "") !==
      (savedSnapshot.hero?.description || "") ||
    (draft.hero?.cta_text || "") !== (savedSnapshot.hero?.cta_text || "") ||
    (draft.hero?.image_url || "") !== (savedSnapshot.hero?.image_url || "") ||
    (draft.hero?.member_count_badge || "") !==
      (savedSnapshot.hero?.member_count_badge || "") ||
    (draft.hero?.tagline_badge || "") !==
      (savedSnapshot.hero?.tagline_badge || "");

  const about =
    (draft.about?.badge || "") !== (savedSnapshot.about?.badge || "") ||
    (draft.about?.headline || "") !== (savedSnapshot.about?.headline || "") ||
    (draft.about?.description || "") !==
      (savedSnapshot.about?.description || "") ||
    (draft.about?.image_url || "") !==
      (savedSnapshot.about?.image_url || "") ||
    (draft.about?.image_caption || "") !==
      (savedSnapshot.about?.image_caption || "") ||
    (draft.about?.legal_number || "") !==
      (savedSnapshot.about?.legal_number || "") ||
    (draft.about?.legal_date || "") !==
      (savedSnapshot.about?.legal_date || "") ||
    (draft.about?.jurisdiction || "") !==
      (savedSnapshot.about?.jurisdiction || "") ||
    (draft.about?.foundation_principle || "") !==
      (savedSnapshot.about?.foundation_principle || "") ||
    (draft.about?.vision || "") !== (savedSnapshot.about?.vision || "") ||
    JSON.stringify(draft.about?.missions || []) !==
      JSON.stringify(savedSnapshot.about?.missions || []);

  const contact =
    (draft.contact?.address || "") !==
      (savedSnapshot.contact?.address || "") ||
    (draft.contact?.phone || "") !== (savedSnapshot.contact?.phone || "") ||
    (draft.contact?.whatsapp || "") !==
      (savedSnapshot.contact?.whatsapp || "") ||
    (draft.contact?.email || "") !== (savedSnapshot.contact?.email || "") ||
    (draft.contact?.operating_hours || "") !==
      (savedSnapshot.contact?.operating_hours || "") ||
    (draft.contact?.google_maps_url || "") !==
      (savedSnapshot.contact?.google_maps_url || "") ||
    Number(draft.contact?.latitude ?? -6.4633) !==
      Number(savedSnapshot.contact?.latitude ?? -6.4633) ||
    Number(draft.contact?.longitude ?? 108.4527) !==
      Number(savedSnapshot.contact?.longitude ?? 108.4527) ||
    Number(draft.contact?.zoom ?? 16) !==
      Number(savedSnapshot.contact?.zoom ?? 16) ||
    (draft.contact?.map_title || "") !==
      (savedSnapshot.contact?.map_title || "") ||
    (draft.contact?.map_address || "") !==
      (savedSnapshot.contact?.map_address || "");

  const officers =
    JSON.stringify(draft.officers || []) !==
    JSON.stringify(savedSnapshot.officers || []);

  const services =
    JSON.stringify(draft.services || []) !==
    JSON.stringify(savedSnapshot.services || []);

  const gallery =
    JSON.stringify(draft.gallery || []) !==
    JSON.stringify(savedSnapshot.gallery || []);

  const faqs =
    JSON.stringify(draft.faqs || []) !==
    JSON.stringify(savedSnapshot.faqs || []);

  return {
    branding,
    hero,
    about,
    officers,
    services,
    gallery,
    contact,
    faqs,
  };
}

export function loadDraftFromStorage(): Partial<UnifiedCmsState> | null {
  try {
    const raw = localStorage.getItem(CMS_DRAFT_STORAGE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw);
    return parsed && typeof parsed === "object" ? parsed : null;
  } catch {
    return null;
  }
}

export function saveDraftToStorage(draft: UnifiedCmsState): void {
  try {
    localStorage.setItem(CMS_DRAFT_STORAGE_KEY, JSON.stringify(draft));
  } catch (err) {
    console.warn("Gagal menyimpan draf CMS ke localStorage:", err);
  }
}

export function clearDraftFromStorage(): void {
  try {
    localStorage.removeItem(CMS_DRAFT_STORAGE_KEY);
  } catch {
    // ignore
  }
}
