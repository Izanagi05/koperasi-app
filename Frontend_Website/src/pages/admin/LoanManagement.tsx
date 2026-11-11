import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Modal } from '../../components/ui/Modal'
import { EmptyState } from '../../components/ui/EmptyState'
import {
  IconLoans,
  IconSearch,
  IconShield,
  IconCheck,
  IconDollar,
} from '../../components/ui/Icons'
import {
  ChevronLeft,
  ChevronRight,
  ChevronsLeft,
  ChevronsRight,
  X,
  Eye,
  Clock,
} from 'lucide-react'
import { Loan } from '../../types'

export const LoanManagement: React.FC = () => {
  const {
    currentUser,
    loans,
    verifyLoanByBendahara,
    approveLoanByKetua,
    disburseLoanWithSource,
    extendLoan,
    getCooperativeFinancialOverview,
  } = useApp()

  const financialOverview = getCooperativeFinancialOverview()

  const [selectedLoan, setSelectedLoan] = useState<Loan | null>(null)
  const [isDetailOpen, setIsDetailOpen] = useState(false)
  const [activeTab, setActiveTab] = useState<'pending' | 'active' | 'completed'>('active')
  const [searchQuery, setSearchQuery] = useState('')

  // Pagination states
  const [currentPage, setCurrentPage] = useState<number>(1)
  const [pageSize, setPageSize] = useState<number>(10)
  const [jumpPageInput, setJumpPageInput] = useState<string>('')
  const tableTopRef = React.useRef<HTMLDivElement>(null)

  // Modal Verifikasi Bendahara
  const [verifyModalLoan, setVerifyModalLoan] = useState<Loan | null>(null)
  const [bendaharaNotes, setBendaharaNotes] = useState('Likuiditas kas mencukupi dan kelayakan data anggota telah diperiksa.')

  // Modal Approval Ketua
  const [approveModalLoan, setApproveModalLoan] = useState<Loan | null>(null)
  const [ketuaNotes, setKetuaNotes] = useState('Disetujui untuk dicairkan oleh Bendahara sesuai ketentuan.')

  // Modal Pencairan Kas/Bank Bendahara
  const [disburseModalLoan, setDisburseModalLoan] = useState<Loan | null>(null)
  const [fundSource, setFundSource] = useState<'KAS_TUNAI' | 'BANK'>('KAS_TUNAI')

  // Sinkronisasi dengan Sidebar Kiri (Sub-Fitur AdminLayout)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'loans') return
      const { subId } = custom.detail
      if (subId === 'active') {
        setActiveTab('active')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'pending') {
        setActiveTab('pending')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'completed') {
        setActiveTab('completed')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [])

  // Two-way sync: Update status active sub-feature di sidebar saat tab berubah
  React.useEffect(() => {
    window.dispatchEvent(
      new CustomEvent('admin-subfeature-sync', {
        detail: { module: 'loans', subId: activeTab },
      })
    )
  }, [activeTab])

  const isBendahara = currentUser.role === 'bendahara' || currentUser.role === 'ketua'
  const isKetua = currentUser.role === 'ketua'
  const canExtend = isBendahara || isKetua

  const pendingLoans = loans.filter(
    (l) =>
      l.status === 'SUBMITTED' ||
      l.status === 'UNDER_REVIEW' ||
      l.status === 'VERIFIED_BENDAHARA' ||
      l.status === 'APPROVED_KETUA' ||
      l.status === 'APPROVED'
  )
  const activeLoans = loans.filter((l) => l.status === 'ACTIVE' || l.status === 'EXTENDED')
  const completedLoans = loans.filter((l) => l.status === 'PAID_OFF' || l.status === 'REJECTED')

  const baseList =
    activeTab === 'pending'
      ? pendingLoans
      : activeTab === 'active'
        ? activeLoans
        : completedLoans

  const currentDisplayList = baseList.filter((l) => {
    if (!searchQuery.trim()) return true
    const q = searchQuery.toLowerCase()
    return (
      l.loanNumber.toLowerCase().includes(q) ||
      l.memberName.toLowerCase().includes(q) ||
      l.purpose.toLowerCase().includes(q)
    )
  })

  // Reset pagination on tab or search change
  React.useEffect(() => {
    setCurrentPage(1)
  }, [activeTab, searchQuery])

  const totalItems = currentDisplayList.length
  const totalPages = Math.max(1, Math.ceil(totalItems / pageSize))
  const paginatedLoans = currentDisplayList.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  )

  const pageNumbers = React.useMemo(() => {
    if (totalPages <= 7) {
      return Array.from({ length: totalPages }, (_, i) => i + 1)
    }
    if (currentPage <= 4) {
      return [1, 2, 3, 4, 5, '...', totalPages]
    }
    if (currentPage >= totalPages - 3) {
      return [1, '...', totalPages - 4, totalPages - 3, totalPages - 2, totalPages - 1, totalPages]
    }
    return [1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalPages]
  }, [currentPage, totalPages])

  const handlePageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalPages))
    setCurrentPage(valid)
    if (tableTopRef.current) {
      tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handleJumpSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const target = parseInt(jumpPageInput, 10)
    if (!isNaN(target) && target >= 1 && target <= totalPages) {
      setCurrentPage(target)
      setJumpPageInput('')
      if (tableTopRef.current) {
        tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
      }
    }
  }

  const handleExecuteVerify = () => {
    if (!verifyModalLoan) return
    verifyLoanByBendahara(verifyModalLoan.id, bendaharaNotes)
    setVerifyModalLoan(null)
  }

  const handleExecuteApprove = () => {
    if (!approveModalLoan) return
    approveLoanByKetua(approveModalLoan.id, ketuaNotes)
    setApproveModalLoan(null)
  }

  const handleExecuteDisburse = () => {
    if (!disburseModalLoan) return
    disburseLoanWithSource(disburseModalLoan.id, fundSource)
    setDisburseModalLoan(null)
  }

  return (
    <div className="space-y-5 w-full">
      {/* Header Bento: Clean & Focused (Navigasi via Sidebar Kiri) */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-5 sm:p-6 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <div className="flex items-center gap-2">
            <h1 className="text-xl sm:text-2xl font-bold text-[#17211C] tracking-tight">Manajemen Pinjaman Koperasi</h1>
            <span className="text-xs text-stone-400 font-medium">
              ({activeTab === 'active'
                ? `${activeLoans.length} Aktif`
                : activeTab === 'pending'
                  ? `${pendingLoans.length} Antrean`
                  : `${completedLoans.length} Lunas`})
            </span>
          </div>
          <p className="text-xs sm:text-sm text-[#526158] mt-1">
            Alur persetujuan ganda (Bendahara ➔ Ketua ➔ Pencairan Kas/Bank) dan monitoring angsuran tanpa bunga denda.
          </p>
        </div>
      </div>

      {/* Box Alur Dual Approval Mitra */}
      <div className="px-5 py-4 rounded-2xl bg-[#E8F5ED] border border-[#BDE3C8] text-emerald-950 text-xs flex flex-col md:flex-row md:items-center justify-between gap-3 shadow-xs">
        <div className="flex items-start gap-2.5">
          <IconShield size={20} className="text-[#075D20] shrink-0 mt-0.5" />
          <div className="space-y-0.5">
            <strong>Alur Persetujuan Ganda (Dual-Approval SOP):</strong>
            <div className="text-[#526158]">
              1. Anggota Ajukan ➔ 2. <strong>Bendahara</strong> Verifikasi Likuiditas Kas ➔ 3. <strong>Ketua</strong> Persetujuan Final ➔ 4. <strong>Bendahara</strong> Eksekusi Pencairan (Kas Tunai/Bank).
            </div>
          </div>
        </div>
        <div className="shrink-0 md:text-right">
          <span className="text-[11px] text-[#7A857F]">Saldo Kas Siap Pakai:</span>
          <div className="font-bold text-sm text-[#075D20] tabular-nums">
            Rp{financialOverview.saldoKas.toLocaleString('id-ID')}
          </div>
        </div>
      </div>

      {/* Main Table */}
      <div ref={tableTopRef} className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs space-y-4">
        <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
          <h2 className="text-base font-bold text-[#17211C]">
            {activeTab === 'active'
              ? 'Daftar Pinjaman Aktif'
              : activeTab === 'pending'
                ? 'Antrean Pengajuan Pinjaman'
                : 'Riwayat Pinjaman Lunas'}{' '}
            ({totalItems})
          </h2>

          <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-3">
            <div className="relative">
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Cari peminjam / nomor..."
                className="w-full sm:w-60 pl-8 pr-8 py-1.5 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-[#F8FAF7]"
              />
              <span className="absolute left-2.5 top-1/2 -translate-y-1/2 text-[#7A857F]">
                <IconSearch size={14} />
              </span>
              {searchQuery && (
                <button
                  onClick={() => setSearchQuery('')}
                  className="absolute right-2.5 top-1/2 -translate-y-1/2 text-stone-400 hover:text-stone-600"
                >
                  <X size={12} />
                </button>
              )}
            </div>

            {/* Page size selector */}
            <div className="flex items-center gap-1.5 text-xs text-[#526158]">
              <span>Baris:</span>
              <div className="inline-flex bg-[#F0F3EF] p-0.5 rounded-lg border border-[#DCE3DE]">
                {[10, 20, 50].map((limit) => (
                  <button
                    key={limit}
                    type="button"
                    onClick={() => {
                      setPageSize(limit)
                      setCurrentPage(1)
                    }}
                    className={`px-2.5 py-1 rounded-md text-xs font-semibold cursor-pointer transition-colors ${pageSize === limit
                      ? 'bg-white text-[#075D20] shadow-2xs font-bold'
                      : 'text-[#7A857F] hover:text-[#17211C]'
                      }`}
                  >
                    {limit}
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>

        {totalItems === 0 ? (
          <EmptyState
            icon={<IconLoans size={28} />}
            title="Tidak Ada Data Pinjaman"
            description={
              searchQuery
                ? 'Tidak ditemukan pinjaman yang cocok dengan pencarian.'
                : 'Tidak ada pinjaman pada kategori ini.'
            }
          />
        ) : (
          <>
            <div className="overflow-x-auto rounded-xl border border-[#DCE3DE]">
              <table className="w-full text-left text-sm border-collapse">
                <thead>
                  <tr className="bg-[#F8FAF7] border-b border-[#DCE3DE] text-xs text-[#7A857F] uppercase tracking-wider font-semibold">
                    <th className="py-2.5 px-3">Peminjam</th>
                    <th className="py-2.5 px-3">Nominal Pinjaman</th>
                    <th className="py-2.5 px-3">Tenor</th>
                    <th className="py-2.5 px-3">
                      {activeTab === 'pending' ? 'Tgl. Pengajuan' : 'Sisa Pokok'}
                    </th>
                    <th className="py-2.5 px-3">Status</th>
                    <th className="py-2.5 px-3 text-right">Aksi</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F0F3EF]">
                  {paginatedLoans.map((loan) => (
                    <tr key={loan.id} className="hover:bg-[#F8FAF7]/80 transition-colors">
                      {/* Peminjam (Avatar + Nama + No. Pinjaman) */}
                      <td className="py-3 px-3 whitespace-nowrap">
                        <div className="flex items-center gap-2.5">
                          <div className="w-8 h-8 rounded-full bg-[#E8F7F1] text-[#075D20] font-bold text-xs flex items-center justify-center shrink-0">
                            {loan.memberName.charAt(0)}
                          </div>
                          <div>
                            <div className="font-bold text-xs sm:text-sm text-[#17211C] whitespace-nowrap">
                              {loan.memberName}
                            </div>
                            <span className="font-mono text-[11px] text-[#075D20] font-semibold">
                              {loan.loanNumber}
                            </span>
                          </div>
                        </div>
                      </td>

                      {/* Nominal Pinjaman */}
                      <td className="py-3 px-3 font-semibold text-xs sm:text-sm text-[#17211C] tabular-nums whitespace-nowrap">
                        Rp{loan.principalAmount.toLocaleString('id-ID')}
                      </td>

                      {/* Tenor */}
                      <td className="py-3 px-3 text-xs whitespace-nowrap font-medium text-[#17211C]">
                        {loan.tenorMonths} Bulan
                      </td>

                      {/* Tgl. Pengajuan / Sisa Pokok */}
                      <td className="py-3 px-3 whitespace-nowrap text-xs text-[#526158]">
                        {activeTab === 'pending' ? (
                          <span className="font-medium text-[#17211C]">
                            {loan.applicationDate || '-'}
                          </span>
                        ) : (
                          <span className="font-bold text-xs sm:text-sm text-[#17211C] tabular-nums">
                            Rp{loan.remainingBalance.toLocaleString('id-ID')}
                          </span>
                        )}
                      </td>

                      {/* Status Badge Ringkas & Kalem */}
                      <td className="py-3 px-3 whitespace-nowrap">
                        {loan.status === 'SUBMITTED' || loan.status === 'UNDER_REVIEW' ? (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-[#F8FAF7] text-[#17211C] border border-[#DCE3DE]">
                            <span className="w-1.5 h-1.5 rounded-full bg-amber-500 shrink-0" />
                            <span>Menunggu Bendahara</span>
                          </span>
                        ) : loan.status === 'VERIFIED_BENDAHARA' ? (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-[#F8FAF7] text-[#17211C] border border-[#DCE3DE]">
                            <span className="w-1.5 h-1.5 rounded-full bg-sky-500 shrink-0" />
                            <span>Menunggu Ketua</span>
                          </span>
                        ) : loan.status === 'APPROVED_KETUA' || loan.status === 'APPROVED' ? (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-emerald-50 text-emerald-800 border border-emerald-200">
                            <span className="w-1.5 h-1.5 rounded-full bg-[#075D20] shrink-0" />
                            <span>Siap Dicairkan</span>
                          </span>
                        ) : loan.status === 'ACTIVE' ? (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-emerald-50 text-emerald-800 border border-emerald-200">
                            <span className="w-1.5 h-1.5 rounded-full bg-[#075D20] shrink-0" />
                            <span>Pinjaman Berjalan</span>
                          </span>
                        ) : loan.status === 'EXTENDED' ? (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-[#F8FAF7] text-[#17211C] border border-[#DCE3DE]">
                            <span className="w-1.5 h-1.5 rounded-full bg-amber-500 shrink-0" />
                            <span>Diperpanjang</span>
                          </span>
                        ) : (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-[#F8FAF7] text-[#526158] border border-[#DCE3DE]">
                            <span className="w-1.5 h-1.5 rounded-full bg-stone-400 shrink-0" />
                            <span>Lunas Selesai</span>
                          </span>
                        )}
                      </td>

                      {/* Aksi Konsisten (Institutional Forest Green Theme) */}
                      <td className="py-3 px-3 text-right whitespace-nowrap">
                        <div className="inline-flex items-center justify-end gap-1.5">
                          {/* 1. Step Bendahara: Verifikasi Kas */}
                          {(loan.status === 'SUBMITTED' || loan.status === 'UNDER_REVIEW') && (
                            isBendahara ? (
                              <button
                                type="button"
                                onClick={() => {
                                  setVerifyModalLoan(loan)
                                  setBendaharaNotes('Likuiditas kas mencukupi dan kelayakan data anggota telah diperiksa.')
                                }}
                                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-[#09A46E] hover:bg-[#078559] active:bg-[#066e49] text-white shadow-xs transition-all cursor-pointer select-none"
                              >
                                <IconCheck size={13} />
                                <span>Verifikasi Kas</span>
                              </button>
                            ) : (
                              <span className="inline-flex items-center gap-1 text-[11px] font-medium text-[#526158] bg-[#F0F3EF] px-2.5 py-1 rounded-md border border-[#DCE3DE]">
                                <Clock size={11} className="text-[#7A857F]" />
                                <span>Antrean Bendahara</span>
                              </span>
                            )
                          )}

                          {/* 2. Step Ketua: Persetujuan Final */}
                          {loan.status === 'VERIFIED_BENDAHARA' && (
                            isKetua ? (
                              <button
                                type="button"
                                onClick={() => {
                                  setApproveModalLoan(loan)
                                  setKetuaNotes('Disetujui untuk dicairkan oleh Bendahara sesuai ketentuan.')
                                }}
                                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-[#09A46E] hover:bg-[#078559] active:bg-[#066e49] text-white shadow-xs transition-all cursor-pointer select-none"
                              >
                                <IconCheck size={13} />
                                <span>Setujui Pinjaman</span>
                              </button>
                            ) : (
                              <span className="inline-flex items-center gap-1 text-[11px] font-medium text-[#526158] bg-[#F0F3EF] px-2.5 py-1 rounded-md border border-[#DCE3DE]">
                                <Clock size={11} className="text-[#7A857F]" />
                                <span>Menunggu Ketua</span>
                              </span>
                            )
                          )}

                          {/* 3. Step Bendahara: Pencairan Kas/Bank */}
                          {(loan.status === 'APPROVED_KETUA' || loan.status === 'APPROVED') && (
                            isBendahara ? (
                              <button
                                type="button"
                                onClick={() => {
                                  setDisburseModalLoan(loan)
                                  setFundSource('KAS_TUNAI')
                                }}
                                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-[#09A46E] hover:bg-[#078559] active:bg-[#066e49] text-white shadow-xs transition-all cursor-pointer select-none"
                              >
                                <IconDollar size={13} />
                                <span>Cairkan Dana</span>
                              </button>
                            ) : (
                              <span className="inline-flex items-center gap-1 text-[11px] font-medium text-[#526158] bg-[#F0F3EF] px-2.5 py-1 rounded-md border border-[#DCE3DE]">
                                <Clock size={11} className="text-[#7A857F]" />
                                <span>Siap Dicairkan</span>
                              </span>
                            )
                          )}

                          {/* Perpanjangan Periode (Nihil Denda) */}
                          {(loan.status === 'ACTIVE' || loan.status === 'EXTENDED') && canExtend && (
                            <button
                              type="button"
                              onClick={() => extendLoan(loan.id)}
                              title="Perpanjang 3 bulan ke depan & catat biaya admin Rp30.000 (tanpa denda)"
                              className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-xs font-medium border border-[#DCE3DE] text-[#17211C] hover:bg-stone-50 transition-colors"
                            >
                              Perpanjang (+3 Bln)
                            </button>
                          )}

                          {/* Tombol Detail konsisten di semua baris */}
                          <button
                            type="button"
                            onClick={() => {
                              setSelectedLoan(loan)
                              setIsDetailOpen(true)
                            }}
                            className="inline-flex items-center gap-1 px-2.5 py-1.5 text-xs font-semibold rounded-lg border border-[#DCE3DE] bg-white text-[#526158] hover:text-[#17211C] hover:bg-[#F8FAF7] hover:border-stone-400 transition-all shadow-2xs cursor-pointer select-none"
                            title="Lihat Detail Pinjaman"
                          >
                            <Eye size={13} className="text-[#7A857F]" />
                            <span>Detail</span>
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            {/* Pagination Controls */}
            <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-3 border-t border-[#DCE3DE]">
              <div className="flex items-center gap-3 text-xs text-[#526158]">
                <span>
                  Menampilkan <strong>{paginatedLoans.length > 0 ? (currentPage - 1) * pageSize + 1 : 0}</strong> -{' '}
                  <strong>{Math.min(currentPage * pageSize, totalItems)}</strong> dari{' '}
                  <strong className="text-[#17211C]">{totalItems}</strong> pinjaman
                </span>

                {totalPages > 5 && (
                  <form onSubmit={handleJumpSubmit} className="flex items-center gap-1.5 ml-2">
                    <span className="text-stone-300">|</span>
                    <span className="text-[11px] text-[#7A857F]">Lompat:</span>
                    <input
                      type="number"
                      min={1}
                      max={totalPages}
                      value={jumpPageInput}
                      onChange={(e) => setJumpPageInput(e.target.value)}
                      placeholder={String(currentPage)}
                      className="w-12 px-1.5 py-0.5 text-xs text-center rounded border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-[#F8FAF7]"
                    />
                    <button
                      type="submit"
                      className="px-2 py-0.5 rounded bg-stone-100 hover:bg-stone-200 text-[#17211C] text-[11px] font-semibold cursor-pointer"
                    >
                      Go
                    </button>
                  </form>
                )}
              </div>

              <div className="flex items-center gap-1">
                <button
                  onClick={() => handlePageChange(1)}
                  disabled={currentPage === 1}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Pertama"
                >
                  <ChevronsLeft size={16} />
                </button>
                <button
                  onClick={() => handlePageChange(currentPage - 1)}
                  disabled={currentPage === 1}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Sebelumnya"
                >
                  <ChevronLeft size={16} />
                </button>

                <div className="flex items-center gap-1 px-1">
                  {pageNumbers.map((p, idx) => {
                    if (p === '...') {
                      return (
                        <span key={`ellipsis-${idx}`} className="px-2 text-stone-400 text-xs">
                          ...
                        </span>
                      )
                    }
                    const pageNum = Number(p)
                    const isCurrent = pageNum === currentPage
                    return (
                      <button
                        key={pageNum}
                        onClick={() => handlePageChange(pageNum)}
                        className={`min-w-8 h-8 px-2 text-xs font-semibold rounded-lg transition-colors cursor-pointer ${isCurrent
                          ? 'bg-[#075D20] text-white shadow-xs font-bold'
                          : 'bg-white border border-[#DCE3DE] text-[#526158] hover:bg-[#F8FAF7] hover:text-[#17211C]'
                          }`}
                      >
                        {pageNum}
                      </button>
                    )
                  })}
                </div>

                <button
                  onClick={() => handlePageChange(currentPage + 1)}
                  disabled={currentPage === totalPages}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Berikutnya"
                >
                  <ChevronRight size={16} />
                </button>
                <button
                  onClick={() => handlePageChange(totalPages)}
                  disabled={currentPage === totalPages}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Terakhir"
                >
                  <ChevronsRight size={16} />
                </button>
              </div>
            </div>
          </>
        )}
      </div>

      {/* Modal 1: Verifikasi Kelayakan Kas oleh Bendahara */}
      <Modal
        isOpen={!!verifyModalLoan}
        onClose={() => setVerifyModalLoan(null)}
        title="Verifikasi Likuiditas Kas Pinjaman"
        subtitle={verifyModalLoan ? `Pengajuan oleh ${verifyModalLoan.memberName} (${verifyModalLoan.loanNumber})` : ''}
      >
        {verifyModalLoan && (
          <div className="space-y-4 text-xs">
            <div className="p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-2">
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Nominal Pengajuan Pokok:</span>
                <span className="font-bold text-sm text-[#075D20]">
                  Rp{verifyModalLoan.principalAmount.toLocaleString('id-ID')}
                </span>
              </div>
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Keperluan Pinjaman:</span>
                <span className="font-semibold text-[#17211C]">{verifyModalLoan.purpose}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Tenor:</span>
                <span>{verifyModalLoan.tenorMonths} Bulan (Angsuran: Rp{verifyModalLoan.monthlyInstallment.toLocaleString('id-ID')}/bln)</span>
              </div>
              <div className="flex justify-between border-t border-[#E8ECE9] pt-2">
                <span className="text-[#7A857F]">Saldo Kas Koperasi Saat Ini:</span>
                <span className="font-bold text-[#17211C]">
                  Rp{financialOverview.saldoKas.toLocaleString('id-ID')}
                </span>
              </div>
            </div>

            <div>
              <label className="block font-semibold text-[#17211C] mb-1">Catatan Analisa Bendahara: *</label>
              <textarea
                value={bendaharaNotes}
                onChange={(e) => setBendaharaNotes(e.target.value)}
                rows={3}
                className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none"
                placeholder="Catatan ketersediaan dana dan kelayakan peminjam"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2 border-t border-[#F0F3EF]">
              <Button variant="secondary" size="sm" onClick={() => setVerifyModalLoan(null)}>
                Batal
              </Button>
              <Button variant="primary" size="sm" onClick={handleExecuteVerify}>
                ✓ Konfirmasi Kas Lolos & Teruskan ke Ketua
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal 2: Persetujuan Final Pinjaman oleh Ketua */}
      <Modal
        isOpen={!!approveModalLoan}
        onClose={() => setApproveModalLoan(null)}
        title="Persetujuan Final Pinjaman (Ketua Koperasi)"
        subtitle={approveModalLoan ? `Pengajuan ${approveModalLoan.loanNumber} - ${approveModalLoan.memberName}` : ''}
      >
        {approveModalLoan && (
          <div className="space-y-4 text-xs">
            <div className="p-3 bg-blue-50 border border-blue-200 rounded-xl space-y-1">
              <div className="font-bold text-blue-900">Rekam Hasil Verifikasi Bendahara:</div>
              <div>Diverifikasi Oleh: <strong>{approveModalLoan.bendaharaVerifiedBy || 'Hj. Nurul Hidayati, S.E.'}</strong></div>
              <div>Catatan Bendahara: <em>"{approveModalLoan.bendaharaNotes || 'Likuiditas kas mencukupi'}"</em></div>
            </div>

            <div className="p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-1.5">
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Peminjam:</span>
                <span className="font-semibold text-[#17211C]">{approveModalLoan.memberName}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Plafon Pokok:</span>
                <span className="font-bold text-sm text-[#075D20]">
                  Rp{approveModalLoan.principalAmount.toLocaleString('id-ID')}
                </span>
              </div>
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Tenor & Cicilan:</span>
                <span>{approveModalLoan.tenorMonths} Bulan (@Rp{approveModalLoan.monthlyInstallment.toLocaleString('id-ID')})</span>
              </div>
            </div>

            <div>
              <label className="block font-semibold text-[#17211C] mb-1">Catatan / Arahan Ketua:</label>
              <textarea
                value={ketuaNotes}
                onChange={(e) => setKetuaNotes(e.target.value)}
                rows={2}
                className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2 border-t border-[#F0F3EF]">
              <Button variant="secondary" size="sm" onClick={() => setApproveModalLoan(null)}>
                Batal
              </Button>
              <Button variant="primary" size="sm" onClick={handleExecuteApprove}>
                ✓ Setujui Pinjaman (Sah untuk Dicairkan)
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal 3: Pencairan Dana Pinjaman oleh Bendahara */}
      <Modal
        isOpen={!!disburseModalLoan}
        onClose={() => setDisburseModalLoan(null)}
        title="Pencairan Dana Pinjaman Anggota"
        subtitle={disburseModalLoan ? `Nomor: ${disburseModalLoan.loanNumber} (${disburseModalLoan.memberName})` : ''}
      >
        {disburseModalLoan && (
          <div className="space-y-4 text-xs">
            <div className="p-4 rounded-xl bg-emerald-50/50 border border-emerald-200 space-y-2">
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Nominal yang Dicairkan:</span>
                <span className="font-bold text-base text-[#075D20]">
                  Rp{disburseModalLoan.principalAmount.toLocaleString('id-ID')}
                </span>
              </div>
              <div className="flex justify-between border-t border-emerald-200 pt-2">
                <span className="text-[#7A857F]">Biaya Admin Periode 1 (Didebit):</span>
                <span className="font-semibold text-[#17211C]">Rp30.000</span>
              </div>
            </div>

            <div>
              <label className="block font-semibold text-[#17211C] mb-1.5">Pilih Sumber Rekening / Kas Pencairan: *</label>
              <div className="grid grid-cols-2 gap-2">
                <button
                  type="button"
                  onClick={() => setFundSource('KAS_TUNAI')}
                  className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${fundSource === 'KAS_TUNAI'
                    ? 'border-[#075D20] bg-[#F0F7F4] text-[#075D20] font-semibold ring-1 ring-[#075D20]'
                    : 'border-[#DCE3DE] bg-white text-[#526158]'
                    }`}
                >
                  <div>💵 Kas Tunai Kantor</div>
                  <div className="text-[10px] text-[#7A857F]">Diserahkan tunai di kantor</div>
                </button>
                <button
                  type="button"
                  onClick={() => setFundSource('BANK')}
                  className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${fundSource === 'BANK'
                    ? 'border-[#075D20] bg-[#F0F7F4] text-[#075D20] font-semibold ring-1 ring-[#075D20]'
                    : 'border-[#DCE3DE] bg-white text-[#526158]'
                    }`}
                >
                  <div>🏦 Rekening Bank Koperasi</div>
                  <div className="text-[10px] text-[#7A857F]">Transfer langsung ke bank anggota</div>
                </button>
              </div>
            </div>

            <div className="text-[11px] text-[#7A857F] bg-[#F8FAF7] p-3 rounded-xl">
              ℹ️ Pencairan dana akan otomatis memotong saldo kas/bank koperasi sebesar Rp{disburseModalLoan.principalAmount.toLocaleString('id-ID')} dan membukukan pendapatan admin fee Rp30.000.
            </div>

            <div className="flex justify-end gap-2 pt-2 border-t border-[#F0F3EF]">
              <Button variant="secondary" size="sm" onClick={() => setDisburseModalLoan(null)}>
                Batal
              </Button>
              <Button variant="primary" size="sm" onClick={handleExecuteDisburse}>
                Eksekusi Pencairan Dana
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal Detail & Timeline Pinjaman */}
      <Modal
        isOpen={isDetailOpen && !!selectedLoan}
        onClose={() => setIsDetailOpen(false)}
        title={`Detail Pinjaman: ${selectedLoan?.loanNumber}`}
        subtitle={`Peminjam: ${selectedLoan?.memberName} (${selectedLoan?.memberNumber})`}
        maxWidth="lg"
      >
        {selectedLoan && (
          <div className="space-y-5 text-xs">
            {/* KPI Summary */}
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE]">
              <div>
                <span className="text-[#7A857F] block">Pokok Pinjaman:</span>
                <span className="font-bold text-sm text-[#17211C] tabular-nums">
                  Rp{selectedLoan.principalAmount.toLocaleString('id-ID')}
                </span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Sisa Saldo Pokok:</span>
                <span className="font-bold text-sm text-[#075D20] tabular-nums">
                  Rp{selectedLoan.remainingBalance.toLocaleString('id-ID')}
                </span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Angsuran per Bulan:</span>
                <span className="font-semibold text-sm text-[#17211C] tabular-nums">
                  Rp{selectedLoan.monthlyInstallment.toLocaleString('id-ID')}
                </span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Total Biaya Admin:</span>
                <span className="font-semibold text-sm text-[#17211C] tabular-nums">
                  Rp{(selectedLoan.totalAdminFees || 0).toLocaleString('id-ID')}
                </span>
              </div>
            </div>

            {/* Tracking Status Persetujuan Ganda */}
            <div className="p-4 rounded-xl bg-gray-50 border border-[#DCE3DE] space-y-2">
              <h3 className="font-bold text-sm text-[#17211C] flex items-center gap-1.5">
                <IconShield size={16} className="text-[#075D20]" />
                Rekam Jejak Persetujuan Ganda (Audit Trail):
              </h3>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 pt-1">
                <div className="p-2.5 rounded-lg bg-white border border-[#E8ECE9]">
                  <span className="text-[#7A857F] block">1. Pengajuan Anggota:</span>
                  <div className="font-semibold">{selectedLoan.applicationDate || '-'}</div>
                  <div className="text-[11px] text-[#526158]">{selectedLoan.memberName}</div>
                </div>
                <div className="p-2.5 rounded-lg bg-white border border-[#E8ECE9]">
                  <span className="text-[#7A857F] block">2. Verifikasi Bendahara:</span>
                  <div className="font-semibold">{selectedLoan.bendaharaVerifiedAt || '-'}</div>
                  <div className="text-[11px] text-[#526158]">{selectedLoan.bendaharaVerifiedBy || '-'}</div>
                </div>
                <div className="p-2.5 rounded-lg bg-white border border-[#E8ECE9]">
                  <span className="text-[#7A857F] block">3. Persetujuan Ketua:</span>
                  <div className="font-semibold">{selectedLoan.ketuaApprovedAt || selectedLoan.approvedAt || '-'}</div>
                  <div className="text-[11px] text-[#526158]">{selectedLoan.ketuaApprovedBy || selectedLoan.approvedBy || '-'}</div>
                </div>
              </div>
            </div>

            {/* Timeline Periode 3 Bulanan */}
            <div>
              <h3 className="font-bold text-sm text-[#17211C] mb-2 flex items-center gap-1.5">
                <IconShield size={16} className="text-[#075D20]" />
                Timeline Riwayat Periode Pinjaman (Siklus 3 Bulan):
              </h3>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {(selectedLoan.periods || []).map((p) => (
                  <div
                    key={p.id}
                    className={`p-3 rounded-xl border ${p.status === 'ACTIVE'
                      ? 'border-[#075D20] bg-emerald-50/50'
                      : p.status === 'EXTENDED'
                        ? 'border-amber-300 bg-amber-50/50'
                        : 'border-[#DCE3DE] bg-[#F8FAF7]'
                      }`}
                  >
                    <div className="flex items-center justify-between font-bold mb-1">
                      <span>Periode {p.periodNumber}</span>
                      <Badge size="sm" variant={p.status === 'ACTIVE' ? 'success' : 'neutral'}>
                        {p.status}
                      </Badge>
                    </div>
                    <div className="text-[#526158]">
                      {p.startDate} s/d {p.endDate}
                    </div>
                    <div className="text-[#075D20] font-semibold mt-1 tabular-nums">
                      Biaya Admin: Rp{(p.adminFee || 0).toLocaleString('id-ID')} (Lunas)
                    </div>
                    <div className="text-[10px] text-[#7A857F] mt-1">{p.notes}</div>
                  </div>
                ))}
              </div>
            </div>

            {/* Jadwal Angsuran */}
            <div>
              <h3 className="font-bold text-sm text-[#17211C] mb-2">
                Tabel Cicilan Angsuran:
              </h3>
              <div className="overflow-x-auto max-h-48 overflow-y-auto border border-[#DCE3DE] rounded-xl">
                <table className="w-full text-left text-xs">
                  <thead className="bg-[#F8FAF7] border-b border-[#DCE3DE] sticky top-0">
                    <tr>
                      <th className="py-2 px-3">Bulan</th>
                      <th className="py-2 px-3">Jatuh Tempo</th>
                      <th className="py-2 px-3">Nominal</th>
                      <th className="py-2 px-3">Status</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#F0F3EF]">
                    {(selectedLoan.installments || []).map((ins) => (
                      <tr key={ins.id}>
                        <td className="py-2 px-3 font-semibold">Bulan ke-{ins.monthNumber}</td>
                        <td className="py-2 px-3 text-[#526158]">{ins.dueDate}</td>
                        <td className="py-2 px-3 font-bold tabular-nums">
                          Rp{ins.amount.toLocaleString('id-ID')}
                        </td>
                        <td className="py-2 px-3">
                          <Badge variant={ins.status === 'PAID' ? 'success' : 'neutral'} size="sm">
                            {ins.status === 'PAID' ? 'Lunas' : 'Belum Dibayar'}
                          </Badge>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>

            <div className="flex justify-end pt-2">
              <Button variant="secondary" size="sm" onClick={() => setIsDetailOpen(false)}>
                Tutup
              </Button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  )
}
