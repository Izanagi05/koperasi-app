import React, { useState } from 'react'
import type { FormEvent } from 'react'
import {
  Eye,
  EyeOff,
  ArrowRight,
  User,
  Lock,
  AlertCircle,
  HelpCircle,
  ChevronDown,
  ChevronUp,
} from 'lucide-react'
import { useAppDispatch } from '@/store/hooks'
import { useLoading } from '@/context/LoadingContext'
import { loginWithCredentials } from '../store/slices/autentikasiSlice'
import { useLocation, useNavigate } from 'react-router-dom'
import { getAuthorizedReturnPath, HOME_BY_ROLE } from '@/config/access'
import { ROUTES } from '@/config/routes'
import AuthSplitShowcaseLayout from '@/components/auth/AuthSplitShowcaseLayout'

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
    label: 'Ketua (Ashen Kuraesin)',
    desc: 'Persetujuan akhir pinjaman & kebijakan',
    user: 'ashen_kuraesin / ketua',
    identifier: 'ashen_kuraesin',
  },
  {
    role: 'sekretaris',
    label: 'Sekretaris (Nurliawati)',
    desc: 'Verifikasi anggota & dokumen',
    user: 'nurliawati / sekretaris',
    identifier: 'nurliawati',
  },
  {
    role: 'bendahara',
    label: 'Bendahara (Wiwin C)',
    desc: 'Kas, simpanan & pencairan pinjaman',
    user: 'wiwin_c / bendahara',
    identifier: 'wiwin_c',
  },
  {
    role: 'pengawas',
    label: 'Pengawas (Laely Khiyaroh)',
    desc: 'Audit kepatuhan & laporan RAT',
    user: 'laely_khiyaroh / pengawas',
    identifier: 'laely_khiyaroh',
  },
  {
    role: 'pengawas2',
    label: 'Pengawas (Winda Meylani)',
    desc: 'Pengawas unit usaha & keuangan',
    user: 'winda_meylani',
    identifier: 'winda_meylani',
  },
  {
    role: 'anggota',
    label: 'Anggota Aktif (Anisa)',
    desc: 'Simpanan & pengajuan pinjaman',
    user: 'anisa / eha',
    identifier: 'anisa',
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
    const isOfficer = [
      'ketua',
      'bendahara',
      'sekretaris',
      'pengawas',
      'admin',
      'ashen_kuraesin',
      'nurliawati',
      'wiwin_c',
      'laely_khiyaroh',
      'winda_meylani',
    ].includes(identifier)
    setForm({
      identifier,
      password: isOfficer ? 'password123' : 'default123',
    })
    setError('')
  }

  return (
    <AuthSplitShowcaseLayout
      title="Masuk ke Portal"
      subtitle="Silakan masukkan username atau email beserta password untuk mengakses layanan anggota dan pengurus."
      testimonial={LOGIN_TESTIMONIALS[0]}
    >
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
              <span className="inline-flex items-center gap-1 text-xs font-medium">
                {showDemoHelp ? (
                  <>
                    <ChevronUp className="w-3.5 h-3.5" />
                    <span>Tutup</span>
                  </>
                ) : (
                  <>
                    <ChevronDown className="w-3.5 h-3.5" />
                    <span>Buka</span>
                  </>
                )}
              </span>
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
              className="text-emerald-800 font-black hover:underline cursor-pointer inline-flex items-center gap-1"
            >
              <span>Daftar Calon Anggota Baru</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </button>
          </p>
    </AuthSplitShowcaseLayout>
  )
}
