import { useAppSelector } from "@/store/hooks";
import { COOPERATIVE_INFO } from "@/config/constants/rules";
import { resolveImageUrl, DEFAULT_IMAGE_FALLBACK } from "@/utils/imageUrl";

type Page = "home" | "login" | "register";

interface FooterProps {
  onNavigate?: (page: Page) => void;
}

export default function Footer(_props: FooterProps) {
  const cmsContent = useAppSelector(
    (state) => state.cms.kontenPublik,
  );

  const logoUrl = resolveImageUrl(cmsContent?.logoUrl, DEFAULT_IMAGE_FALLBACK);
  const siteTitle = cmsContent?.siteTitle || COOPERATIVE_INFO.NAME;
  const legalNumber =
    cmsContent?.about?.legalNumber || COOPERATIVE_INFO.LEGAL_NUMBER;
  const jurisdiction =
    cmsContent?.about?.jurisdiction || COOPERATIVE_INFO.VILLAGE_LOCATION;

  const contactData = cmsContent?.contact;

  const address = contactData?.address || COOPERATIVE_INFO.ADDRESS;
  const phone = contactData?.phone || COOPERATIVE_INFO.PHONE;
  const email = contactData?.email || COOPERATIVE_INFO.EMAIL;

  return (
    <footer className="bg-white text-stone-900 border-t border-stone-200 py-12 px-6">
      <div className="max-w-[1280px] mx-auto">
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-8 pb-8 border-b border-stone-200">
          {/* Kiri: Logo, Nama & Legalitas */}
          <div className="space-y-3 max-w-xl">
            <div className="flex items-center gap-3">
              <img
                src={logoUrl}
                alt={siteTitle}
                className="h-11 sm:h-12 w-auto max-w-[240px] object-contain"
                onError={(e) => {
                  (e.target as HTMLImageElement).src = DEFAULT_IMAGE_FALLBACK;
                }}
              />
            </div>

            <p className="text-xs sm:text-sm text-stone-600 leading-relaxed">
              <strong className="text-stone-900">{siteTitle}</strong> — Berdiri berdasarkan {legalNumber} di {jurisdiction}.
            </p>

            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-800 border border-emerald-200">
              <span className="w-1.5 h-1.5 rounded-full bg-emerald-600" />
              <span>{legalNumber} Terverifikasi</span>
            </div>
          </div>

          {/* Kanan: Alamat & Info Sekretariat (Tanpa Link Navigasi) */}
          <div className="space-y-2 text-xs text-stone-500 md:text-right max-w-md">
            <p className="font-bold uppercase tracking-wider text-stone-900 text-[11px]">
              Sekretariat Koperasi
            </p>
            <p className="leading-relaxed">{address}</p>
            <p className="font-medium text-stone-700">
              {phone} · {email}
            </p>
          </div>
        </div>

        {/* Bottom bar */}
        <div className="pt-6 flex flex-col sm:flex-row gap-2 items-center justify-between text-xs text-stone-400">
          <p>
            © {new Date().getFullYear()} {siteTitle}. Seluruh hak cipta dilindungi.
          </p>
          <p className="text-[11px] font-medium text-stone-400">
            Tata Kelola Koperasi Berdasarkan UU No. 25/1992
          </p>
        </div>
      </div>
    </footer>
  );
}