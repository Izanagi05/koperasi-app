import { useMemo } from "react";
import { Check } from "lucide-react";
import { ScrollReveal, ScrollRevealGroup } from "./ScrollReveal";
import { useAppSelector } from "@/store/hooks";

const DEFAULT_SERVICES = [
  {
    id: "srv-1",
    code: "01",
    tag: "Pembiayaan Anggota",
    title: "Simpan Pinjam",
    desc: "Membantu anggota mengakses pembiayaan untuk kebutuhan usaha, pendidikan, dan kebutuhan keluarga.",
    points: [
      "Simpanan Pokok & Simpanan Wajib gotong royong anggota",
      "Pembiayaan usaha produktif, pendidikan, dan keluarga",
      "Pengajuan transparan dan tanpa denda bunga berbunga",
    ],
    footerNote: "Tersedia bagi Anggota Aktif Koperasi",
  },
  {
    id: "srv-2",
    code: "02",
    tag: "Usaha Bersama",
    title: "Unit Usaha",
    desc: "Pengembangan usaha bersama anggota, seperti toko koperasi, produk lokal, dan usaha produktif lainnya.",
    points: [
      "Pengelolaan toko koperasi & kebutuhan pokok anggota",
      "Pemasaran produk lokal unggulan anggota & desa",
      "Pengembangan unit usaha produktif berbasis kolaborasi",
    ],
    footerNote: "Mendorong Perputaran Ekonomi Lokal",
  },
  {
    id: "srv-3",
    code: "03",
    tag: "Kapasitas Purna PMI",
    title: "Pemberdayaan Purna PMI",
    desc: "Pelatihan keterampilan, pendampingan usaha, dan akses pasar bagi purna PMI dan keluarganya.",
    points: [
      "Pelatihan keterampilan wirausaha purna PMI & keluarga",
      "Pendampingan manajemen usaha berkelanjutan",
      "Pembukaan akses pasar produk purna migran",
    ],
    footerNote: "Mandiri di Kampung Halaman",
  },
  {
    id: "srv-4",
    code: "04",
    tag: "Advokasi & Edukasi",
    title: "Informasi & Perlindungan",
    desc: "Edukasi migrasi aman, informasi hak dan kewajiban, serta rujukan layanan jika mengalami masalah.",
    points: [
      "Edukasi migrasi aman (safe migration) pra-keberangkatan",
      "Informasi hak dan kewajiban pekerja migran",
      "Rujukan layanan pendampingan bersama Migrant CARE",
    ],
    footerNote: "Sinergi Komunitas Perlindungan Migran",
  },
  {
    id: "srv-5",
    code: "05",
    tag: "Kolaborasi Lokal",
    title: "Penguatan Ekonomi Desa",
    desc: "Kolaborasi dengan pemerintah desa, lembaga, dan komunitas untuk mendorong ekonomi lokal.",
    points: [
      "Kemitraan dengan pemerintah desa (DESBUMI) di Indramayu",
      "Sinergi lembaga & komunitas peduli buruh migran",
      "Penguatan ekosistem ekonomi lokal berbasis partisipasi",
    ],
    footerNote: "Gotong Royong Membangun Desa",
  },
];

export default function Services() {
  // Data layanan CMS dari Redux
  const servicesCms = useAppSelector(
    (state) => state.cms.kontenPublik?.services,
  );

  const rawServices =
    servicesCms && servicesCms.length > 0
      ? servicesCms
      : DEFAULT_SERVICES;

  // Urutkan layanan berdasarkan kode secara natural ascending
  const sortedServices = useMemo(() => {
    return [...rawServices].sort((a, b) => {
      const codeA = (a.code || "").trim();
      const codeB = (b.code || "").trim();

      const numA = parseInt(codeA, 10);
      const numB = parseInt(codeB, 10);

      if (!isNaN(numA) && !isNaN(numB)) {
        return numA - numB;
      }

      return codeA.localeCompare(codeB, undefined, {
        numeric: true,
        sensitivity: "base",
      });
    });
  }, [rawServices]);

  const getServiceIcon = (index: number) => {
    const icons = [
      (
        <svg
          key="1"
          width="22"
          height="22"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth={1.7}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M12 2v20M17 5H9.5a3.5 3.5 0 000 7h5a3.5 3.5 0 010 7H6" />
        </svg>
      ),
      (
        <svg
          key="2"
          width="22"
          height="22"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth={1.7}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M6 2L3 6v14a2 2 0 002 2h14a2 2 0 002-2V6l-3-4zM3 6h18M16 10a4 4 0 01-8 0" />
        </svg>
      ),
      (
        <svg
          key="3"
          width="22"
          height="22"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth={1.7}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M22 10v6M2 10l10-5 10 5-10 5z" />
          <path d="M6 12v5c3 3 9 3 12 0v-5" />
        </svg>
      ),
      (
        <svg
          key="4"
          width="22"
          height="22"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth={1.7}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" />
        </svg>
      ),
      (
        <svg
          key="5"
          width="22"
          height="22"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth={1.7}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <rect x="4" y="2" width="16" height="20" rx="2" ry="2" />
          <path d="M9 22v-4h6v4M8 6h.01M16 6h.01M12 6h.01M12 10h.01M16 10h.01M16 14h.01M8 10h.01M8 14h.01" />
        </svg>
      ),
      (
        <svg
          key="6"
          width="22"
          height="22"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth={1.7}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M14 2H6a2 2 0 00-2 2v16a2 2 0 002 2h12a2 2 0 002-2V8z" />
          <polyline points="14 2 14 8 20 8" />
          <path d="M9 15l2 2 4-4" />
        </svg>
      ),
    ];

    return icons[index % icons.length];
  };

  return (
    <section
      id="layanan"
      className="py-24 px-6 bg-stone-950 text-white relative overflow-hidden border-b border-stone-800"
    >
      {/* Background radial gradient */}
      <div
        className="absolute top-0 right-1/4 w-[600px] h-[600px] pointer-events-none opacity-20"
        style={{
          background:
            "radial-gradient(circle, rgba(16,185,129,0.3) 0%, transparent 70%)",
        }}
        aria-hidden="true"
      />

      <div className="max-w-[1280px] mx-auto relative z-10">
        {/* Section Header */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-end mb-16">
          <div className="lg:col-span-8">
            <ScrollReveal animation="fade-up">
              <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full border border-stone-800 bg-stone-900 text-xs font-semibold text-emerald-400 tracking-wide mb-6">
                <span>( Program & Layanan Koperasi )</span>
              </div>
            </ScrollReveal>

            <ScrollReveal animation="fade-up" delay={100}>
              <h2 className="text-white font-black text-[clamp(2.2rem,4.4vw,3.6rem)] tracking-tight leading-[1.08] uppercase">
                Layanan Terpadu & Usaha
                <br />
                <span className="text-emerald-400">
                  Kemandirian Ekonomi Komunitas
                </span>
              </h2>
            </ScrollReveal>
          </div>

          <div className="lg:col-span-4">
            <ScrollReveal animation="fade-up" delay={200}>
              <p className="text-stone-400 text-sm sm:text-base leading-relaxed lg:text-right">
                Lima layanan dan kegiatan utama Koperasi Konsumen Desa Peduli
                Buruh Migran Indramayu untuk kesejahteraan anggota,
                pemberdayaan purna PMI, dan ekonomi desa.
              </p>
            </ScrollReveal>
          </div>
        </div>

        {/* Bento Service Cards */}
        <ScrollRevealGroup
          animation="fade-up"
          stagger={70}
          className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6"
        >
          {sortedServices.map((service, index) => (
            <div
              key={service.id || service.code}
              className="bg-[#0f241c]/60 hover:bg-[#0f241c] rounded-3xl p-7 border border-[#1b3d30] hover:border-emerald-500/50 shadow-lg hover:shadow-emerald-950/40 transition-all duration-300 hover:-translate-y-1.5 flex flex-col justify-between group relative overflow-hidden"
            >
              {/* Card Glow */}
              <div className="absolute top-0 right-0 w-32 h-32 bg-emerald-500/5 rounded-full blur-2xl group-hover:bg-emerald-500/10 transition-colors pointer-events-none" />

              <div>
                {/* Header: Code, Tag, Icon */}
                <div className="flex items-center justify-between mb-5">
                  <div className="flex items-center gap-2">
                    <span className="font-mono text-xs font-bold text-stone-400 bg-stone-900/80 px-2 py-0.5 rounded-lg border border-stone-800">
                      {service.code}
                    </span>

                    <span className="text-[10px] font-bold uppercase tracking-wider px-2.5 py-0.5 rounded-full bg-emerald-950/80 text-emerald-300 border border-emerald-800/80">
                      {service.tag}
                    </span>
                  </div>

                  <div className="w-10 h-10 rounded-xl bg-emerald-950/60 border border-emerald-700/40 text-emerald-400 flex items-center justify-center shrink-0 group-hover:scale-110 group-hover:bg-emerald-900/80 transition-all">
                    {getServiceIcon(index)}
                  </div>
                </div>

                {/* Service Title */}
                <h3 className="text-xl font-bold text-white mb-2.5 group-hover:text-emerald-300 transition-colors tracking-tight">
                  {service.title}
                </h3>

                {/* Description */}
                <p className="text-stone-300 text-xs sm:text-sm leading-relaxed mb-5">
                  {service.desc}
                </p>

                {/* Points */}
                <div className="space-y-2 mb-6 pt-3 border-t border-white/5">
                  {service.points?.map((point, idx) => (
                    <div
                      key={idx}
                      className="flex items-start gap-2 text-xs text-stone-300"
                    >
                      <span className="text-emerald-400 shrink-0 mt-0.5">
                        <Check className="w-3.5 h-3.5 stroke-[2.75]" />
                      </span>

                      <span className="leading-snug">{point}</span>
                    </div>
                  ))}
                </div>
              </div>

              {/* Footer Note */}
              <div className="pt-4 border-t border-white/10 flex items-center justify-between text-[11px] font-bold text-emerald-400/90">
                <span>{service.footerNote}</span>

                <span className="text-emerald-500 group-hover:translate-x-1 transition-transform">
                  →
                </span>
              </div>
            </div>
          ))}
        </ScrollRevealGroup>
      </div>
    </section>
  );
}