import { useEffect, useState, type FormEvent } from 'react'
import { useNavigate } from 'react-router-dom'
import {
  AlertCircle,
  ArrowLeft,
  ArrowRight,
  Banknote,
  Briefcase,
  Calendar,
  Check,
  Eye,
  EyeOff,
  FileImage,
  Info,
  Lock,
  Mail,
  MapPin,
  Phone,
  ShieldCheck,
  User,
} from 'lucide-react'
import { ROUTES } from '@/config/routes'
import { COOPERATIVE_INFO } from '@/config/constants/rules'
import { useAppDispatch, useAppSelector } from '@/store/hooks'
import { useLoading } from '@/context/LoadingContext'
import {
  autentikasiActions,
  registerAnggota,
} from '@/store/slices/autentikasiSlice'
import AuthSplitShowcaseLayout, {
  type AuthTestimonial,
} from '@/components/auth/AuthSplitShowcaseLayout'
import {
  compressImageFile,
  DEFAULT_MAX_IMAGE_BYTES,
} from '@/utils/imageCompressor'

const OCCUPATION_OPTIONS = [
  'Purna Pekerja Migran Indonesia (PMI)',
  'Keluarga Buruh Migran',
  'Wirausaha / UMKM Pedesaan',
  'Petani / Pengolah Hasil Pertanian',
  'Peternak Unggas & Bebek Petelur',
  'Pedagang Pasar / Sembako',
  'Ibu Rumah Tangga Produktif',
  'Pegawai Swasta / Lainnya',
]

const blank = {
  email: '',
  password: '',
  confirm: '',
  fullName: '',
  nik: '',
  birthPlace: '',
  birthDate: '',
  gender: 'Perempuan',
  occupation: OCCUPATION_OPTIONS[0],
  phone: '',
  address: '',
}

const MAX_KTP_SIZE = DEFAULT_MAX_IMAGE_BYTES
const ALLOWED_KTP_TYPES = ['image/jpeg', 'image/png', 'image/webp']

const REGISTER_TESTIMONIAL: AuthTestimonial = {
  avatarSrc:
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=120&h=120&fit=crop&crop=face',
  name: 'Budi Santoso',
  handle: 'Anggota Aktif No. #001',
  text: 'Proses pendaftaran calon anggota sangat jelas dan cepat. Setoran Simpanan Pokok tercatat transparan dan langsung membuka akses layanan koperasi.',
}

export default function RegisterPage() {
  const dispatch = useAppDispatch()
  const navigate = useNavigate()
  const { withActionLoading } = useLoading()

  const { registerStatus, registeredAnggota } = useAppSelector(
    (state) => state.autentikasi
  )

  const [step, setStep] = useState<1 | 2>(1)
  const [f, setF] = useState(blank)
  const [fotoKtp, setFotoKtp] = useState<File | null>(null)
  const [isCompressingKtp, setIsCompressingKtp] = useState(false)
  const [showPassword, setShowPassword] = useState(false)
  const [showConfirm, setShowConfirm] = useState(false)
  const [error, setError] = useState('')

  const isLoading = registerStatus === 'loading'

  useEffect(() => {
    dispatch(autentikasiActions.clearRegistration())
  }, [dispatch])

  const set = (k: keyof typeof blank, v: string) => {
    setF((s) => ({ ...s, [k]: v }))
    setError('')
  }

  const next = () => {
    if (!/^[0-9+\-\s]{8,30}$/.test(f.phone.trim())) {
      return setError(
        'Nomor telepon / HP aktif wajib diisi dengan benar (minimal 8 digit).'
      )
    }

    if (
      f.email.trim() &&
      !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(f.email.trim())
    ) {
      return setError(
        'Format email tidak valid (kosongkan jika tidak menggunakan email).'
      )
    }

    if (f.password.length < 8) {
      return setError('Password minimal 8 karakter.')
    }

    if (f.password !== f.confirm) {
      return setError('Konfirmasi password tidak sama.')
    }

    setError('')
    setStep(2)
  }

  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()

    if (!f.fullName.trim()) {
      return setError('Nama lengkap wajib diisi.')
    }

    if (!/^\d{16}$/.test(f.nik)) {
      return setError('NIK harus terdiri dari 16 digit angka.')
    }

    if (!f.birthPlace.trim()) {
      return setError('Tempat lahir wajib diisi.')
    }

    if (!f.birthDate) {
      return setError('Tanggal lahir wajib diisi.')
    }

    const parsedBirthDate = new Date(f.birthDate)
    if (Number.isNaN(parsedBirthDate.getTime()) || parsedBirthDate >= new Date()) {
      return setError('Tanggal lahir harus sebelum hari ini.')
    }

    if (f.gender !== 'Laki-laki' && f.gender !== 'Perempuan') {
      return setError('Jenis kelamin wajib dipilih.')
    }

    if (!f.occupation.trim()) {
      return setError('Pekerjaan / kategori anggota wajib dipilih.')
    }

    if (!/^[0-9+\-\s]{8,30}$/.test(f.phone)) {
      return setError('Nomor telepon tidak valid.')
    }

    if (!f.address.trim()) {
      return setError('Alamat wajib diisi.')
    }

    if (!fotoKtp) {
      return setError('Foto KTP wajib diunggah.')
    }

    if (isCompressingKtp) {
      return setError('Tunggu sebentar, gambar KTP sedang dikompresi...')
    }

    if (!ALLOWED_KTP_TYPES.includes(fotoKtp.type)) {
      return setError('Format foto KTP harus JPG, JPEG, PNG, atau WebP.')
    }

    if (fotoKtp.size > MAX_KTP_SIZE) {
      return setError('Ukuran foto KTP setelah kompresi melebihi 5 MB.')
    }

    setError('')

    await withActionLoading(
      async () => {
        const result = await dispatch(
          registerAnggota({
            nama_lengkap: f.fullName.trim(),
            email: f.email.trim(),
            password: f.password,
            password_confirmation: f.confirm,
            nik: f.nik,
            nomor_telepon: f.phone.trim(),
            alamat: f.address.trim(),
            tempat_lahir: f.birthPlace.trim(),
            tanggal_lahir: f.birthDate,
            jenis_kelamin: f.gender,
            pekerjaan: f.occupation.trim(),
            foto_ktp: fotoKtp,
          })
        )

        if (registerAnggota.rejected.match(result)) {
          setError(
            result.payload ?? 'Pendaftaran gagal. Silakan coba kembali.'
          )
        }
      },
      {
        title: 'Memproses Pendaftaran',
        description:
          'Mengunggah data pendaftaran dan mengamankan berkas KTP Anda...',
        icon: 'user',
        minDuration: 500,
      }
    )
  }

  if (registeredAnggota) {
    return (
      <AuthSplitShowcaseLayout
        showHeader={false}
        badgeText="Registrasi Berhasil"
        testimonial={REGISTER_TESTIMONIAL}
      >
        <div className="space-y-5">
          <div className="text-center space-y-2">
            <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-full bg-emerald-100 text-emerald-700 border border-emerald-200 shadow-2xs">
              <Check className="h-7 w-7 stroke-[2.5]" />
            </div>

            <h1 className="text-2xl sm:text-3xl font-black text-stone-950 tracking-tight">
              Pendaftaran Berhasil
            </h1>

            <p className="text-xs sm:text-sm text-stone-600">
              Selamat, pendaftaran calon anggota Anda berhasil disimpan.
            </p>
          </div>

          <div className="rounded-2xl border border-stone-200 bg-white p-4 sm:p-5 space-y-3 shadow-2xs">
            <p className="text-xs text-stone-500 font-medium">
              Nomor Registrasi Anda
            </p>

            <p className="text-xl font-black tracking-wide text-emerald-700 font-mono">
              {registeredAnggota.nomor_registrasi}
            </p>

            <div className="border-t border-stone-200 pt-3 space-y-2 text-xs">
              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Nama</span>
                <span className="font-bold text-right text-stone-900">
                  {registeredAnggota.nama_lengkap}
                </span>
              </div>

              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Tempat, Tgl Lahir</span>
                <span className="font-bold text-right text-stone-900">
                  {registeredAnggota.tempat_lahir || f.birthPlace || '-'},{' '}
                  {registeredAnggota.tanggal_lahir || f.birthDate || '-'}
                </span>
              </div>

              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Jenis Kelamin</span>
                <span className="font-bold text-right text-stone-900">
                  {registeredAnggota.jenis_kelamin || f.gender}
                </span>
              </div>

              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Pekerjaan</span>
                <span className="font-bold text-right text-stone-900">
                  {registeredAnggota.pekerjaan || f.occupation}
                </span>
              </div>

              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Email</span>
                <span className="font-bold text-right text-stone-900">
                  {registeredAnggota.email || '-'}
                </span>
              </div>

              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Status</span>
                <span className="font-bold text-amber-700 capitalize">
                  {registeredAnggota.status_keanggotaan}
                </span>
              </div>

              <div className="flex justify-between gap-3">
                <span className="text-stone-500">Rekening Simpanan Pokok</span>
                <span className="font-mono font-bold text-right text-stone-900">
                  {registeredAnggota.nomor_rekening_simpanan}
                </span>
              </div>
            </div>
          </div>

          {/* Info Pembayaran Tunai di Kantor Koperasi */}
          <div className="rounded-2xl border border-emerald-200 bg-emerald-50/60 p-4 space-y-3 text-xs">
            <div className="flex items-center justify-between gap-2">
              <span className="font-bold text-emerald-950 flex items-center gap-1.5">
                <Banknote className="w-4 h-4 text-emerald-700 shrink-0" />
                <span>Pembayaran Simpanan Pokok Awal:</span>
              </span>
              <span className="text-[11px] font-bold text-emerald-800 bg-emerald-100 px-2.5 py-0.5 rounded-full">
                Rp 100.000
              </span>
            </div>

            <div className="bg-white p-3.5 rounded-xl border border-emerald-200/80 space-y-2 text-stone-700">
              <div className="font-bold text-stone-900">
                Setor Tunai Langsung di Kantor Koperasi
              </div>
              <p className="text-[11px] leading-relaxed text-stone-600">
                Setelah berkas e-KTP Anda diverifikasi oleh Sekretaris, silakan
                datang langsung ke kantor koperasi untuk melakukan pembayaran
                tunai kepada Bendahara/Kasir dengan menunjukkan nomor registrasi{' '}
                <b className="text-emerald-800 font-mono">
                  {registeredAnggota.nomor_registrasi}
                </b>{' '}
                dan e-KTP asli.
              </p>
              <div className="pt-1.5 border-t border-stone-100 flex items-start gap-1.5 text-[11px] text-stone-600">
                <MapPin className="w-3.5 h-3.5 text-emerald-700 shrink-0 mt-0.5" />
                <span>
                  {COOPERATIVE_INFO.ADDRESS} ({COOPERATIVE_INFO.OFFICE_HOURS})
                </span>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-amber-200 bg-amber-50 p-3.5 text-xs leading-relaxed text-amber-900 flex items-start gap-2.5">
            <Info className="w-4 h-4 text-amber-700 shrink-0 mt-0.5" />
            <span>
              Akun Anda saat ini berstatus <b>menunggu verifikasi</b>. Simpan
              nomor registrasi ini untuk ditunjukkan kepada kasir saat melakukan
              pembayaran tunai Simpanan Pokok di kantor koperasi.
            </span>
          </div>

          <button
            type="button"
            onClick={() => navigate(ROUTES.auth.login)}
            className="w-full min-h-[48px] rounded-2xl bg-emerald-700 hover:bg-emerald-800 font-extrabold text-xs sm:text-sm text-white transition-all cursor-pointer shadow-md hover:shadow-lg active:scale-[0.99] flex items-center justify-center gap-2"
          >
            <span>Masuk ke Akun Portal</span>
            <ArrowRight className="w-4 h-4" />
          </button>
        </div>
      </AuthSplitShowcaseLayout>
    )
  }

  return (
    <AuthSplitShowcaseLayout
      title="Daftar Calon Anggota"
      subtitle="Lengkapi informasi akun dan identitas sesuai KTP untuk bergabung menjadi anggota resmi koperasi."
      testimonial={REGISTER_TESTIMONIAL}
    >
      {/* Stepper Indicator */}
      <div className="mb-5 space-y-2">
        <div className="flex items-center justify-between text-[11px] font-bold">
          <span className="text-emerald-800">
            Langkah {step} dari 2 —{' '}
            {step === 1 ? 'Informasi Akun Portal' : 'Biodata & Berkas e-KTP'}
          </span>
          <span className="text-stone-400 font-mono">
            {step === 1 ? '50%' : '100%'}
          </span>
        </div>
        <div className="grid grid-cols-2 gap-2">
          <div className="h-1.5 rounded-full bg-emerald-600 transition-all" />
          <div
            className={`h-1.5 rounded-full transition-all ${
              step === 2 ? 'bg-emerald-600' : 'bg-stone-200'
            }`}
          />
        </div>
      </div>

      {/* Form */}
      <form
        onSubmit={submit}
        className="space-y-4"
        encType="multipart/form-data"
        noValidate
      >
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

        {step === 1 ? (
          <>
            {/* Field: No. Telepon / WhatsApp */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="register-phone"
                  className="text-xs font-bold text-stone-900"
                >
                  Nomor Telepon / WhatsApp
                </label>
                <span className="text-[11px] font-medium text-emerald-700">
                  Bisa dipakai Login
                </span>
              </div>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <Phone className="w-4 h-4" />
                </div>
                <input
                  id="register-phone"
                  type="tel"
                  autoComplete="tel"
                  value={f.phone}
                  onChange={(e) => set('phone', e.target.value)}
                  placeholder="Contoh: 081234567890"
                  disabled={isLoading}
                  autoFocus
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                />
              </div>
            </div>

            {/* Field: Email (Opsional) */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="register-email"
                  className="text-xs font-bold text-stone-900"
                >
                  Email (Opsional)
                </label>
                <span className="text-[11px] font-medium text-stone-400">
                  Boleh dikosongkan
                </span>
              </div>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <Mail className="w-4 h-4" />
                </div>
                <input
                  id="register-email"
                  type="email"
                  autoComplete="email"
                  value={f.email}
                  onChange={(e) => set('email', e.target.value)}
                  placeholder="nama@email.com (opsional)"
                  disabled={isLoading}
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                />
              </div>
            </div>

            {/* Field: Password */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="register-password"
                  className="text-xs font-bold text-stone-900"
                >
                  Password
                </label>
                <span className="text-[11px] font-medium text-stone-400">
                  Minimal 8 karakter
                </span>
              </div>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <Lock className="w-4 h-4" />
                </div>
                <input
                  id="register-password"
                  type={showPassword ? 'text' : 'password'}
                  autoComplete="new-password"
                  value={f.password}
                  onChange={(e) => set('password', e.target.value)}
                  placeholder="Buat kata sandi minimal 8 karakter"
                  disabled={isLoading}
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

            {/* Field: Konfirmasi Password */}
            <div>
              <label
                htmlFor="register-confirm"
                className="block text-xs font-bold text-stone-900 mb-1.5"
              >
                Konfirmasi Password
              </label>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <Lock className="w-4 h-4" />
                </div>
                <input
                  id="register-confirm"
                  type={showConfirm ? 'text' : 'password'}
                  autoComplete="new-password"
                  value={f.confirm}
                  onChange={(e) => set('confirm', e.target.value)}
                  placeholder="Ulangi password di atas"
                  disabled={isLoading}
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-11 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                />
                <button
                  type="button"
                  onClick={() => setShowConfirm((prev) => !prev)}
                  aria-label={
                    showConfirm
                      ? 'Sembunyikan konfirmasi password'
                      : 'Tampilkan konfirmasi password'
                  }
                  className="absolute inset-y-0 right-3 flex items-center cursor-pointer text-stone-400 hover:text-stone-700 p-1"
                >
                  {showConfirm ? (
                    <EyeOff className="w-4 h-4" />
                  ) : (
                    <Eye className="w-4 h-4" />
                  )}
                </button>
              </div>
            </div>

            <button
              type="button"
              onClick={next}
              disabled={isLoading}
              className="w-full min-h-[48px] rounded-2xl bg-emerald-700 hover:bg-emerald-800 font-extrabold text-xs sm:text-sm text-white transition-all cursor-pointer shadow-md hover:shadow-lg active:scale-[0.99] flex items-center justify-center gap-2 disabled:opacity-70 mt-2"
            >
              <span>Lanjutkan ke Data Diri</span>
              <ArrowRight className="w-4 h-4" />
            </button>
          </>
        ) : (
          <>
            {/* Field: Nama Lengkap */}
            <div>
              <label
                htmlFor="register-fullname"
                className="block text-xs font-bold text-stone-900 mb-1.5"
              >
                Nama Lengkap (sesuai KTP)
              </label>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <User className="w-4 h-4" />
                </div>
                <input
                  id="register-fullname"
                  type="text"
                  value={f.fullName}
                  onChange={(e) => set('fullName', e.target.value)}
                  placeholder="Nama lengkap sesuai e-KTP"
                  disabled={isLoading}
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                />
              </div>
            </div>

            {/* Field: NIK */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="register-nik"
                  className="text-xs font-bold text-stone-900"
                >
                  Nomor Induk Kependudukan (NIK)
                </label>
                <span className="text-[11px] font-medium text-stone-400">
                  16 digit angka
                </span>
              </div>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <ShieldCheck className="w-4 h-4" />
                </div>
                <input
                  id="register-nik"
                  type="text"
                  inputMode="numeric"
                  maxLength={16}
                  value={f.nik}
                  onChange={(e) => set('nik', e.target.value.replace(/\D/g, ''))}
                  placeholder="Contoh: 3212xxxxxxxxxxxx"
                  disabled={isLoading}
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 font-mono disabled:opacity-60"
                />
              </div>
            </div>

            {/* Field: Tempat & Tanggal Lahir */}
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label
                  htmlFor="register-birth-place"
                  className="block text-xs font-bold text-stone-900 mb-1.5"
                >
                  Tempat Lahir
                </label>
                <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                  <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                    <MapPin className="w-4 h-4" />
                  </div>
                  <input
                    id="register-birth-place"
                    type="text"
                    value={f.birthPlace}
                    onChange={(e) => set('birthPlace', e.target.value)}
                    placeholder="Contoh: Indramayu"
                    disabled={isLoading}
                    className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-3 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 disabled:opacity-60"
                  />
                </div>
              </div>

              <div>
                <label
                  htmlFor="register-birth-date"
                  className="block text-xs font-bold text-stone-900 mb-1.5"
                >
                  Tanggal Lahir
                </label>
                <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                  <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                    <Calendar className="w-4 h-4" />
                  </div>
                  <input
                    id="register-birth-date"
                    type="date"
                    max={new Date().toISOString().split('T')[0]}
                    value={f.birthDate}
                    onChange={(e) => set('birthDate', e.target.value)}
                    disabled={isLoading}
                    className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-3 rounded-2xl focus:outline-none text-stone-900 disabled:opacity-60"
                  />
                </div>
              </div>
            </div>

            {/* Field: Jenis Kelamin */}
            <div>
              <span className="block text-xs font-bold text-stone-900 mb-1.5">
                Jenis Kelamin
              </span>
              <div className="grid grid-cols-2 gap-2.5">
                {(['Laki-laki', 'Perempuan'] as const).map((option) => {
                  const selected = f.gender === option
                  return (
                    <button
                      key={option}
                      type="button"
                      disabled={isLoading}
                      onClick={() => set('gender', option)}
                      className={`py-3 px-3.5 rounded-2xl border text-xs font-bold transition-all cursor-pointer flex items-center justify-center gap-2 ${
                        selected
                          ? 'border-emerald-600 bg-emerald-50 text-emerald-900 shadow-2xs ring-2 ring-emerald-600/10'
                          : 'border-stone-200 bg-white text-stone-600 hover:border-stone-300'
                      }`}
                    >
                      <span
                        className={`w-2 h-2 rounded-full ${
                          selected ? 'bg-emerald-600' : 'bg-stone-300'
                        }`}
                      />
                      <span>{option}</span>
                    </button>
                  )
                })}
              </div>
            </div>

            {/* Field: Pekerjaan / Kategori Anggota */}
            <div>
              <label
                htmlFor="register-occupation"
                className="block text-xs font-bold text-stone-900 mb-1.5"
              >
                Pekerjaan / Kategori Anggota
              </label>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-stone-400">
                  <Briefcase className="w-4 h-4" />
                </div>
                <select
                  id="register-occupation"
                  value={f.occupation}
                  onChange={(e) => set('occupation', e.target.value)}
                  disabled={isLoading}
                  className="w-full bg-transparent text-xs sm:text-sm py-3.5 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 disabled:opacity-60 cursor-pointer"
                >
                  {OCCUPATION_OPTIONS.map((item) => (
                    <option key={item} value={item}>
                      {item}
                    </option>
                  ))}
                </select>
              </div>
            </div>

            {/* Field: Alamat */}
            <div>
              <label
                htmlFor="register-address"
                className="block text-xs font-bold text-stone-900 mb-1.5"
              >
                Alamat Domisili Lengkap
              </label>
              <div className="relative rounded-2xl bg-white border border-stone-200 shadow-2xs transition-all focus-within:border-emerald-600 focus-within:ring-4 focus-within:ring-emerald-600/10 hover:border-stone-300">
                <div className="absolute top-3.5 left-3.5 pointer-events-none text-stone-400">
                  <MapPin className="w-4 h-4" />
                </div>
                <textarea
                  id="register-address"
                  rows={2}
                  value={f.address}
                  onChange={(e) => set('address', e.target.value)}
                  placeholder="Desa/Kelurahan, RT/RW, Kecamatan, Kabupaten"
                  disabled={isLoading}
                  className="w-full bg-transparent text-xs sm:text-sm py-3 pl-10 pr-4 rounded-2xl focus:outline-none text-stone-900 placeholder:text-stone-400 resize-none disabled:opacity-60"
                />
              </div>
            </div>

            {/* Field: Upload Foto KTP */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label
                  htmlFor="register-ktp"
                  className="text-xs font-bold text-stone-900"
                >
                  Foto e-KTP
                </label>
                <span className="text-[11px] font-medium text-stone-400">
                  JPG / PNG / WebP • Auto maks. 5 MB
                </span>
              </div>
              <label
                htmlFor="register-ktp"
                className="flex items-center gap-3 rounded-2xl border border-dashed border-stone-300 bg-white p-3.5 hover:border-emerald-500 hover:bg-emerald-50/40 transition-colors cursor-pointer"
              >
                <div className="w-9 h-9 rounded-xl bg-emerald-50 text-emerald-700 border border-emerald-200 flex items-center justify-center shrink-0">
                  <FileImage className="w-4 h-4" />
                </div>
                <div className="min-w-0 flex-1">
                  <div className="text-xs font-bold text-stone-900 truncate">
                    {isCompressingKtp
                      ? 'Mengompresi gambar KTP secara otomatis...'
                      : fotoKtp
                        ? fotoKtp.name
                        : 'Pilih foto e-KTP Anda (bebas ukuran)'}
                  </div>
                  <div className="text-[11px] text-stone-500">
                    {isCompressingKtp
                      ? 'Menyesuaikan ukuran agar optimal (maks. 5 MB)'
                      : fotoKtp
                        ? `${(fotoKtp.size / (1024 * 1024)).toFixed(2)} MB — Siap diunggah`
                        : 'Otomatis dikompres di bawah 5 MB sebelum dikirim'}
                  </div>
                </div>
                <input
                  id="register-ktp"
                  type="file"
                  accept="image/jpeg,image/png,image/webp,.jpg,.jpeg,.png,.webp"
                  disabled={isLoading || isCompressingKtp}
                  onChange={async (e) => {
                    const selected = e.target.files?.[0] ?? null
                    setError('')
                    if (!selected) {
                      setFotoKtp(null)
                      return
                    }
                    if (!selected.type.startsWith('image/') || selected.type === 'image/svg+xml') {
                      setError('Format foto KTP harus berupa gambar JPG, PNG, atau WebP.')
                      return
                    }
                    setIsCompressingKtp(true)
                    try {
                      const compressed = await compressImageFile(selected, {
                        maxDimension: 1600,
                        maxBytes: MAX_KTP_SIZE,
                        quality: 0.82,
                      })
                      setFotoKtp(compressed)
                    } finally {
                      setIsCompressingKtp(false)
                    }
                  }}
                  className="sr-only"
                />
              </label>
            </div>

            <div className="rounded-2xl border border-amber-200 bg-amber-50/80 p-3.5 text-[11px] leading-relaxed text-amber-900 flex items-start gap-2.5">
              <Info className="w-4 h-4 text-amber-700 shrink-0 mt-0.5" />
              <span>
                Setelah verifikasi KTP oleh Sekretaris, keanggotaan diaktifkan
                mulai setoran awal Simpanan Pokok <b>Rp100.000</b> (membuka
                Simpanan Wajib), <b>Rp500.000</b> (membuka akses Pinjaman), dan{' '}
                <b>Rp1.000.000</b> (membuka seluruh fitur koperasi).
              </span>
            </div>

            <div className="flex gap-2.5 pt-1">
              <button
                type="button"
                disabled={isLoading}
                onClick={() => {
                  setError('')
                  setStep(1)
                }}
                className="min-h-[48px] px-4 rounded-2xl border border-stone-200 bg-white hover:bg-stone-50 text-xs sm:text-sm font-bold text-stone-700 transition-colors cursor-pointer inline-flex items-center justify-center gap-1.5 disabled:opacity-60"
              >
                <ArrowLeft className="w-4 h-4" />
                <span>Kembali</span>
              </button>

              <button
                type="submit"
                disabled={isLoading}
                className="flex-1 min-h-[48px] rounded-2xl bg-emerald-700 hover:bg-emerald-800 font-extrabold text-xs sm:text-sm text-white transition-all cursor-pointer shadow-md hover:shadow-lg active:scale-[0.99] flex items-center justify-center gap-2 disabled:opacity-70"
              >
                {isLoading ? (
                  <>
                    <div className="w-4 h-4 border-2 border-white/30 border-t-white rounded-full animate-spin" />
                    <span>Memproses...</span>
                  </>
                ) : (
                  <>
                    <span>Daftar Sekarang</span>
                    <ArrowRight className="w-4 h-4" />
                  </>
                )}
              </button>
            </div>
          </>
        )}
      </form>

      {/* Login Link */}
      <p className="text-center text-xs text-stone-600 mt-6">
        Sudah terdaftar sebagai anggota?{' '}
        <button
          type="button"
          onClick={() => navigate(ROUTES.auth.login)}
          className="text-emerald-800 font-black hover:underline cursor-pointer inline-flex items-center gap-1"
        >
          <span>Masuk ke Akun Portal</span>
          <ArrowRight className="w-3.5 h-3.5" />
        </button>
      </p>
    </AuthSplitShowcaseLayout>
  )
}
