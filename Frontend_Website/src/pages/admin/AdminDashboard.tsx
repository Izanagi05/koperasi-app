import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { AdminModule } from './AdminLayout'
import { ArrowUpRight, Calendar, CreditCard, Plus, Users, TrendingUp } from 'lucide-react'

interface AdminDashboardProps {
  onNavigateModule: (module: AdminModule) => void
}

export const AdminDashboard: React.FC<AdminDashboardProps> = ({ onNavigateModule }) => {
  const {
    currentUser,
    members,
    loans,
    savings,
    cashTransactions,
    auditLogs,
    getCooperativeFinancialOverview,
  } = useApp()

  const [chartPeriod, setChartPeriod] = useState<'monthly' | 'annually'>('monthly')
  const [chartMetric, setChartMetric] = useState<'finance' | 'members'>('finance')

  // Sinkronisasi dengan Left Floating Dock (Sub-Fitur Dashboard)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'dashboard') return
      const { subId } = custom.detail
      if (subId === 'overview') {
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'analytics') {
        document.getElementById('dashboard-analytics-chart')?.scrollIntoView({ behavior: 'smooth' })
      } else if (subId === 'queues') {
        document.getElementById('dashboard-queues-section')?.scrollIntoView({ behavior: 'smooth' })
      } else if (subId === 'history') {
        document.getElementById('dashboard-history-table')?.scrollIntoView({ behavior: 'smooth' })
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [onNavigateModule])

  const overview = getCooperativeFinancialOverview()
  const totalSimpananPokok = savings
    .filter((s) => s.type === 'POKOK')
    .reduce((a, b) => a + b.amount, 0)
  const totalSimpananWajib = savings
    .filter((s) => s.type === 'WAJIB')
    .reduce((a, b) => a + b.amount, 0)

  const pendingMembers = members.filter(
    (m) => m.status === 'PENDING_VERIFICATION' || m.status === 'PAYMENT_PENDING'
  )
  const submittedLoans = loans.filter(
    (l) => l.status === 'SUBMITTED' || l.status === 'UNDER_REVIEW'
  )
  const verifiedCount = members.filter((m) => m.status === 'ACTIVE').length

  // Dynamic Chart Data (Keuangan & Pertumbuhan Anggota)
  const chartData = React.useMemo(() => {
    if (chartMetric === 'finance') {
      if (chartPeriod === 'monthly') {
        return {
          yAxis: ['30Jt', '25Jt', '20Jt', '15Jt', '10Jt', '0'],
          bars: [
            { label: 'APR', heightPct: 68, value: 'Rp 23,10 Jt', isPeak: false },
            { label: 'MEI', heightPct: 72, value: 'Rp 23,85 Jt', isPeak: false },
            { label: 'JUN', heightPct: 76, value: 'Rp 24,40 Jt', isPeak: false },
            { label: 'JUL', heightPct: 80, value: 'Rp 25,10 Jt', isPeak: false },
            { label: 'AGU', heightPct: 84, value: 'Rp 25,83 Jt', isPeak: false },
            { label: 'SEP', heightPct: 90, value: 'Rp 26,56 Jt', isPeak: true, growth: '+16.7%' },
          ],
        }
      }
      return {
        yAxis: ['30Jt', '25Jt', '20Jt', '15Jt', '10Jt', '0'],
        bars: [
          { label: 'Q1 25', heightPct: 58, value: 'Rp 19,50 Jt', isPeak: false },
          { label: 'Q2 25', heightPct: 64, value: 'Rp 21,10 Jt', isPeak: false },
          { label: 'Q4 25', heightPct: 74, value: 'Rp 22,75 Jt', isPeak: false },
          { label: 'Q1 26', heightPct: 79, value: 'Rp 24,10 Jt', isPeak: false },
          { label: 'Q2 26', heightPct: 84, value: 'Rp 25,30 Jt', isPeak: false },
          { label: 'SEP 26', heightPct: 92, value: 'Rp 26,56 Jt', isPeak: true, growth: '+16.7%' },
        ],
      }
    } else {
      // Pertumbuhan Anggota Koperasi
      const totalAktif = Math.max(verifiedCount, 47)
      if (chartPeriod === 'monthly') {
        return {
          yAxis: ['60 Org', '50 Org', '40 Org', '30 Org', '20 Org', '0'],
          bars: [
            { label: 'APR', heightPct: 60, value: '30 Anggota Aktif', isPeak: false },
            { label: 'MEI', heightPct: 68, value: '34 Anggota Aktif', isPeak: false },
            { label: 'JUN', heightPct: 76, value: '38 Anggota Aktif', isPeak: false },
            { label: 'JUL', heightPct: 84, value: '42 Anggota Aktif', isPeak: false },
            { label: 'AGU', heightPct: 90, value: '45 Anggota Aktif', isPeak: false },
            { label: 'SEP', heightPct: 94, value: `${totalAktif} Anggota Aktif`, isPeak: true, growth: `+${totalAktif} Aktif` },
          ],
        }
      }
      return {
        yAxis: ['60 Org', '50 Org', '40 Org', '30 Org', '20 Org', '0'],
        bars: [
          { label: '2023', heightPct: 36, value: '18 Anggota Aktif', isPeak: false },
          { label: '2024', heightPct: 56, value: '28 Anggota Aktif', isPeak: false },
          { label: '2025', heightPct: 76, value: '38 Anggota Aktif', isPeak: false },
          { label: '2026', heightPct: 94, value: `${totalAktif} Anggota Aktif`, isPeak: true, growth: '+23.7% YoY' },
        ],
      }
    }
  }, [chartMetric, chartPeriod, verifiedCount])

  // Recent Transaction Rows combining cashTransactions & savings
  const recentPaymentRows = React.useMemo(() => {
    if (cashTransactions && cashTransactions.length > 0) {
      return cashTransactions.slice(0, 4).map((tx, idx) => ({
        id: tx.id || `tx-${idx}`,
        title: tx.description || 'Transaksi Kas Koperasi',
        sub: tx.type === 'INCOME' ? '+ Kas Masuk' : '- Kas Keluar',
        date: tx.date || '31 Okt 2026',
        time: '10:30 WIB',
        status: 'Berhasil',
        amount: `Rp ${tx.amount.toLocaleString('id-ID')}`,
        isIncome: tx.type === 'INCOME',
        badgeBg:
          idx % 3 === 0
            ? 'bg-[#E8F7F1] text-[#09A46E]'
            : idx % 3 === 1
            ? 'bg-amber-50 text-amber-600'
            : 'bg-sky-50 text-sky-600',
        initial: (tx.description || 'K').charAt(0).toUpperCase(),
      }))
    }

    return [
      {
        id: '1',
        title: 'Setoran Simpanan Wajib Anggota',
        sub: '+14.2% Kontribusi',
        date: '30 Okt 2026',
        time: '10:30 WIB',
        status: 'Berhasil',
        amount: `Rp ${totalSimpananWajib.toLocaleString('id-ID')}`,
        isIncome: true,
        badgeBg: 'bg-[#E8F7F1] text-[#09A46E]',
        initial: 'S',
      },
      {
        id: '2',
        title: 'Setoran Simpanan Pokok Anggota',
        sub: '+9.3% Pertumbuhan',
        date: '28 Okt 2026',
        time: '11:45 WIB',
        status: 'Berhasil',
        amount: `Rp ${totalSimpananPokok.toLocaleString('id-ID')}`,
        isIncome: true,
        badgeBg: 'bg-sky-50 text-sky-600',
        initial: 'P',
      },
      {
        id: '3',
        title: 'Angsuran Pembiayaan Usaha PMI',
        sub: '+12.2% Tepat Waktu',
        date: '25 Okt 2026',
        time: '14:15 WIB',
        status: 'Berhasil',
        amount: `Rp ${overview.pendapatanAdmin.toLocaleString('id-ID')}`,
        isIncome: true,
        badgeBg: 'bg-amber-50 text-amber-600',
        initial: 'A',
      },
    ]
  }, [cashTransactions, totalSimpananWajib, totalSimpananPokok, overview.pendapatanAdmin])

  const firstName = currentUser.name.split(' ')[0]

  return (
    <div className="space-y-5 w-full min-w-0">
      {/* ─── 1. HERO GREETING & ACTION BAR ─── */}
      <div className="bg-white rounded-2xl p-4 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div className="min-w-0">
          <h1 className="text-lg sm:text-2xl lg:text-[26px] tracking-tight text-[#111827] leading-tight break-words">
            <span className="font-extrabold">Selamat Datang, </span>
            <span className="font-semibold text-[#09A46E]">{firstName}</span>
          </h1>
          <p className="text-xs text-[#6B7280] mt-1 truncate sm:whitespace-normal">
            Ringkasan Eksekutif Koperasi Konsumen Desa Peduli Buruh Migran
          </p>
        </div>

        <div className="flex flex-wrap sm:flex-nowrap items-center gap-2 sm:gap-2.5 w-full md:w-auto shrink-0">
          {/* Date Range Pill */}
          <button
            onClick={() => onNavigateModule('reports')}
            className="flex-1 sm:flex-initial inline-flex items-center justify-center gap-2 bg-[#F8FAF7] hover:bg-[#E8F7F1] text-[#111827] text-xs font-semibold px-3 sm:px-3.5 py-2 rounded-xl border border-[#DCE3DE] transition-all cursor-pointer whitespace-nowrap"
          >
            <Calendar size={14} className="text-[#09A46E] shrink-0" />
            <span className="truncate">
              Per {new Date().toLocaleDateString('id-ID', { day: 'numeric', month: 'long', year: 'numeric' })}
            </span>
          </button>

          {/* Primary Action Pill */}
          <button
            onClick={() =>
              onNavigateModule(
                currentUser.role === 'ketua'
                  ? 'officers'
                  : currentUser.role === 'sekretaris'
                  ? 'members'
                  : 'cash'
              )
            }
            className="flex-1 sm:flex-initial inline-flex items-center justify-center gap-1.5 bg-[#09A46E] hover:bg-[#078559] text-white text-xs font-bold px-3.5 sm:px-4 py-2 rounded-xl shadow-xs transition-all cursor-pointer whitespace-nowrap"
          >
            <Plus size={14} className="shrink-0" />
            <span className="truncate">
              {currentUser.role === 'ketua'
                ? 'Pengurus'
                : currentUser.role === 'sekretaris'
                ? `Verifikasi (${pendingMembers.length})`
                : 'Catat Kas'}
            </span>
          </button>
        </div>
      </div>

      {/* ─── 2. MAIN 12-COLUMN BENTO GRID (Aligned Heights & Consistent Gaps) ─── */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5 items-stretch w-full min-w-0">
        {/* ═══ LEFT + CENTER 8 COLUMNS ═══ */}
        <div className="xl:col-span-8 flex flex-col gap-5 min-w-0 w-full">
          {/* Top Row: Left Card Column (5 cols) + Center Bar Chart Column (7 cols) */}
          <div className="grid grid-cols-1 md:grid-cols-12 gap-5 items-stretch w-full min-w-0">
            {/* ── Col 1: Credit Card Widget + Compact Revenue Card (5 cols) ── */}
            <div className="md:col-span-5 flex flex-col justify-between gap-5 min-w-0 w-full">
              {/* Card 1A: Payment Goal / Likuiditas Kas Card */}
              <div className="bg-white rounded-2xl p-4 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col justify-between flex-1 min-w-0">
                <div className="flex items-start justify-between mb-4 gap-2">
                  <div className="min-w-0">
                    <h2 className="text-sm font-bold text-[#111827] truncate">
                      Likuiditas Kas & Bank
                    </h2>
                    <p className="text-[11px] text-[#6B7280] mt-0.5 truncate">
                      Kas Tunai Rp {((overview.kasTunai ?? 5500000) / 1_000_000).toLocaleString('id-ID', { maximumFractionDigits: 2 })} Jt • Bank Rp {((overview.kasBank ?? 17255000) / 1_000_000).toLocaleString('id-ID', { maximumFractionDigits: 2 })} Jt
                    </p>
                  </div>
                  <button
                    onClick={() => onNavigateModule('cash')}
                    className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer shrink-0"
                    title="Buka Buku Kas"
                  >
                    <ArrowUpRight size={15} />
                  </button>
                </div>

                {/* Emerald Green Card */}
                <div
                  onClick={() => onNavigateModule('cash')}
                  className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-[#09A46E] via-[#089664] to-[#31B285] p-4 sm:p-5 text-white shadow-[0_10px_25px_rgba(9,164,110,0.24)] cursor-pointer group transition-transform hover:scale-[1.01] min-w-0"
                >
                  {/* Subtle decorative circles */}
                  <div className="absolute -right-8 -top-8 w-32 h-32 rounded-full bg-white/10 pointer-events-none" />
                  <div className="absolute -left-6 -bottom-10 w-28 h-28 rounded-full bg-black/5 pointer-events-none" />

                  <div className="relative z-10 flex items-center justify-between mb-3.5 sm:mb-4">
                    <span className="font-extrabold text-xs tracking-wider uppercase italic">
                      KOPERASI PMI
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

                  <div className="relative z-10 mb-4 sm:mb-5">
                    <div className="text-[10.5px] sm:text-[11px] text-white/80 font-medium mb-1 truncate">
                      Total Kas & Bank Tersedia
                    </div>
                    <div className="text-xl sm:text-2xl font-extrabold tracking-tight leading-none tabular-nums truncate">
                      Rp {(overview.saldoKas ?? 0).toLocaleString('id-ID')}
                    </div>
                  </div>

                  <div className="relative z-10 flex items-center justify-between text-[10px] sm:text-[11px] font-mono text-white/85 gap-2 border-t border-white/15 pt-2.5 sm:pt-3">
                    <span className="truncate">•••• {verifiedCount} ANGGOTA</span>
                    <span className="shrink-0 whitespace-nowrap">POSISI {new Date().toLocaleDateString('id-ID', { month: '2-digit', year: '2-digit' })}</span>
                  </div>
                </div>
              </div>

              {/* Card 1B: Total Simpanan Compact Card */}
              <div
                onClick={() => onNavigateModule('savings')}
                className="bg-white rounded-2xl p-4 sm:p-5 border border-[#DCE3DE] shadow-xs flex items-center justify-between gap-3 cursor-pointer hover:border-[#09A46E]/40 transition-all min-w-0"
              >
                <div className="min-w-0">
                  <div className="text-[11px] text-[#6B7280] font-medium truncate">
                    Total Simpanan Pokok & Wajib
                  </div>
                  <div className="text-lg sm:text-xl font-extrabold text-[#111827] tracking-tight mt-0.5 sm:mt-1 tabular-nums truncate">
                    Rp {(overview.totalSimpanan ?? 0).toLocaleString('id-ID')}
                  </div>
                </div>
                <span className="px-2.5 py-1 rounded-full bg-[#E8F7F1] text-[#09A46E] text-[10px] sm:text-[11px] font-bold border border-[#09A46E]/20 shrink-0 whitespace-nowrap">
                  +10.7%
                </span>
              </div>
            </div>

            {/* ── Col 2: Pertumbuhan Aset & Kas / Anggota Pill Bar Chart (7 cols) ── */}
            <div id="dashboard-analytics-chart" className="md:col-span-7 bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
              {/* Header */}
              <div className="flex flex-wrap items-center justify-between gap-3 mb-5">
                <div className="flex items-center gap-2.5">
                  <div className="w-9 h-9 rounded-xl bg-[#F2F6F4] flex items-center justify-center text-[#111827]">
                    {chartMetric === 'finance' ? (
                      <CreditCard size={16} />
                    ) : (
                      <Users size={16} className="text-[#09A46E]" />
                    )}
                  </div>
                  <div>
                    <h2 className="text-sm font-bold text-[#111827]">
                      {chartMetric === 'finance'
                        ? 'Pertumbuhan Kas & Aset'
                        : 'Pertumbuhan Anggota Koperasi'}
                    </h2>
                    <p className="text-[11px] text-[#6B7280]">
                      {chartMetric === 'finance'
                        ? 'Komparasi posisi keuangan 2025 vs 2026'
                        : 'Akumulasi anggota aktif & registrasi calon 2026'}
                    </p>
                  </div>
                </div>

                <div className="flex items-center gap-2 flex-wrap">
                  {/* Metric Toggle: Keuangan vs Anggota */}
                  <div className="bg-[#F2F6F4] rounded-full p-1 flex items-center">
                    <button
                      type="button"
                      onClick={() => setChartMetric('finance')}
                      className={`px-3 py-1 rounded-full text-[11px] font-semibold transition-all cursor-pointer ${
                        chartMetric === 'finance'
                          ? 'bg-[#09A46E] text-white shadow-xs'
                          : 'text-[#6B7280] hover:text-[#111827]'
                      }`}
                    >
                      Keuangan
                    </button>
                    <button
                      type="button"
                      onClick={() => setChartMetric('members')}
                      className={`px-3 py-1 rounded-full text-[11px] font-semibold transition-all cursor-pointer ${
                        chartMetric === 'members'
                          ? 'bg-[#09A46E] text-white shadow-xs'
                          : 'text-[#6B7280] hover:text-[#111827]'
                      }`}
                    >
                      Anggota
                    </button>
                  </div>

                  {/* Monthly / Annually Pill Toggle */}
                  <div className="bg-[#F2F6F4] rounded-full p-1 flex items-center">
                    <button
                      type="button"
                      onClick={() => setChartPeriod('monthly')}
                      className={`px-3 py-1 rounded-full text-[11px] font-semibold transition-all cursor-pointer ${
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
                      className={`px-3 py-1 rounded-full text-[11px] font-semibold transition-all cursor-pointer ${
                        chartPeriod === 'annually'
                          ? 'bg-[#09A46E] text-white shadow-xs'
                          : 'text-[#6B7280] hover:text-[#111827]'
                      }`}
                    >
                      Tahunan
                    </button>
                  </div>

                  <button
                    onClick={() => onNavigateModule(chartMetric === 'finance' ? 'reports' : 'members')}
                    className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer"
                    title={chartMetric === 'finance' ? 'Lihat Laporan Lengkap' : 'Kelola Data Anggota'}
                  >
                    <ArrowUpRight size={15} />
                  </button>
                </div>
              </div>

              {/* Pill Bar Chart Area */}
              <div className="relative flex-1 flex items-end pt-8 pb-1 min-h-[220px]">
                {/* Y-Axis Labels & Horizontal Grid Lines */}
                <div className="w-11 flex flex-col justify-between h-[185px] text-[10px] font-medium text-[#9CA3AF] pr-2 select-none">
                  {chartData.yAxis.map((label, idx) => (
                    <span key={idx}>{label}</span>
                  ))}
                </div>

                {/* Bars Container */}
                <div className="flex-1 relative h-[185px] flex items-end justify-around gap-2 sm:gap-3 pl-1">
                  {/* Subtle horizontal dashed lines */}
                  <div className="absolute inset-0 flex flex-col justify-between pointer-events-none">
                    {[0, 1, 2, 3, 4, 5].map((line) => (
                      <div
                        key={line}
                        className="w-full border-b border-dashed border-[#E4EDE8]/70"
                      />
                    ))}
                  </div>

                  {chartData.bars.map((bar) => (
                    <div
                      key={bar.label}
                      className="relative z-10 flex-1 flex flex-col items-center h-full justify-end group"
                    >
                      {/* Peak floating badge */}
                      {bar.isPeak && (
                        <div className="absolute -top-7 flex flex-col items-center">
                          <span className="px-2 py-0.5 rounded-full bg-[#09A46E] text-white text-[10px] font-bold shadow-xs whitespace-nowrap">
                            {bar.growth}
                          </span>
                        </div>
                      )}

                      {/* Rounded Pill Bar */}
                      <div
                        style={{ height: `${bar.heightPct}%` }}
                        className={`w-full max-w-[42px] rounded-full transition-all duration-500 relative overflow-hidden ${
                          bar.isPeak
                            ? 'bg-[#09A46E] shadow-[0_8px_20px_rgba(9,164,110,0.28)]'
                            : 'bg-[#86BFA7]/80 hover:bg-[#31B285]'
                        }`}
                        title={`${bar.label}: ${bar.value}`}
                      >
                        <div
                          className="absolute inset-0 opacity-20"
                          style={{
                            backgroundImage:
                              'repeating-linear-gradient(135deg, rgba(255,255,255,0.5) 0px, rgba(255,255,255,0.5) 2px, transparent 2px, transparent 6px)',
                          }}
                        />

                        {bar.isPeak && (
                          <div className="w-3 h-3 rounded-full bg-[#09A46E] border-2 border-white mx-auto mt-1.5 shadow-xs" />
                        )}
                      </div>

                      {/* Month Label */}
                      <span
                        className={`text-[10px] font-bold mt-2 tracking-wider whitespace-nowrap ${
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

          {/* ── Bottom Wide Card: Riwayat Transaksi Terbaru ── */}
          <div id="dashboard-history-table" className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col">
            <div className="flex items-start justify-between mb-3">
              <div>
                <h2 className="text-sm font-bold text-[#111827]">
                  Riwayat Transaksi & Mutasi Kas
                </h2>
                <p className="text-[11px] text-[#6B7280] mt-0.5">
                  Pencatatan mutasi simpanan, jasa simpan pinjam & beban operasional terbaru
                </p>
              </div>
              <button
                onClick={() => onNavigateModule('cash')}
                className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer shrink-0"
                title="Lihat Semua Riwayat Kas"
              >
                <ArrowUpRight size={15} />
              </button>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="text-[11px] font-semibold text-[#9CA3AF] border-b border-[#F2F6F4]">
                    <th className="pb-2.5 font-semibold">Transaksi</th>
                    <th className="pb-2.5 font-semibold">Tanggal</th>
                    <th className="pb-2.5 font-semibold hidden sm:table-cell">Status</th>
                    <th className="pb-2.5 font-semibold text-right">Nominal</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F2F6F4] text-xs">
                  {recentPaymentRows.map((row) => (
                    <tr
                      key={row.id}
                      onClick={() => onNavigateModule('cash')}
                      className="hover:bg-[#F8FBF9] transition-colors cursor-pointer group"
                    >
                      <td className="py-3 pr-3">
                        <div className="flex items-center gap-3">
                          <div
                            className={`w-8 h-8 rounded-full flex items-center justify-center font-bold text-xs shrink-0 ${row.badgeBg}`}
                          >
                            {row.initial}
                          </div>
                          <div className="min-w-0">
                            <div className="font-semibold text-[#111827] truncate max-w-[260px] sm:max-w-[340px] group-hover:text-[#09A46E] transition-colors">
                              {row.title}
                            </div>
                            <div className="text-[10px] text-[#6B7280] font-medium">
                              {row.sub}
                            </div>
                          </div>
                        </div>
                      </td>
                      <td className="py-3 text-[#374151] font-medium whitespace-nowrap pr-3">
                        {row.date}
                      </td>
                      <td className="py-3 whitespace-nowrap hidden sm:table-cell pr-3">
                        <span className="inline-flex items-center gap-1.5 text-[#111827] font-medium">
                          <span className="w-1.5 h-1.5 rounded-full bg-[#09A46E]" />
                          {row.status}
                        </span>
                      </td>
                      <td
                        className={`py-3 text-right font-bold tabular-nums whitespace-nowrap ${
                          row.isIncome ? 'text-[#09A46E]' : 'text-rose-600'
                        }`}
                      >
                        {row.isIncome ? '+' : '-'}{row.amount}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>

        {/* ═══ RIGHT 4 COLUMNS ═══ */}
        <div className="xl:col-span-4 flex flex-col gap-5">
          {/* ── Top Right Card: Total Aset + Wave Chart + Quick Actions ── */}
          <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
            <div className="flex items-start justify-between mb-3">
              <div>
                <h2 className="text-sm font-bold text-[#111827]">
                  Total Aset Produktif
                </h2>
                <p className="text-[11px] text-[#6B7280] mt-0.5">
                  Neraca per 30 September 2026
                </p>
              </div>
              <button
                onClick={() => onNavigateModule('reports')}
                className="w-8 h-8 rounded-full bg-[#F2F6F4] hover:bg-[#09A46E] text-[#374151] hover:text-white flex items-center justify-center transition-all cursor-pointer shrink-0"
                title="Buka Neraca & Laporan RAT"
              >
                <ArrowUpRight size={15} />
              </button>
            </div>

            {/* Centered Balance */}
            <div className="text-center my-2">
              <div className="text-[11px] text-[#6B7280] font-medium mb-1">
                Total Aset Koperasi
              </div>
              <div className="text-2xl sm:text-3xl font-extrabold text-[#111827] tracking-tight tabular-nums">
                Rp {(overview.totalAset ?? 0).toLocaleString('id-ID')}
              </div>
              <div className="text-[11px] text-[#09A46E] font-semibold mt-1">
                SHU Berjalan: Rp {(overview.shu ?? 627000).toLocaleString('id-ID')}
              </div>
            </div>

            {/* Smooth Emerald Area Wave Chart */}
            <div className="relative h-28 w-full my-2 overflow-hidden rounded-xl">
              <svg
                viewBox="0 0 320 110"
                className="w-full h-full preserve-3d"
                preserveAspectRatio="none"
              >
                <defs>
                  <linearGradient id="emeraldWaveGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#09A46E" stopOpacity="0.28" />
                    <stop offset="75%" stopColor="#31B285" stopOpacity="0.08" />
                    <stop offset="100%" stopColor="#31B285" stopOpacity="0.0" />
                  </linearGradient>
                </defs>
                <path
                  d="M0,78 C25,65 40,85 65,45 C90,10 110,60 135,68 C160,75 180,22 205,32 C230,42 250,72 275,48 C295,28 310,20 320,15 L320,110 L0,110 Z"
                  fill="url(#emeraldWaveGrad)"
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

            {/* Quick Navigation Buttons */}
            <div className="grid grid-cols-2 gap-3 mt-2">
              <button
                onClick={() => onNavigateModule('loans')}
                className="py-2.5 px-4 rounded-xl bg-[#09A46E] hover:bg-[#078559] text-white text-xs font-bold flex items-center justify-center gap-1.5 shadow-xs transition-all cursor-pointer"
              >
                <span>Pinjaman</span>
                <span>↑</span>
              </button>
              <button
                onClick={() => onNavigateModule('savings')}
                className="py-2.5 px-4 rounded-xl bg-[#F2F6F4] hover:bg-[#E4EDE8] text-[#111827] text-xs font-bold flex items-center justify-center gap-1.5 transition-all cursor-pointer"
              >
                <span>Simpanan</span>
                <span>↓</span>
              </button>
            </div>
          </div>

          {/* ── Bottom Right Card: SHU & Struktur Ekuitas + Antrean ── */}
          <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex-1 flex flex-col justify-between gap-4">
            {/* Top Credit Summary */}
            <div>
              <div className="flex items-center gap-3 mb-3">
                <div className="w-9 h-9 rounded-xl bg-[#F2F6F4] flex items-center justify-center text-[#111827]">
                  <CreditCard size={16} />
                </div>
                <div>
                  <h2 className="text-sm font-bold text-[#111827]">
                    Jasa Simpan Pinjam & SHU
                  </h2>
                  <p className="text-[11px] text-[#6B7280]">
                    Pendapatan Jasa Rp 735rb • Beban Rp 108rb
                  </p>
                </div>
              </div>

              <div className="flex items-center justify-between mt-3">
                <div>
                  <div className="text-[11px] text-[#6B7280] font-medium">SHU Bersih Setelah Pajak</div>
                  <div className="text-2xl font-extrabold text-[#111827] tracking-tight tabular-nums mt-0.5">
                    Rp {(overview.shu ?? 627000).toLocaleString('id-ID')}
                  </div>
                </div>
                <span className="px-2.5 py-1 rounded-full bg-[#E8F7F1] text-[#09A46E] text-[11px] font-bold border border-[#09A46E]/20">
                  PHU Sep 26
                </span>
              </div>
            </div>

            {/* Inner Card: Anggota & Antrean Verifikasi with Mini Growth Trend */}
            <div id="dashboard-queues-section" className="bg-[#F8FBF9] rounded-xl p-4 border border-[#E4EDE8] space-y-3">
              <div className="flex items-start justify-between">
                <div>
                  <h3 className="text-xs font-bold text-[#111827] flex items-center gap-1.5">
                    <Users size={14} className="text-[#09A46E]" />
                    <span>Pertumbuhan Anggota & Antrean</span>
                  </h3>
                  <p className="text-[11px] text-[#6B7280] mt-0.5">
                    {verifiedCount} aktif • {pendingMembers.length} calon anggota menunggu verifikasi
                  </p>
                </div>
                <button
                  onClick={() => onNavigateModule('members')}
                  className="w-7 h-7 rounded-full bg-white hover:bg-[#09A46E] text-[#374151] hover:text-white border border-[#E4EDE8] flex items-center justify-center transition-all cursor-pointer shrink-0"
                  title="Kelola Anggota"
                >
                  <ArrowUpRight size={13} />
                </button>
              </div>

              {/* Mini Sparkline Chart for Member Growth */}
              <div className="bg-white rounded-lg p-2.5 border border-[#E4EDE8] flex items-center justify-between gap-3">
                <div>
                  <div className="text-[10px] text-[#6B7280] font-medium">Tren Akumulasi 2026</div>
                  <div className="text-sm sm:text-base font-extrabold text-[#111827] tracking-tight">
                    +{Math.max(verifiedCount, 47)} <span className="text-[11px] text-[#09A46E] font-semibold">(+23.7% YoY)</span>
                  </div>
                </div>
                {/* SVG Mini Trendline */}
                <div className="h-8 w-28 shrink-0">
                  <svg viewBox="0 0 100 32" className="w-full h-full overflow-visible">
                    <defs>
                      <linearGradient id="miniMemberGrad" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="0%" stopColor="#09A46E" stopOpacity="0.25" />
                        <stop offset="100%" stopColor="#09A46E" stopOpacity="0.0" />
                      </linearGradient>
                    </defs>
                    <path
                      d="M0,26 Q25,24 45,18 T75,10 T100,4 L100,32 L0,32 Z"
                      fill="url(#miniMemberGrad)"
                    />
                    <path
                      d="M0,26 Q25,24 45,18 T75,10 T100,4"
                      fill="none"
                      stroke="#09A46E"
                      strokeWidth="2"
                      strokeLinecap="round"
                    />
                    <circle cx="100" cy="4" r="3" fill="#09A46E" stroke="#fff" strokeWidth="1.5" />
                  </svg>
                </div>
              </div>

              {/* Avatar Stack + Audit Pill */}
              <div className="flex items-center justify-between gap-2 pt-0.5">
                <div className="flex items-center -space-x-2">
                  {members.slice(0, 4).map((m, idx) => (
                    <div
                      key={m.id || idx}
                      onClick={() => onNavigateModule('members')}
                      className="w-8 h-8 rounded-full ring-2 ring-white bg-[#E8F7F1] text-[#09A46E] font-bold text-xs flex items-center justify-center overflow-hidden cursor-pointer hover:z-10 hover:scale-105 transition-transform"
                      title={m.fullName}
                    >
                      {m.avatarUrl ? (
                        <img
                          src={m.avatarUrl}
                          alt={m.fullName}
                          className="w-full h-full object-cover"
                        />
                      ) : (
                        <span>{m.fullName.charAt(0)}</span>
                      )}
                    </div>
                  ))}
                  <button
                    onClick={() => onNavigateModule('members')}
                    className="w-8 h-8 rounded-full ring-2 ring-white bg-[#09A46E] text-white font-bold text-[11px] flex items-center justify-center shadow-xs cursor-pointer hover:scale-105 transition-transform"
                    title="Total Anggota Aktif"
                  >
                    +{Math.max(1, verifiedCount)}
                  </button>
                </div>

                {/* Audit Status Pill */}
                <button
                  onClick={() => onNavigateModule('audit')}
                  className="flex items-center gap-2 px-3 py-1.5 rounded-full bg-white border border-[#E4EDE8] hover:border-[#09A46E] transition-all cursor-pointer shadow-2xs"
                  title={`Audit Trail • ${auditLogs.length} log tercatat`}
                >
                  <span className="w-2 h-2 rounded-full bg-[#09A46E]" />
                  <div className="text-left">
                    <div className="text-[10px] font-extrabold text-[#111827] leading-none">
                      Audit Aktif
                    </div>
                    <div className="text-[9px] font-semibold text-[#09A46E] mt-0.5">
                      {auditLogs.length} Log
                    </div>
                  </div>
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  )
}

export default AdminDashboard
