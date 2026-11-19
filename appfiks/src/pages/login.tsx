import React, { useState } from 'react'
import type { FormEvent } from 'react'
import {
  Eye,
  EyeOff,
  ArrowRight,
  ArrowLeft,
  User,
  Lock,
  AlertCircle,
  CheckCircle2,
  HelpCircle,
  Sparkles,
} from 'lucide-react'
import { useAppDispatch } from '@/store/hooks'
import { useLoading } from '@/context/LoadingContext'
import { loginWithCredentials } from '../store/slices/autentikasiSlice'
import { useLocation, useNavigate } from 'react-router-dom'
import { getAuthorizedReturnPath, HOME_BY_ROLE } from '@/config/access'
import { ROUTES } from '@/config/routes'

interface DemoRole {
  role: string
  label: string
  desc: string
  user: string
  identifier: string
}

const LOGIN_TESTIMONIALS = [
  {
    avatarSrc:
      'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=120&h=120&fit=crop&crop=face',
    name: 'Ibu Siti Rahmawati',
    handle: 'Purna PMI • Anggota Sejak 2023',
    text: 'Sistem keuangan sangat transparan. Pinjaman modal usaha warung saya bebas dari praktik rente dan denda harian.',
  },
  {
    avatarSrc:
      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=120&h=120&fit=crop&crop=face',
    name: 'Budi Santoso',
    handle: 'Anggota Aktif No. #001',
    text: 'Buku kas dan pembagian Sisa Hasil Usaha (SHU) dapat dipantau langsung dari dashboard anggota secara berkala.',
  },
]

const DEMO_ROLES: DemoRole[] = [
  {
    role: 'ketua',
    label: 'Ketua Koperasi',
    desc: 'Persetujuan akhir pinjaman & kebijakan',
    user: 'admin / ketua',
    identifier: 'ketua',
  },
  {
    role: 'bendahara',
    label: 'Bendahara',
    desc: 'Kas, bank & pencairan pinjaman',
    user: 'bendahara',
    identifier: 'bendahara',
  },
  {
    role: 'sekretaris',
    label: 'Sekretaris',
    desc: 'Verifikasi anggota & dokumen',
    user: 'sekretaris',
    identifier: 'sekretaris',
  },
  {
    role: 'pengawas',
    label: 'Dewan Pengawas',
    desc: 'Audit kepatuhan & laporan RAT',
    user: 'pengawas',
    identifier: 'pengawas',
  },
  {
    role: 'anggota',
    label: 'Anggota Aktif',
    desc: 'Simpanan & pengajuan pinjaman',
    user: 'anisa / ashen_kuraesin',
    identifier: 'ashen_kuraesin',
  },
]

export default function LoginPage(): React.JSX.Element {
  const dispatch = useAppDispatch()
  const navigate = useNavigate()
  const location = useLocation()
  const { withActionLoading } = useLoading()

  const [showPassword, setShowPassword] = useState<boolean>(false)
  const [showDemoHelp, setShowDemoHelp] = useState<boolean>(false)

  // Default form bersih & kosong
  const [form, setForm] = useState<{
    identifier: string
    password: string
  }>({
    identifier: '',
    password: '',
  })

  const [error, setError] = useState<string>('')
  const [loading, setLoading] = useState<boolean>(false)

  // ==========================================
  // LOGIN MELALUI REDUX THUNK
  // ==========================================

  const handleSubmit = async (
    event: FormEvent<HTMLFormElement>
  ): Promise<void> => {
    event.preventDefault()

    if (loading) return

    setError('')

    const identifier = form.identifier.trim()
    const password = form.password

    if (!identifier || !password) {
      setError('Mohon lengkapi username/email dan password Anda.')
      return
    }

    setLoading(true)

    try {
      await withActionLoading(
        async () => {
          const result = await dispatch(
            loginWithCredentials({
              identifier,
              password,
            })
          ).unwrap()

          const stateFrom = (location.state as { from?: unknown } | null)?.from
          const queryReturnTo = new URLSearchParams(location.search).get('returnTo')
          const requestedPath =
            queryReturnTo ?? (typeof stateFrom === 'string' ? stateFrom : null)
          const destination =
            getAuthorizedReturnPath(requestedPath, result.role) ??
            HOME_BY_ROLE[result.role]
          navigate(destination, { replace: true })
        },
        {
          title: 'Memverifikasi Akses',
          description: 'Memeriksa hak akses dan mengautentikasi sesi akun Anda...',
          icon: 'check',
          minDuration: 400,
        }
      )
    } catch (err: unknown) {
      const message =
        typeof err === 'string'
          ? err
          : err instanceof Error
            ? err.message
            : 'Username atau password yang Anda masukkan salah.'

      setError(message)
    } finally {
      setLoading(false)
    }
  }

  const handlePickDemo = (identifier: string): void => {
    const isOfficer = ['ketua', 'bendahara', 'sekretaris', 'pengawas', 'admin'].includes(identifier)
    setForm({
      identifier,
      password: isOfficer ? 'password123' : 'default123',
    })
    setError('')
  }

  return (
    <div className="min-h-screen w-full bg-[#FAFAF8] text-stone-900 flex flex-col lg:flex-row overflow-x-hidden selection:bg-emerald-100 selection:text-emerald-900">
      {/* ─── LEFT COLUMN: SIGN-IN FORM & HEADER ─── */}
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
            <span>Portal Resmi Koperasi</span>
          </div>
        </div>

        {/* Center: Main Form Card */}
        <div className="w-full max-w-md mx-auto my-auto py-4">
          {/* Header Brand */}
          <div className="mb-7">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-2xl bg-white border border-stone-200 shadow-2xs mb-4">
              <img
                src="/assets/logo.png"
                alt="Logo Koperasi"
                className="w-6 h-6 object-contain rounded-md"
                onError={(e) => {
                  (e.currentTarget as HTMLImageElement).style.display = 'none'
                }}
              />
              <span className="text-[11px] font-bold text-stone-800">
                Koperasi Peduli Buruh Migran
              </span>
            </div>

            <h1 className="text-3xl sm:text-4xl font-black text-stone-950 tracking-tight leading-tight">
              Masuk ke Portal
            </h1>
            <p className="text-xs sm:text-sm text-stone-600 mt-2 leading-relaxed">
              Silakan masukkan username atau email beserta password untuk mengakses layanan anggota dan pengurus.
            </p>
          </div>

          {/* Form */}
          <form className="space-y-4" onSubmit={handleSubmit} noValidate>
            {/* Error Banner */}
            {error && (
              <div
                role="alert"
                aria-live="polite"
                className="p-3.5 rounded-2xl bg-red-50 border border-red-200 text-red-800 text-xs font-semibold flex items-start gap-2.5 shadow-2xs animate-in fade-in duration-200"
              >
                <AlertCircle className="w-4 h-4 text-red-600 shrink-0 mt-0.5" />
                <span className="leading-relaxed">{error}</span>
              </div>
            )}

            {/* Field: No. HP / Username / Email */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="login-identifier"
                  className="text-xs font-bold text-stone-900"
                >
                  No. HP / Username / Email
                </label>
                <span className="text-[11px] font-medium text-emerald-700">
                  Bisa pakai No. HP
                </span>
              </div>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <User className="w-4 h-4" />
                </div>
                <input
                  id="login-identifier"
                  name="identifier"
                  type="text"
                  autoComplete="username"
                  value={form.identifier}
                  onChange={(e) => {
                    setForm((prev) => ({ ...prev, identifier: e.target.value }))
                    if (error) setError('')
                  }}
                  placeholder="Contoh: 081234567890 atau username"
                  disabled={loading}
                  required
                  autoFocus
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                />
              </div>
            </div>

            {/* Field: Password */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="login-password"
                  className="text-xs font-bold text-stone-900"
                >
                  Password
                </label>
                <button
                  type="button"
                  onClick={() =>
                    window.alert(
                      'Bantuan Reset Password:\nSilakan hubungi Sekretariat / Pengurus Koperasi di kantor atau melalui WhatsApp resmi untuk verifikasi identitas dan permohonan reset kata sandi.'
                    )
                  }
                  className="text-[11px] font-bold text-emerald-800 hover:text-emerald-950 transition-colors cursor-pointer"
                >
                  Lupa password?
                </button>
              </div>

              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <Lock className="w-4 h-4" />
                </div>
                <input
                  id="login-password"
                  name="password"
                  type={showPassword ? 'text' : 'password'}
                  autoComplete="current-password"
                  value={form.password}
                  onChange={(e) => {
                    setForm((prev) => ({ ...prev, password: e.target.value }))
                    if (error) setError('')
                  }}
                  placeholder="Masukkan kata sandi akun"
                  disabled={loading}
                  required
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-11 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((prev) => !prev)}
                  aria-label={
                    showPassword ? 'Sembunyikan password' : 'Tampilkan password'
                  }
                  className="absolute inset-y-0 right-3 flex items-center cursor-pointer text-stone-400 hover:text-stone-700 p-1"
                >
                  {showPassword ? (
                    <EyeOff className="w-4 h-4" />
                  ) : (
                    <Eye className="w-4 h-4" />
                  )}
                </button>
              </div>
            </div>

            {/* Submit Button */}
            <button
              id="btn-login-submit"
              type="submit"
              disabled={loading}
              className="w-full min-h-[48px] rounded-2xl bg-emerald-700 hover:bg-emerald-800 font-extrabold text-xs sm:text-sm text-white transition-all cursor-pointer shadow-md hover:shadow-lg active:scale-[0.99] flex items-center justify-center gap-2 disabled:opacity-70 mt-2"
            >
              {loading ? (
                <>
                  <div className="w-4 h-4 border-2 border-white/30 border-t-white rounded-full animate-spin" />
                  <span>Memverifikasi Akses...</span>
                </>
              ) : (
                <>
                  <span>Masuk ke Akun Portal</span>
                  <ArrowRight className="w-4 h-4" />
                </>
              )}
            </button>
          </form>

          {/* Quick Demo Helper (Collapsible) */}
          <div className="mt-5 pt-4 border-t border-stone-200">
            <button
              type="button"
              onClick={() => setShowDemoHelp((prev) => !prev)}
              className="w-full flex items-center justify-between text-[11px] font-bold text-stone-500 hover:text-stone-800 transition-colors py-1 cursor-pointer"
            >
              <span className="flex items-center gap-1.5">
                <HelpCircle className="w-3.5 h-3.5 text-emerald-700" />
                <span>Petunjuk Akun Uji Coba (Demo Mode)</span>
              </span>
              <span className="text-xs font-mono">{showDemoHelp ? '▲ Tutup' : '▼ Buka'}</span>
            </button>

            {showDemoHelp && (
              <div className="mt-3 p-3.5 rounded-2xl bg-stone-100/90 border border-stone-200 text-xs space-y-2 animate-in fade-in duration-200">
                <p className="text-[11px] text-stone-600 leading-relaxed">
                  Pilih salah satu peran di bawah untuk mengisi form login secara otomatis (pengurus: <code>password123</code>, anggota: <code>default123</code>):
                </p>
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-1.5 pt-1">
                  {DEMO_ROLES.map((d) => (
                    <button
                      key={d.role}
                      type="button"
                      onClick={() => handlePickDemo(d.identifier)}
                      className="text-left p-2 rounded-xl bg-white hover:bg-emerald-50 border border-stone-200 hover:border-emerald-300 transition-colors cursor-pointer group"
                    >
                      <div className="font-bold text-stone-900 group-hover:text-emerald-900 text-[11px]">
                        {d.label}
                      </div>
                      <div className="text-[10px] text-stone-500 font-mono">
                        user: {d.user}
                      </div>
                    </button>
                  ))}
                </div>
              </div>
            )}
          </div>

          {/* Register Link */}
          <p className="text-center text-xs text-stone-600 mt-6">
            Belum terdaftar sebagai anggota?{' '}
            <button
              type="button"
              onClick={() => navigate(ROUTES.auth.register)}
              className="text-emerald-800 font-black hover:underline cursor-pointer"
            >
              Daftar Calon Anggota Baru →
            </button>
          </p>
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
                  src={LOGIN_TESTIMONIALS[0].avatarSrc}
                  alt={LOGIN_TESTIMONIALS[0].name}
                  className="w-12 h-12 rounded-2xl object-cover border-2 border-white/30 shrink-0"
                />
                <div>
                  <div className="flex items-center gap-2">
                    <span className="font-extrabold text-sm text-white">
                      {LOGIN_TESTIMONIALS[0].name}
                    </span>
                    <span className="text-[10px] font-mono font-semibold text-emerald-300 bg-emerald-950/80 px-2 py-0.5 rounded-full border border-emerald-700/50">
                      {LOGIN_TESTIMONIALS[0].handle}
                    </span>
                  </div>
                  <p className="text-xs text-stone-200 mt-1.5 leading-relaxed italic">
                    "{LOGIN_TESTIMONIALS[0].text}"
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
