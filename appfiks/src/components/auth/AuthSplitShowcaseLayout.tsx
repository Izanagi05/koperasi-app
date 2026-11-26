import type { ReactNode } from 'react'
import { useNavigate } from 'react-router-dom'
import { ArrowLeft, CheckCircle2, Sparkles } from 'lucide-react'
import { ROUTES } from '@/config/routes'

export interface AuthTestimonial {
  avatarSrc: string
  name: string
  handle: string
  text: string
}

const DEFAULT_TESTIMONIAL: AuthTestimonial = {
  avatarSrc:
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=120&h=120&fit=crop&crop=face',
  name: 'Ibu Siti Rahmawati',
  handle: 'Purna PMI • Anggota Sejak 2023',
  text: 'Sistem keuangan sangat transparan. Pinjaman modal usaha warung saya bebas dari praktik rente dan denda harian.',
}

interface AuthSplitShowcaseLayoutProps {
  children: ReactNode
  testimonial?: AuthTestimonial
  badgeText?: string
  showHeader?: boolean
  title?: string
  subtitle?: string
}

/**
 * Tata letak dua kolom full-screen terpadu untuk halaman autentikasi (Masuk & Daftar)
 * agar konsisten antara kiri (formulir portal) dan kanan (showcase koperasi).
 */
export default function AuthSplitShowcaseLayout({
  children,
  testimonial = DEFAULT_TESTIMONIAL,
  badgeText = 'Portal Resmi Koperasi',
  showHeader = true,
  title,
  subtitle,
}: AuthSplitShowcaseLayoutProps) {
  const navigate = useNavigate()

  return (
    <div className="min-h-screen w-full bg-[#FAFAF8] text-stone-900 flex flex-col lg:flex-row overflow-x-hidden selection:bg-emerald-100 selection:text-emerald-900">
      {/* ─── LEFT COLUMN: AUTH FORM & HEADER ─── */}
      <section className="w-full lg:w-[50%] xl:w-[46%] min-h-screen flex flex-col justify-between p-6 sm:p-10 lg:p-12 xl:p-16 relative z-10">
        {/* Top bar: Back to Home + Status Badge */}
        <div className="flex items-center justify-between gap-4 mb-8">
          <button
            type="button"
            onClick={() => navigate(ROUTES.home)}
            className="inline-flex items-center gap-2 text-xs font-bold text-stone-600 hover:text-emerald-800 transition-colors group cursor-pointer"
          >
            <div className="w-8 h-8 rounded-xl border border-stone-200 bg-white shadow-2xs flex items-center justify-center group-hover:border-emerald-600 group-hover:bg-emerald-50 transition-colors">
              <ArrowLeft className="w-4 h-4 text-stone-600 group-hover:text-emerald-800 transition-transform group-hover:-translate-x-0.5" />
            </div>
            <span>Kembali ke Beranda</span>
          </button>

          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-emerald-50 border border-emerald-200 text-emerald-800 text-[11px] font-bold tracking-wide">
            <span className="w-1.5 h-1.5 rounded-full bg-emerald-600 animate-pulse" />
            <span>{badgeText}</span>
          </div>
        </div>

        {/* Center: Main Form Content */}
        <div className="w-full max-w-md mx-auto my-auto py-4">
          {showHeader && (title || subtitle) && (
            <div className="mb-7">
              <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-2xl bg-white border border-stone-200 shadow-2xs mb-4">
                <img
                  src="/assets/logo.png"
                  alt="Logo Koperasi"
                  className="w-6 h-6 object-contain rounded-md"
                  onError={(e) => {
                    ;(e.currentTarget as HTMLImageElement).style.display = 'none'
                  }}
                />
                <span className="text-[11px] font-bold text-stone-800">
                  Koperasi Peduli Buruh Migran
                </span>
              </div>

              {title && (
                <h1 className="text-3xl sm:text-4xl font-black text-stone-950 tracking-tight leading-tight">
                  {title}
                </h1>
              )}
              {subtitle && (
                <p className="text-xs sm:text-sm text-stone-600 mt-2 leading-relaxed">
                  {subtitle}
                </p>
              )}
            </div>
          )}

          {children}
        </div>

        {/* Bottom Legal / Copyright */}
        <div className="pt-6 border-t border-stone-200 flex flex-col sm:flex-row items-center justify-between gap-2 text-[11px] text-stone-500">
          <span>Badan Hukum No. AHU-0001234.AH.01.26.TAHUN 2023 • Desa Juntinyuat</span>
          <span>© {new Date().getFullYear()} Koperasi Peduli Buruh Migran</span>
        </div>
      </section>

      {/* ─── RIGHT COLUMN: VISUAL BRAND SHOWCASE (Desktop only) ─── */}
      <section className="hidden lg:flex flex-1 relative p-4 xl:p-6 min-h-screen">
        <div
          className="w-full h-full rounded-[32px] overflow-hidden relative shadow-2xl border border-stone-800 bg-cover bg-center flex flex-col justify-between p-8 xl:p-12 text-white"
          style={{
            backgroundImage: `url('https://images.unsplash.com/photo-1600880292089-90a7e086ee0c?w=1400&h=1000&fit=crop&auto=format')`,
          }}
        >
          {/* Deep Dark Green Gradient Overlay */}
          <div className="absolute inset-0 bg-gradient-to-t from-[#07190D] via-[#07190D]/75 to-black/40 pointer-events-none" />

          {/* Top Status Bar */}
          <div className="relative z-10 flex items-center justify-between gap-4">
            <div className="flex items-center gap-2.5 px-4 py-1.5 rounded-full bg-white/10 backdrop-blur-md border border-white/20 text-xs font-bold text-white shadow-xs">
              <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
              <span>Sistem Koperasi Berbadan Hukum RI</span>
            </div>

            <div className="font-mono text-xs text-stone-200 bg-black/40 px-3.5 py-1.5 rounded-full backdrop-blur-md border border-white/10">
              UU No. 25/1992
            </div>
          </div>

          {/* Center: Mission & Value Proposition */}
          <div className="relative z-10 max-w-lg my-auto py-8">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-500/20 text-emerald-300 text-xs font-bold font-mono uppercase tracking-wider mb-4 border border-emerald-500/30">
              <Sparkles className="w-3.5 h-3.5 text-emerald-400" />
              <span>Gotong Royong & Kemandirian Finansial</span>
            </div>

            <h2 className="text-3xl xl:text-4xl font-black text-white tracking-tight leading-tight mb-4">
              Pengelolaan Transparan,<br />
              <span className="text-emerald-400">Bebas Rentenir & Denda Rente.</span>
            </h2>

            <p className="text-stone-300 text-sm leading-relaxed mb-6">
              Mewujudkan kesejahteraan bersama bagi purna buruh migran dan masyarakat desa melalui pembukuan digital yang akuntabel serta kemudahan simpan pinjam yang adil.
            </p>

            {/* 3 Pillars Row */}
            <div className="grid grid-cols-3 gap-3 pt-2 border-t border-white/15">
              <div className="p-3 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-xs">
                <div className="flex items-center gap-1.5 text-emerald-400 text-xs font-bold mb-1">
                  <CheckCircle2 className="w-3.5 h-3.5" />
                  <span>Tanpa Denda</span>
                </div>
                <div className="text-[11px] text-stone-300 leading-tight">
                  Evaluasi 3 bulan tanpa bunga berbunga
                </div>
              </div>

              <div className="p-3 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-xs">
                <div className="flex items-center gap-1.5 text-emerald-400 text-xs font-bold mb-1">
                  <CheckCircle2 className="w-3.5 h-3.5" />
                  <span>Buku Kas Terbuka</span>
                </div>
                <div className="text-[11px] text-stone-300 leading-tight">
                  Saldo kas & bank diaudit berkala
                </div>
              </div>

              <div className="p-3 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-xs">
                <div className="flex items-center gap-1.5 text-emerald-400 text-xs font-bold mb-1">
                  <CheckCircle2 className="w-3.5 h-3.5" />
                  <span>SHU Transparan</span>
                </div>
                <div className="text-[11px] text-stone-300 leading-tight">
                  Dibagikan adil di Rapat Tahunan (RAT)
                </div>
              </div>
            </div>
          </div>

          {/* Bottom Testimonials Card */}
          <div className="relative z-10 pt-4">
            <div className="p-5 rounded-3xl bg-white/10 backdrop-blur-xl border border-white/15 shadow-xl max-w-xl">
              <div className="flex items-start gap-4">
                <img
                  src={testimonial.avatarSrc}
                  alt={testimonial.name}
                  className="w-12 h-12 rounded-2xl object-cover border-2 border-white/30 shrink-0"
                />
                <div>
                  <div className="flex items-center gap-2">
                    <span className="font-extrabold text-sm text-white">
                      {testimonial.name}
                    </span>
                    <span className="text-[10px] font-mono font-semibold text-emerald-300 bg-emerald-950/80 px-2 py-0.5 rounded-full border border-emerald-700/50">
                      {testimonial.handle}
                    </span>
                  </div>
                  <p className="text-xs text-stone-200 mt-1.5 leading-relaxed italic">
                    "{testimonial.text}"
                  </p>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>
  )
}
