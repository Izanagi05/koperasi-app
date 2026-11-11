import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Modal } from '../../components/ui/Modal'
import {
  IconCheck,
  IconClock,
  IconAlertCircle,
} from '../../components/ui/Icons'
import { ArrowUpRight, Calendar, CreditCard, Plus } from 'lucide-react'
import { COOPERATIVE_RULES, COOPERATIVE_INFO } from '../../constants/rules'
import { MemberTab } from './MemberLayout'

interface MemberDashboardProps {
  onNavigateTab: (tab: MemberTab) => void
}

export const MemberDashboard: React.FC<MemberDashboardProps> = ({ onNavigateTab }) => {
  const {
    currentUser,
    members,
    loans,
    savings,
    getMemberSavingsSummary,
    depositSimpananWajib,
  } = useApp()

  const [isDepositModalOpen, setIsDepositModalOpen] = useState(false)
  const [depositMonths, setDepositMonths] = useState(1)
  const [chartPeriod, setChartPeriod] = useState<'monthly' | 'annually'>('annually')

  // Sinkronisasi dengan Left Floating Dock (Sub-Fitur Dashboard Anggota)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ tab: string; subId: string }>
      if (custom.detail?.tab !== 'dashboard') return
      const { subId } = custom.detail
      if (subId === 'overview') {
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'chart') {
        setChartPeriod((prev) => (prev === 'annually' ? 'monthly' : 'annually'))
      } else if (subId === 'loan_status') {
        onNavigateTab('loans')
      } else if (subId === 'history') {
        onNavigateTab('transactions')
      }
    }
    window.addEventListener('member-subfeature', handleSubFeature)
    return () => window.removeEventListener('member-subfeature', handleSubFeature)
  }, [onNavigateTab])

  const memberProfile = members.find(
    (m) =>
      (m.userId && currentUser.id && String(m.userId) === String(currentUser.id)) ||
      (currentUser.memberId && String(m.id) === String(currentUser.memberId)) ||
      (currentUser.email && m.email && m.email.toLowerCase() === currentUser.email.toLowerCase())
  )

  const isCalon =
    currentUser.role === 'calon_anggota' ||
    memberProfile?.status === 'PENDING_VERIFICATION' ||
    memberProfile?.status === 'PAYMENT_PENDING'

  // --- CALON ANGGOTA VIEW ---
  if (isCalon) {
    const isStep2 = memberProfile?.status === 'PENDING_VERIFICATION'
    const isStep3 = memberProfile?.status === 'PAYMENT_PENDING'

    return (
      <div className="space-y-6 max-w-5xl mx-auto">
        <div className="bg-white rounded-[28px] p-6 sm:p-8 border border-[#E4EDE8] shadow-[0_4px_24px_rgba(9,164,110,0.04)]">
          <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
            <div>
              <div className="flex items-center gap-2 mb-2">
                <Badge variant="warning">Tahap Verifikasi Pendaftaran</Badge>
                <span className="text-xs text-[#6B7280] font-mono">
                  ID: {memberProfile?.memberNumber || 'CALON-NEW'}
                </span>
              </div>
              <h1 className="text-2xl sm:text-3xl font-extrabold text-[#111827] tracking-tight">
                Selamat Datang, {currentUser.name}!
              </h1>
              <p className="text-xs sm:text-sm text-[#6B7280] mt-1.5 leading-relaxed max-w-2xl">
                Data pendaftaran online Anda telah tersimpan di sistem koperasi. Ikuti alur 4 tahap di bawah ini untuk mengaktifkan keanggotaan penuh Anda.
              </p>
            </div>
          </div>
        </div>

        <div className="bg-white rounded-[28px] p-6 border border-[#E4EDE8] shadow-[0_4px_24px_rgba(9,164,110,0.04)]">
          <h2 className="text-base font-bold text-[#111827] mb-6 flex items-center gap-2">
            <span className="w-2.5 h-2.5 rounded-full bg-[#09A46E]" />
            Alur Aktivasi Keanggotaan Koperasi
          </h2>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            <div className="p-4 rounded-2xl border border-[#09A46E]/30 bg-[#E8F7F1]/60">
              <div className="flex items-center gap-2 mb-2 text-[#09A46E] font-bold text-xs uppercase tracking-wider">
                <span className="w-5 h-5 rounded-full bg-[#09A46E] text-white flex items-center justify-center text-[10px]">
                  <IconCheck size={12} />
                </span>
                Tahap 01
              </div>
              <div className="font-bold text-sm text-[#111827]">Daftar Online</div>
              <div className="text-xs text-[#374151] mt-1 leading-relaxed">
                Biodata dan akun telah berhasil dikirim ke sekretariat.
              </div>
            </div>

            <div
              className={`p-4 rounded-2xl border transition-all ${
                isStep2
                  ? 'border-amber-300 bg-amber-50/70 ring-2 ring-amber-300/40'
                  : 'border-[#09A46E]/30 bg-[#E8F7F1]/60'
              }`}
            >
              <div
                className={`flex items-center gap-2 mb-2 font-bold text-xs uppercase tracking-wider ${
                  isStep2 ? 'text-amber-800' : 'text-[#09A46E]'
                }`}
              >
                <span
                  className={`w-5 h-5 rounded-full flex items-center justify-center text-[10px] text-white ${
                    isStep2 ? 'bg-amber-600' : 'bg-[#09A46E]'
                  }`}
                >
                  {isStep2 ? <IconClock size={12} /> : <IconCheck size={12} />}
                </span>
                Tahap 02
              </div>
              <div className="font-bold text-sm text-[#111827]">Verifikasi Fisik</div>
              <div className="text-xs text-[#6B7280] mt-1 leading-relaxed">
                {isStep2
                  ? 'Datang ke kantor koperasi membawa KTP dan KK asli untuk validasi sekretaris.'
                  : 'Dokumen fisik e-KTP & KK telah diverifikasi sekretaris.'}
              </div>
            </div>

            <div
              className={`p-4 rounded-2xl border transition-all ${
                isStep3
                  ? 'border-amber-300 bg-amber-50/70 ring-2 ring-amber-300/40'
                  : memberProfile?.simpananPokokPaid
                  ? 'border-[#09A46E]/30 bg-[#E8F7F1]/60'
                  : 'border-[#E4EDE8] bg-[#F8FBF9]'
              }`}
            >
              <div
                className={`flex items-center gap-2 mb-2 font-bold text-xs uppercase tracking-wider ${
                  isStep3
                    ? 'text-amber-800'
                    : memberProfile?.simpananPokokPaid
                    ? 'text-[#09A46E]'
                    : 'text-[#6B7280]'
                }`}
              >
                <span
                  className={`w-5 h-5 rounded-full flex items-center justify-center text-[10px] ${
                    memberProfile?.simpananPokokPaid
                      ? 'bg-[#09A46E] text-white'
                      : isStep3
                      ? 'bg-amber-600 text-white'
                      : 'bg-[#E4EDE8] text-[#6B7280]'
                  }`}
                >
                  {memberProfile?.simpananPokokPaid ? <IconCheck size={12} /> : '03'}
                </span>
                Tahap 03
              </div>
              <div className="font-bold text-sm text-[#111827]">Simpanan Pokok</div>
              <div className="text-xs text-[#6B7280] mt-1 leading-relaxed">
                Setoran Rp1.000.000 dicatat oleh Bendahara.
              </div>
            </div>

            <div className="p-4 rounded-2xl border border-[#E4EDE8] bg-[#F8FBF9]">
              <div className="flex items-center gap-2 mb-2 font-bold text-xs uppercase tracking-wider text-[#6B7280]">
                <span className="w-5 h-5 rounded-full bg-[#E4EDE8] text-[#6B7280] flex items-center justify-center text-[10px]">
                  04
                </span>
                Tahap 04
              </div>
              <div className="font-bold text-sm text-[#111827]">Akun Aktif Penuh</div>
              <div className="text-xs text-[#6B7280] mt-1 leading-relaxed">
                Dapatkan nomor anggota resmi dan akses penuh layanan koperasi.
              </div>
            </div>
          </div>
        </div>

        <div className="bg-white rounded-[28px] p-6 border border-[#E4EDE8] shadow-[0_4px_24px_rgba(9,164,110,0.04)] space-y-3">
          <h3 className="font-bold text-sm text-[#111827] flex items-center gap-2">
            <IconAlertCircle className="text-[#09A46E]" size={18} />
            Persyaratan yang Wajib Dibawa ke Kantor Koperasi
          </h3>
          <p className="text-xs text-[#6B7280]">
            Silakan berkunjung pada jam operasional kerja ({COOPERATIVE_INFO.OFFICE_HOURS}) di alamat{' '}
            <strong>{COOPERATIVE_INFO.ADDRESS}</strong>.
          </p>
        </div>
      </div>
    )
  }

  // --- ANGGOTA AKTIF VIEW (Quixotic Bento Dashboard Layout) ---
  const memberId = memberProfile?.id || currentUser.memberId || 'MEM-001'
  const savingsSummary = getMemberSavingsSummary(memberId)

  const memberActiveLoan = loans.find(
    (l) =>
      ((memberId && String(l.memberId) === String(memberId)) ||
        (memberProfile && l.memberNumber === memberProfile.memberNumber)) &&
      (l.status === 'ACTIVE' || l.status === 'EXTENDED')
  )

  const nextInstallment = memberActiveLoan?.installments.find(
    (ins) => ins.status === 'UPCOMING' || ins.status === 'DUE'
  )

  const memberSavingsHistory = savings
    .filter(
      (s) =>
        (memberId && String(s.memberId) === String(memberId)) ||
        (memberProfile && s.memberName === memberProfile.fullName)
    )
    .slice(0, 5)

  const barChartData =
    chartPeriod === 'monthly'
      ? [
          { label: 'JAN', heightPct: 45, isPeak: false },
          { label: 'FEB', heightPct: 68, isPeak: false },
          { label: 'MAR', heightPct: 55, isPeak: false },
          { label: 'APR', heightPct: 88, isPeak: true, growth: '+17.8%' },
          { label: 'MEI', heightPct: 64, isPeak: false },
          { label: 'JUN', heightPct: 76, isPeak: false },
        ]
      : [
          { label: 'JAN', heightPct: 42, isPeak: false },
          { label: 'FEB', heightPct: 72, isPeak: false },
          { label: 'MAR', heightPct: 58, isPeak: false },
          { label: 'APR', heightPct: 90, isPeak: true, growth: '+17.8%' },
          { label: 'MEI', heightPct: 65, isPeak: false },
          { label: 'JUN', heightPct: 80, isPeak: false },
        ]

  const firstName = currentUser.name.split(' ')[0]

  return (
    <div className="space-y-5 sm:space-y-6 pb-6 animate-in fade-in duration-300 w-full min-w-0">
      {/* ─── 1. HERO GREETING & ACTION BAR (Consistent with Admin Dashboard) ─── */}
      <div className="bg-white rounded-2xl p-4 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div className="min-w-0">
          <h1 className="text-lg sm:text-2xl lg:text-[26px] tracking-tight text-[#111827] leading-tight break-words">
            <span className="font-extrabold">Selamat Datang, </span>
            <span className="font-semibold text-[#09A46E]">{firstName}</span>
          </h1>
          <p className="text-xs text-[#6B7280] mt-1 truncate sm:whitespace-normal">
            Portal Anggota Koperasi Peduli Buruh Migran Indramayu
          </p>
        </div>

        <div className="flex flex-wrap sm:flex-nowrap items-center gap-2 sm:gap-2.5 w-full md:w-auto shrink-0">
          <button
            onClick={() => onNavigateTab('transactions')}
            className="flex-1 sm:flex-initial inline-flex items-center justify-center gap-2 bg-[#F8FAF7] hover:bg-[#E8F7F1] text-[#111827] text-xs font-semibold px-3 sm:px-3.5 py-2 rounded-xl border border-[#DCE3DE] transition-all cursor-pointer whitespace-nowrap"
          >
            <Calendar size={14} className="text-[#09A46E] shrink-0" />
            <span className="truncate">No. Anggota: {memberProfile?.memberNumber || 'AGT-2024-001'}</span>
          </button>

          <button
            onClick={() => setIsDepositModalOpen(true)}
            className="flex-1 sm:flex-initial inline-flex items-center justify-center gap-1.5 bg-[#09A46E] hover:bg-[#078559] text-white text-xs font-bold px-3.5 sm:px-4 py-2 rounded-xl shadow-xs transition-all cursor-pointer whitespace-nowrap"
          >
            <Plus size={14} className="shrink-0" />
            <span>Setor Simpanan</span>
          </button>
        </div>
      </div>

      {/* ─── 2. MAIN 12-COLUMN BENTO GRID (Aligned with Admin Layout) ─── */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5 items-stretch w-full min-w-0">
        {/* ═══ LEFT + CENTER 8 COLUMNS ═══ */}
        <div className="xl:col-span-8 flex flex-col gap-5 min-w-0 w-full">
          <div className="grid grid-cols-1 md:grid-cols-12 gap-5 items-stretch w-full min-w-0">
            {/* ── Col 1: Kartu Simpanan Anggota + Simpanan Wajib (5 cols) ── */}
            <div className="md:col-span-5 flex flex-col justify-between gap-5 min-w-0 w-full">
              {/* Card 1A: Kartu Simpanan Digital (Consistent Emerald Smart Card) */}
              <div className="bg-white rounded-2xl p-4 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col justify-between flex-1 min-w-0">
                <div className="flex items-start justify-between mb-4 gap-2">
                  <div className="min-w-0">
                    <h2 className="text-sm font-bold text-[#111827] truncate">
                      Kartu Simpanan Anggota
                    </h2>
                    <p className="text-[11px] text-[#6B7280] mt-0.5 truncate">
                      Total akumulasi simpanan aktif
                    </p>
                  </div>
                  <button
                    onClick={() => onNavigateTab('savings')}
                    className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer shrink-0"
                    title="Rincian Simpanan"
                  >
                    <ArrowUpRight size={15} />
                  </button>
                </div>

                {/* Clean Emerald Smart Member Card */}
                <div
                  onClick={() => onNavigateTab('savings')}
                  className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-[#09A46E] via-[#089664] to-[#31B285] p-4 sm:p-5 text-white shadow-[0_10px_25px_rgba(9,164,110,0.24)] cursor-pointer group transition-transform hover:scale-[1.01] min-w-0"
                >
                  {/* Subtle Security Concentric Circles */}
                  <div className="absolute -right-8 -top-8 w-32 h-32 rounded-full bg-white/10 pointer-events-none" />
                  <div className="absolute -left-6 -bottom-10 w-28 h-28 rounded-full bg-black/5 pointer-events-none" />

                  {/* Header Row: Logo, Brand & Category Pill */}
                  <div className="relative z-10 flex items-center justify-between gap-2 mb-3.5 sm:mb-4">
                    <div className="flex items-center gap-2 sm:gap-2.5 min-w-0">
                      <div className="w-7 h-7 rounded-lg bg-white/95 p-1 shadow-xs flex items-center justify-center shrink-0">
                        <img
                          src="/assets/logo.png"
                          alt="Logo Koperasi"
                          className="w-full h-full object-contain"
                        />
                      </div>
                      <div className="min-w-0">
                        <div className="font-extrabold text-[11px] sm:text-xs tracking-wider uppercase text-white leading-tight truncate">
                          KOPERASI PMI
                        </div>
                        <div className="text-[8.5px] sm:text-[9px] text-white/85 font-mono whitespace-nowrap">
                          e-KTA DIGITAL
                        </div>
                      </div>
                    </div>

                    <div className="flex items-center gap-1.5 shrink-0">
                      <span className="px-2 sm:px-2.5 py-0.5 rounded-full bg-white/20 backdrop-blur-xs text-white text-[8.5px] sm:text-[9px] font-bold tracking-wide uppercase shrink-0 whitespace-nowrap">
                        {memberProfile?.category === 'keluarga_pmi' ? 'Keluarga PMI' : 'Purna PMI'}
                      </span>
                      <svg
                        width="16"
                        height="16"
                        viewBox="0 0 24 24"
                        fill="none"
                        className="text-white/85 shrink-0 hidden sm:block"
                      >
                        <path
                          d="M8.5 14.5A4 4 0 0 1 8.5 9.5M12 17a7.5 7.5 0 0 1 0-10M15.5 19.5a11 11 0 0 1 0-15"
                          stroke="currentColor"
                          strokeWidth="1.8"
                          strokeLinecap="round"
                        />
                      </svg>
                    </div>
                  </div>

                  {/* Balance Section */}
                  <div className="relative z-10 mb-4 sm:mb-5">
                    <div className="text-[10.5px] sm:text-[11px] text-white/85 font-medium mb-1 truncate">
                      Total Akumulasi Simpanan
                    </div>
                    <div className="text-xl sm:text-2xl md:text-[26px] font-extrabold tracking-tight leading-none text-white tabular-nums truncate">
                      Rp {savingsSummary.total.toLocaleString('id-ID')}
                    </div>
                  </div>

                  {/* Footer Row: Member Number & Status */}
                  <div className="relative z-10 flex items-center justify-between text-[10px] sm:text-[11px] font-mono text-white/90 pt-2.5 sm:pt-3 border-t border-white/15 gap-2">
                    <span className="tracking-wider truncate">
                      {memberProfile?.memberNumber || 'PMI-2024-0001'}
                    </span>
                    <span className="flex items-center gap-1.5 text-[9px] sm:text-[9.5px] font-sans font-bold px-2 sm:px-2.5 py-0.5 rounded-full bg-white/20 text-white shrink-0 whitespace-nowrap">
                      <span className="w-1.5 h-1.5 rounded-full bg-emerald-200 animate-pulse" />
                      AKTIF
                    </span>
                  </div>
                </div>
              </div>

              {/* Card 1B: Simpanan Wajib & Pokok Compact Card */}
              <div
                onClick={() => onNavigateTab('savings')}
                className="bg-white rounded-2xl p-4 sm:p-5 border border-[#DCE3DE] shadow-xs flex items-center justify-between gap-3 cursor-pointer hover:border-[#09A46E]/40 transition-all min-w-0"
              >
                <div className="min-w-0">
                  <div className="text-[11px] text-[#6B7280] font-medium truncate">
                    Simpanan Wajib Terkumpul
                  </div>
                  <div className="text-lg sm:text-xl font-extrabold text-[#111827] tracking-tight mt-0.5 sm:mt-1 tabular-nums truncate">
                    +Rp {savingsSummary.wajib.toLocaleString('id-ID')}
                  </div>
                </div>
                <span className="px-2.5 sm:px-3 py-1 rounded-full bg-[#E8F7F1] text-[#09A46E] text-[10px] sm:text-[11px] font-bold border border-[#09A46E]/20 shadow-2xs shrink-0 whitespace-nowrap">
                  +8.5% SHU
                </span>
              </div>
            </div>

            {/* ── Col 2: Pertumbuhan Simpanan Pill Bar Chart (7 cols) ── */}
            <div className="md:col-span-7 bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
              <div className="flex flex-wrap items-center justify-between gap-3 mb-6">
                <div className="flex items-center gap-2.5">
                  <div className="w-9 h-9 rounded-full bg-[#F2F6F4] flex items-center justify-center text-[#111827]">
                    <CreditCard size={16} />
                  </div>
                  <h2 className="text-sm font-bold text-[#111827]">
                    Pertumbuhan Simpanan
                  </h2>
                </div>

                <div className="flex items-center gap-2">
                  <div className="bg-[#F2F6F4] rounded-full p-1 flex items-center">
                    <button
                      type="button"
                      onClick={() => setChartPeriod('monthly')}
                      className={`px-3.5 py-1.5 rounded-full text-[11px] font-semibold transition-all cursor-pointer ${
                        chartPeriod === 'monthly'
                          ? 'bg-[#09A46E] text-white shadow-xs'
                          : 'text-[#6B7280] hover:text-[#111827]'
                      }`}
                    >
                      Bulanan
                    </button>
                    <button
                      type="button"
                      onClick={() => setChartPeriod('annually')}
                      className={`px-3.5 py-1.5 rounded-full text-[11px] font-semibold transition-all cursor-pointer ${
                        chartPeriod === 'annually'
                          ? 'bg-[#09A46E] text-white shadow-xs'
                          : 'text-[#6B7280] hover:text-[#111827]'
                      }`}
                    >
                      Tahunan
                    </button>
                  </div>

                  <button
                    onClick={() => onNavigateTab('savings')}
                    className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer"
                  >
                    <ArrowUpRight size={15} />
                  </button>
                </div>
              </div>

              <div className="relative flex-1 flex items-end pt-8 pb-1 min-h-[235px]">
                <div className="w-9 flex flex-col justify-between h-[195px] text-[10px] font-medium text-[#9CA3AF] pr-2 select-none">
                  <span>5Jt</span>
                  <span>4Jt</span>
                  <span>3Jt</span>
                  <span>2Jt</span>
                  <span>1Jt</span>
                  <span>0</span>
                </div>

                <div className="flex-1 relative h-[195px] flex items-end justify-around gap-2 sm:gap-3 pl-1">
                  <div className="absolute inset-0 flex flex-col justify-between pointer-events-none">
                    {[0, 1, 2, 3, 4, 5].map((line) => (
                      <div
                        key={line}
                        className="w-full border-b border-dashed border-[#E4EDE8]/70"
                      />
                    ))}
                  </div>

                  {barChartData.map((bar) => (
                    <div
                      key={bar.label}
                      className="relative z-10 flex-1 flex flex-col items-center h-full justify-end"
                    >
                      {bar.isPeak && (
                        <div className="absolute -top-8 flex flex-col items-center">
                          <span className="px-2.5 py-0.5 rounded-full bg-[#09A46E] text-white text-[10px] font-bold shadow-sm">
                            {bar.growth}
                          </span>
                        </div>
                      )}

                      <div
                        style={{ height: `${bar.heightPct}%` }}
                        className={`w-full max-w-[44px] rounded-full transition-all duration-500 relative overflow-hidden ${
                          bar.isPeak
                            ? 'bg-[#09A46E] shadow-[0_8px_20px_rgba(9,164,110,0.30)]'
                            : 'bg-[#86BFA7]/80 hover:bg-[#31B285]'
                        }`}
                      >
                        <div
                          className="absolute inset-0 opacity-20"
                          style={{
                            backgroundImage:
                              'repeating-linear-gradient(135deg, rgba(255,255,255,0.5) 0px, rgba(255,255,255,0.5) 2px, transparent 2px, transparent 6px)',
                          }}
                        />
                        {bar.isPeak && (
                          <div className="w-3.5 h-3.5 rounded-full bg-[#09A46E] border-2 border-white mx-auto mt-1.5 shadow-xs" />
                        )}
                      </div>

                      <span
                        className={`text-[10px] font-bold mt-2.5 tracking-wider ${
                          bar.isPeak ? 'text-[#09A46E]' : 'text-[#6B7280]'
                        }`}
                      >
                        {bar.label}
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>

          {/* ── Bottom Wide Card: Riwayat Simpanan Terakhir ── */}
          <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs">
            <div className="flex items-start justify-between mb-5">
              <div>
                <h2 className="text-sm font-bold text-[#111827]">
                  Riwayat Simpanan Terakhir
                </h2>
                <p className="text-[11px] text-[#6B7280] mt-0.5">
                  Catatan transaksi simpanan pokok & wajib Anda
                </p>
              </div>
              <button
                onClick={() => onNavigateTab('savings')}
                className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer"
              >
                <ArrowUpRight size={15} />
              </button>
            </div>

            {/* Desktop Table View */}
            <div className="hidden sm:block overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="text-[11px] font-medium text-[#9CA3AF] border-b border-[#F2F6F4]">
                    <th className="pb-3 font-medium">Jenis Simpanan</th>
                    <th className="pb-3 font-medium">Tanggal</th>
                    <th className="pb-3 font-medium hidden sm:table-cell">No. Bukti</th>
                    <th className="pb-3 font-medium">Status</th>
                    <th className="pb-3 font-medium text-right">Nominal</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F2F6F4] text-xs">
                  {memberSavingsHistory.map((s) => (
                    <tr
                      key={s.id}
                      onClick={() => onNavigateTab('savings')}
                      className="hover:bg-[#F8FBF9] transition-colors cursor-pointer"
                    >
                      <td className="py-3.5 pr-3">
                        <div className="flex items-center gap-3">
                          <div className="w-9 h-9 rounded-full bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center font-extrabold text-xs shrink-0">
                            {s.type === 'POKOK' ? 'SP' : 'SW'}
                          </div>
                          <div>
                            <div className="font-bold text-[#111827]">
                              {s.type === 'POKOK' ? 'Simpanan Pokok' : 'Simpanan Wajib'}
                            </div>
                            <div className="text-[10px] text-[#6B7280]">
                              Oleh: {s.recordedBy}
                            </div>
                          </div>
                        </div>
                      </td>
                      <td className="py-3.5 text-[#374151] font-medium whitespace-nowrap pr-3">
                        {s.transactionDate}
                      </td>
                      <td className="py-3.5 text-[#6B7280] font-mono whitespace-nowrap hidden sm:table-cell pr-3">
                        {s.referenceNumber}
                      </td>
                      <td className="py-3.5 whitespace-nowrap pr-3">
                        <span className="inline-flex items-center gap-1.5 text-[#111827] font-semibold">
                          <span className="w-2 h-2 rounded-full bg-[#09A46E]" />
                          Berhasil
                        </span>
                      </td>
                      <td className="py-3.5 text-right font-bold text-[#111827] whitespace-nowrap">
                        +Rp {s.amount.toLocaleString('id-ID')}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            {/* Mobile Responsive Card List View */}
            <div className="sm:hidden space-y-2.5">
              {memberSavingsHistory.slice(0, 5).map((s) => (
                <div
                  key={s.id}
                  onClick={() => onNavigateTab('savings')}
                  className="p-3.5 rounded-xl border border-[#DCE3DE] bg-[#F8FAF7]/80 flex items-center justify-between gap-3 cursor-pointer active:scale-[0.99] transition-transform"
                >
                  <div className="flex items-center gap-2.5 min-w-0">
                    <div className="w-8 h-8 rounded-full bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center font-extrabold text-xs shrink-0">
                      {s.type === 'POKOK' ? 'SP' : 'SW'}
                    </div>
                    <div className="min-w-0">
                      <div className="font-bold text-xs text-[#111827] truncate">
                        {s.type === 'POKOK' ? 'Simpanan Pokok' : 'Simpanan Wajib'}
                      </div>
                      <div className="text-[10px] text-[#6B7280] truncate">
                        {s.transactionDate} • {s.referenceNumber}
                      </div>
                    </div>
                  </div>
                  <div className="text-right shrink-0">
                    <div className="font-bold font-mono text-xs text-[#09A46E] whitespace-nowrap">
                      +Rp {s.amount.toLocaleString('id-ID')}
                    </div>
                    <span className="text-[9.5px] text-[#6B7280]">
                      Berhasil
                    </span>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>

        {/* ═══ RIGHT 4 COLUMNS ═══ */}
        <div className="xl:col-span-4 flex flex-col gap-5">
          {/* Top Right Card: Limit Pinjaman & Area Wave Chart */}
          <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
            <div className="flex items-start justify-between mb-4">
              <div>
                <h2 className="text-sm font-bold text-[#111827]">
                  Plafon & Aset Pinjaman
                </h2>
                <p className="text-[11px] text-[#6B7280] mt-0.5">
                  Kapasitas modal usaha produktif (2x Simpanan)
                </p>
              </div>
              <button
                onClick={() => onNavigateTab('loans')}
                className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer"
              >
                <ArrowUpRight size={15} />
              </button>
            </div>

            <div className="text-center my-2">
              <div className="text-[11px] text-[#6B7280] font-medium mb-1">
                Sisa Pokok Pinjaman Aktif
              </div>
              <div className="text-2xl sm:text-3xl font-extrabold text-[#111827] tracking-tight">
                Rp{' '}
                {memberActiveLoan
                  ? memberActiveLoan.remainingBalance.toLocaleString('id-ID')
                  : '0'}
              </div>
            </div>

            <div className="relative h-28 w-full my-2 overflow-hidden rounded-2xl">
              <svg
                viewBox="0 0 320 110"
                className="w-full h-full"
                preserveAspectRatio="none"
              >
                <defs>
                  <linearGradient id="memberWaveGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#09A46E" stopOpacity="0.28" />
                    <stop offset="75%" stopColor="#31B285" stopOpacity="0.08" />
                    <stop offset="100%" stopColor="#31B285" stopOpacity="0.0" />
                  </linearGradient>
                </defs>
                <path
                  d="M0,78 C25,65 40,85 65,45 C90,10 110,60 135,68 C160,75 180,22 205,32 C230,42 250,72 275,48 C295,28 310,20 320,15 L320,110 L0,110 Z"
                  fill="url(#memberWaveGrad)"
                />
                <path
                  d="M0,78 C25,65 40,85 65,45 C90,10 110,60 135,68 C160,75 180,22 205,32 C230,42 250,72 275,48 C295,28 310,20 320,15"
                  fill="none"
                  stroke="#09A46E"
                  strokeWidth="2.4"
                  strokeLinecap="round"
                />
              </svg>
            </div>

            <div className="grid grid-cols-2 gap-3 mt-3">
              <button
                onClick={() => setIsDepositModalOpen(true)}
                className="py-2.5 px-4 rounded-xl bg-[#09A46E] hover:bg-[#078559] text-white text-xs font-bold flex items-center justify-center gap-1.5 shadow-sm transition-all cursor-pointer"
              >
                <span>Setor Simpanan</span>
              </button>
              <button
                onClick={() => onNavigateTab('loans')}
                className="py-2.5 px-4 rounded-xl bg-[#F2F6F4] hover:bg-[#E4EDE8] text-[#111827] text-xs font-bold flex items-center justify-center gap-1.5 transition-all cursor-pointer"
              >
                <span>Ajukan Pinjaman</span>
              </button>
            </div>
          </div>

          {/* Bottom Right Card: Cicilan Berikutnya + Kiko Fintech Companion */}
          <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs space-y-5">
            <div>
              <div className="flex items-center gap-3 mb-3">
                <div className="w-9 h-9 rounded-full bg-[#F2F6F4] flex items-center justify-center text-[#111827]">
                  <CreditCard size={16} />
                </div>
                <div>
                  <h2 className="text-sm font-bold text-[#111827]">
                    Jadwal Angsuran Berikutnya
                  </h2>
                  <p className="text-[11px] text-[#6B7280]">
                    {nextInstallment
                      ? `Jatuh tempo: ${nextInstallment.dueDate}`
                      : 'Tidak ada tagihan jatuh tempo'}
                  </p>
                </div>
              </div>

              <div className="flex items-center justify-between mt-4">
                <div className="text-2xl sm:text-[26px] font-extrabold text-[#111827] tracking-tight">
                  {nextInstallment
                    ? `Rp ${nextInstallment.amount.toLocaleString('id-ID')}`
                    : 'Rp 0'}
                </div>
                <span className="px-3 py-1 rounded-full bg-[#E8F7F1] text-[#09A46E] text-[11px] font-bold border border-[#09A46E]/20">
                  Bebas Denda
                </span>
              </div>
            </div>

            <div className="bg-[#F8FAF7] rounded-xl p-4 border border-[#DCE3DE]">
              <div className="flex items-start justify-between mb-3">
                <div>
                  <h3 className="text-xs font-bold text-[#111827]">
                    Status Kelayakan Pembiayaan
                  </h3>
                  <p className="text-[11px] text-[#6B7280] mt-0.5">
                    Ringkasan kolektibilitas & simpanan aktif
                  </p>
                </div>
                <button
                  onClick={() => onNavigateTab('loans')}
                  className="w-7 h-7 rounded-full bg-white hover:bg-[#09A46E] text-[#374151] hover:text-white border border-[#DCE3DE] flex items-center justify-center transition-all cursor-pointer"
                >
                  <ArrowUpRight size={13} />
                </button>
              </div>

              <div className="flex items-center justify-between gap-2 pt-1">
                <div className="flex items-center -space-x-2">
                  <div className="w-9 h-9 rounded-full ring-2 ring-white bg-[#E8F7F1] text-[#09A46E] font-bold text-xs flex items-center justify-center">
                    P
                  </div>
                  <div className="w-9 h-9 rounded-full ring-2 ring-white bg-[#E8F7F1] text-[#09A46E] font-bold text-xs flex items-center justify-center">
                    W
                  </div>
                  <div className="w-9 h-9 rounded-full ring-2 ring-white bg-[#09A46E] text-white font-bold text-[11px] flex items-center justify-center">
                    100%
                  </div>
                </div>
                <div className="text-right">
                  <span className="font-bold text-xs text-[#09A46E] block">
                    {nextInstallment ? 'Aktif Lancar' : 'Kolektibilitas 1'}
                  </span>
                  <span className="text-[10px] text-[#6B7280]">
                    {nextInstallment ? 'Angsuran berjalan' : 'Bebas tunggakan'}
                  </span>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Modal Setor Simpanan Wajib */}
      <Modal
        isOpen={isDepositModalOpen}
        onClose={() => setIsDepositModalOpen(false)}
        title="Setor Simpanan Wajib"
        subtitle={`Nominal wajib Rp${COOPERATIVE_RULES.MONTHLY_SAVINGS.toLocaleString('id-ID')} per bulan`}
      >
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-semibold text-[#111827] mb-1.5">
              Pilih Jumlah Bulan Setoran:
            </label>
            <div className="grid grid-cols-4 gap-2">
              {[1, 3, 6, 12].map((m) => (
                <button
                  key={m}
                  type="button"
                  onClick={() => setDepositMonths(m)}
                  className={`py-2 px-3 rounded-xl text-xs font-medium border cursor-pointer transition-all ${
                    depositMonths === m
                      ? 'border-[#09A46E] bg-[#E8F7F1] text-[#09A46E] font-bold shadow-xs'
                      : 'border-[#E4EDE8] text-[#6B7280] hover:bg-stone-50'
                  }`}
                >
                  {m} Bulan
                </button>
              ))}
            </div>
          </div>

          <div className="p-4 rounded-xl bg-[#F8FBF9] border border-[#E4EDE8] space-y-1.5 text-xs">
            <div className="flex justify-between text-[#6B7280]">
              <span>Tarif per bulan:</span>
              <span className="font-mono tabular-nums">
                Rp{COOPERATIVE_RULES.MONTHLY_SAVINGS.toLocaleString('id-ID')}
              </span>
            </div>
            <div className="flex justify-between text-[#6B7280]">
              <span>Periode dibayar:</span>
              <span>{depositMonths} Bulan</span>
            </div>
            <div className="border-t border-[#E4EDE8] pt-2 flex justify-between font-bold text-sm text-[#111827]">
              <span>Total Setoran:</span>
              <span className="text-[#09A46E] font-mono tabular-nums">
                Rp{(depositMonths * COOPERATIVE_RULES.MONTHLY_SAVINGS).toLocaleString('id-ID')}
              </span>
            </div>
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <Button
              variant="secondary"
              size="sm"
              onClick={() => setIsDepositModalOpen(false)}
            >
              Batal
            </Button>
            <Button
              variant="primary"
              size="sm"
              onClick={() => {
                depositSimpananWajib(
                  memberId,
                  depositMonths * COOPERATIVE_RULES.MONTHLY_SAVINGS
                )
                setIsDepositModalOpen(false)
              }}
            >
              Konfirmasi Pembayaran
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  )
}
export default MemberDashboard
