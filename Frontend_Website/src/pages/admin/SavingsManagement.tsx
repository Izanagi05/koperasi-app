import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { StatCard } from '../../components/ui/StatCard'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Modal } from '../../components/ui/Modal'
import { EmptyState } from '../../components/ui/EmptyState'
import {
  IconSavings,
  IconShield,
  IconTrendingUp,
  IconPlus,
  IconSearch,
  IconCheck,
  IconEye,
  IconClock,
} from '../../components/ui/Icons'
import {
  ChevronLeft,
  ChevronRight,
  ChevronsLeft,
  ChevronsRight,
  X,
  Filter,
} from 'lucide-react'
import { COOPERATIVE_RULES } from '../../constants/rules'
import { hasPermission } from '../../services/rbac'
import { SavingsTransaction } from '../../types'

export const SavingsManagement: React.FC = () => {
  const { currentUser, members, savings, depositSimpananWajib, verifySavingsDeposit } = useApp()
  const tableTopRef = React.useRef<HTMLDivElement>(null)

  const [activeMainTab, setActiveMainTab] = useState<'verified' | 'pending'>('verified')
  const [isDepositModalOpen, setIsDepositModalOpen] = useState(false)
  const [selectedMemberId, setSelectedMemberId] = useState<string>(members[0]?.id || '')
  const [depositMonths, setDepositMonths] = useState(1)
  const [filterType, setFilterType] = useState<'ALL' | 'POKOK' | 'WAJIB' | 'SUKARELA'>('ALL')
  const [searchQuery, setSearchQuery] = useState('')
  const [previewProofModal, setPreviewProofModal] = useState<string | null>(null)

  // Pagination states
  const [currentPage, setCurrentPage] = useState<number>(1)
  const [pageSize, setPageSize] = useState<number>(10)
  const [pendingPage, setPendingPage] = useState<number>(1)
  const [jumpPageInput, setJumpPageInput] = useState<string>('')

  // Modal Penolakan Setoran
  const [rejectModalItem, setRejectModalItem] = useState<SavingsTransaction | null>(null)
  const [rejectionReason, setRejectionReason] = useState('Bukti transfer tidak valid atau dana belum masuk rekening.')

  // Sinkronisasi dengan Sidebar Kiri (Sub-Fitur AdminLayout)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'savings') return
      const { subId } = custom.detail
      if (subId === 'verified') {
        setActiveMainTab('verified')
        setFilterType('ALL')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'pending') {
        setActiveMainTab('pending')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'POKOK') {
        setActiveMainTab('verified')
        setFilterType('POKOK')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'WAJIB') {
        setActiveMainTab('verified')
        setFilterType('WAJIB')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'SUKARELA') {
        setActiveMainTab('verified')
        setFilterType('SUKARELA')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'add_deposit') {
        setIsDepositModalOpen(true)
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [])

  // Two-way sync: Update status active sub-feature di sidebar saat tab/filter berubah
  React.useEffect(() => {
    let subId = activeMainTab === 'pending' ? 'pending' : 'verified'
    if (activeMainTab === 'verified') {
      if (filterType === 'POKOK') subId = 'POKOK'
      else if (filterType === 'WAJIB') subId = 'WAJIB'
      else if (filterType === 'SUKARELA') subId = 'SUKARELA'
    }
    window.dispatchEvent(
      new CustomEvent('admin-subfeature-sync', {
        detail: { module: 'savings', subId },
      })
    )
  }, [activeMainTab, filterType])

  // Reset pagination on filter or tab change
  React.useEffect(() => {
    setCurrentPage(1)
    setPendingPage(1)
  }, [searchQuery, filterType, activeMainTab])

  const canMutate = hasPermission(currentUser.role, 'savings.create') || currentUser.role === 'ketua'
  const activeMembers = members.filter((m) => m.status === 'ACTIVE')

  const pendingDeposits = savings.filter((s) => s.status === 'PENDING_VERIFIKASI')
  const confirmedSavings = savings.filter((s) => s.status !== 'PENDING_VERIFIKASI' && s.status !== 'DITOLAK')

  const totalPokok = confirmedSavings
    .filter((s) => s.type === 'POKOK')
    .reduce((sum, s) => sum + s.amount, 0)
  const totalWajib = confirmedSavings
    .filter((s) => s.type === 'WAJIB')
    .reduce((sum, s) => sum + s.amount, 0)
  const totalSukarela = confirmedSavings
    .filter((s) => s.type === 'SUKARELA')
    .reduce((sum, s) => sum + s.amount, 0)

  const filteredConfirmedSavings = confirmedSavings.filter((s) => {
    if (filterType === 'POKOK' && s.type !== 'POKOK') return false
    if (filterType === 'WAJIB' && s.type !== 'WAJIB') return false
    if (filterType === 'SUKARELA' && s.type !== 'SUKARELA') return false
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase()
      return (
        s.memberName.toLowerCase().includes(q) ||
        s.referenceNumber.toLowerCase().includes(q) ||
        (s.notes?.toLowerCase().includes(q) ?? false) ||
        s.recordedBy.toLowerCase().includes(q)
      )
    }
    return true
  })

  // Pagination calculations for Verified Savings
  const totalVerified = filteredConfirmedSavings.length
  const totalVerifiedPages = Math.max(1, Math.ceil(totalVerified / pageSize))
  const paginatedConfirmedSavings = filteredConfirmedSavings.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  )

  const verifiedPageNumbers = React.useMemo(() => {
    if (totalVerifiedPages <= 7) {
      return Array.from({ length: totalVerifiedPages }, (_, i) => i + 1)
    }
    if (currentPage <= 4) {
      return [1, 2, 3, 4, 5, '...', totalVerifiedPages]
    }
    if (currentPage >= totalVerifiedPages - 3) {
      return [1, '...', totalVerifiedPages - 4, totalVerifiedPages - 3, totalVerifiedPages - 2, totalVerifiedPages - 1, totalVerifiedPages]
    }
    return [1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalVerifiedPages]
  }, [currentPage, totalVerifiedPages])

  const handlePageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalVerifiedPages))
    setCurrentPage(valid)
    if (tableTopRef.current) {
      tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handleJumpSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const target = parseInt(jumpPageInput, 10)
    if (!isNaN(target) && target >= 1 && target <= totalVerifiedPages) {
      setCurrentPage(target)
      setJumpPageInput('')
      if (tableTopRef.current) {
        tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
      }
    }
  }

  // Pagination calculations for Pending Deposits
  const totalPending = pendingDeposits.length
  const totalPendingPages = Math.max(1, Math.ceil(totalPending / pageSize))
  const paginatedPendingDeposits = pendingDeposits.slice(
    (pendingPage - 1) * pageSize,
    pendingPage * pageSize
  )

  const pendingPageNumbers = React.useMemo(() => {
    if (totalPendingPages <= 7) {
      return Array.from({ length: totalPendingPages }, (_, i) => i + 1)
    }
    if (pendingPage <= 4) {
      return [1, 2, 3, 4, 5, '...', totalPendingPages]
    }
    if (pendingPage >= totalPendingPages - 3) {
      return [1, '...', totalPendingPages - 4, totalPendingPages - 3, totalPendingPages - 2, totalPendingPages - 1, totalPendingPages]
    }
    return [1, '...', pendingPage - 1, pendingPage, pendingPage + 1, '...', totalPendingPages]
  }, [pendingPage, totalPendingPages])

  const handlePendingPageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalPendingPages))
    setPendingPage(valid)
    if (tableTopRef.current) {
      tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handleDeposit = () => {
    if (!selectedMemberId) return
    depositSimpananWajib(selectedMemberId, depositMonths * COOPERATIVE_RULES.MONTHLY_SAVINGS)
    setIsDepositModalOpen(false)
  }

  const handleApproveDeposit = async (s: SavingsTransaction) => {
    if (!confirm(`Konfirmasi penerimaan setoran Simpanan ${s.type} Rp${s.amount.toLocaleString('id-ID')} dari ${s.memberName}? Dana akan dibukukan ke Buku Kas Koperasi.`)) {
      return
    }
    await verifySavingsDeposit(s.id, true)
  }

  const handleExecuteReject = async () => {
    if (!rejectModalItem) return
    await verifySavingsDeposit(rejectModalItem.id, false, rejectionReason)
    setRejectModalItem(null)
  }

  return (
    <div className="space-y-5 w-full">
      {/* Header Bento: Clean & Focused (Aksi diarahkan via Sidebar Kiri) */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-5 sm:p-6 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <div className="flex items-center gap-2">
            <h1 className="text-xl sm:text-2xl font-bold text-[#17211C] tracking-tight">Pengelolaan Simpanan Koperasi</h1>
            <span className="text-xs text-stone-400 font-medium">
              ({activeMainTab === 'verified' ? 'Buku Simpanan Sah' : `${pendingDeposits.length} Antrean`})
            </span>
          </div>
          <p className="text-xs sm:text-sm text-[#526158] mt-1">
            Buku besar Simpanan Pokok (Rp1.000.000), Simpanan Wajib rutin (Rp50.000/bulan), dan verifikasi transfer anggota secara realtime.
          </p>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4 sm:gap-5 items-stretch">
        <StatCard
          label="Total Simpanan Terkumpul"
          value={`Rp${(totalPokok + totalWajib + totalSukarela).toLocaleString('id-ID')}`}
          subValue="Saldo tabungan anggota sah di neraca kas"
          variant="highlight"
          icon={<IconSavings size={22} />}
        />

        <StatCard
          label="Total Simpanan Pokok"
          value={`Rp${totalPokok.toLocaleString('id-ID')}`}
          subValue="Modal dasar kepemilikan anggota"
          icon={<IconShield size={22} />}
        />

        <StatCard
          label="Total Simpanan Wajib"
          value={`Rp${totalWajib.toLocaleString('id-ID')}`}
          subValue={`Akumulasi setoran rutin (@Rp${COOPERATIVE_RULES.MONTHLY_SAVINGS.toLocaleString('id-ID')})`}
          icon={<IconTrendingUp size={22} />}
        />
      </div>

      {/* TAB 1: MUTASI SIMPANAN RESMI TERVERIFIKASI */}
      {activeMainTab === 'verified' && (
        <div ref={tableTopRef} className="bg-white rounded-2xl p-6 border border-[#DCE3DE] shadow-xs space-y-4">
          <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              <h2 className="text-base font-bold text-[#17211C]">
                Catatan Mutasi Simpanan Sah ({totalVerified})
              </h2>
              {filterType !== 'ALL' && (
                <div className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-xl text-xs font-semibold bg-emerald-50 text-[#075D20] border border-emerald-200">
                  <Filter size={12} />
                  <span>Simpanan {filterType}</span>
                  <button
                    onClick={() => setFilterType('ALL')}
                    className="p-0.5 hover:bg-emerald-200/60 rounded-full cursor-pointer text-emerald-900"
                    title="Hapus filter jenis simpanan"
                  >
                    <X size={12} />
                  </button>
                </div>
              )}
            </div>

            <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-3">
              {/* Search */}
              <div className="relative">
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Cari anggota / bukti..."
                  className="w-full sm:w-56 pl-8 pr-3 py-1.5 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-[#F8FAF7]"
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

              {/* Page size limit */}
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
                      className={`px-2.5 py-1 rounded-md text-xs font-semibold cursor-pointer transition-colors ${
                        pageSize === limit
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

          {totalVerified === 0 ? (
            <EmptyState
              icon={<IconSavings size={28} />}
              title="Tidak Ada Mutasi Simpanan"
              description={
                searchQuery || filterType !== 'ALL'
                  ? 'Tidak ditemukan catatan mutasi simpanan yang cocok dengan kriteria filter Anda.'
                  : 'Belum ada data simpanan yang tercatat.'
              }
            />
          ) : (
            <>
              <div className="overflow-x-auto rounded-xl border border-[#DCE3DE]">
                <table className="w-full text-left text-sm border-collapse">
                  <thead>
                    <tr className="bg-[#F8FAF7] border-b border-[#DCE3DE] text-xs text-[#7A857F] uppercase tracking-wider font-semibold">
                      <th className="py-2.5 px-3">No. Bukti</th>
                      <th className="py-2.5 px-3">Nama Anggota</th>
                      <th className="py-2.5 px-3">Jenis</th>
                      <th className="py-2.5 px-3">Metode</th>
                      <th className="py-2.5 px-3">Tanggal</th>
                      <th className="py-2.5 px-3">Petugas</th>
                      <th className="py-2.5 px-3">Bukti Transfer</th>
                      <th className="py-2.5 px-3 text-right">Nominal Masuk</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#F0F3EF]">
                    {paginatedConfirmedSavings.map((s) => (
                      <tr key={s.id} className="hover:bg-[#F8FAF7] transition-colors">
                        <td className="py-3 px-3 font-mono text-xs text-[#075D20] font-semibold whitespace-nowrap">
                          {s.referenceNumber}
                        </td>
                        <td className="py-3 px-3 font-semibold text-[#17211C] whitespace-nowrap">{s.memberName}</td>
                        <td className="py-3 px-3 whitespace-nowrap">
                          <Badge variant={s.type === 'POKOK' ? 'info' : s.type === 'WAJIB' ? 'success' : 'neutral'} size="sm">
                            {s.type === 'POKOK' ? 'Pokok' : s.type === 'WAJIB' ? 'Wajib' : 'Sukarela'}
                          </Badge>
                        </td>
                        <td className="py-3 px-3 text-xs text-[#526158] whitespace-nowrap">
                          {s.paymentMethod ? s.paymentMethod.replace('_', ' ') : (s.source || 'KAS TUNAI')}
                        </td>
                        <td className="py-3 px-3 text-xs text-[#526158] whitespace-nowrap">{s.transactionDate}</td>
                        <td className="py-3 px-3 text-xs text-[#526158] whitespace-nowrap">{s.recordedBy}</td>
                        <td className="py-3 px-3 text-xs whitespace-nowrap">
                          {s.proofImageUrl ? (
                            <button
                              type="button"
                              onClick={() => setPreviewProofModal(s.proofImageUrl!)}
                              className="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-700 bg-emerald-50 px-2.5 py-1 rounded-md hover:bg-emerald-100 cursor-pointer"
                            >
                              <IconEye size={12} />
                              Lihat Struk
                            </button>
                          ) : (
                            <span className="text-[11px] text-[#7A857F]">-</span>
                          )}
                        </td>
                        <td className="py-3 px-3 text-right font-mono font-bold text-[#075D20] tabular-nums whitespace-nowrap">
                          +Rp{s.amount.toLocaleString('id-ID')}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>

              {/* Pagination Controls Mutasi Simpanan Sah */}
              <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-3 border-t border-[#DCE3DE]">
                <div className="flex items-center gap-3 text-xs text-[#526158]">
                  <span>
                    Menampilkan <strong>{paginatedConfirmedSavings.length > 0 ? (currentPage - 1) * pageSize + 1 : 0}</strong> -{' '}
                    <strong>{Math.min(currentPage * pageSize, totalVerified)}</strong> dari{' '}
                    <strong className="text-[#17211C]">{totalVerified}</strong> mutasi
                  </span>

                  {totalVerifiedPages > 5 && (
                    <form onSubmit={handleJumpSubmit} className="flex items-center gap-1.5 ml-2">
                      <span className="text-stone-300">|</span>
                      <span className="text-[11px] text-[#7A857F]">Lompat:</span>
                      <input
                        type="number"
                        min={1}
                        max={totalVerifiedPages}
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
                    {verifiedPageNumbers.map((p, idx) => {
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
                          className={`min-w-8 h-8 px-2 text-xs font-semibold rounded-lg transition-colors cursor-pointer ${
                            isCurrent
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
                    disabled={currentPage === totalVerifiedPages}
                    className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                    title="Halaman Berikutnya"
                  >
                    <ChevronRight size={16} />
                  </button>
                  <button
                    onClick={() => handlePageChange(totalVerifiedPages)}
                    disabled={currentPage === totalVerifiedPages}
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
      )}

      {/* TAB 2: ANTREAN VERIFIKASI BUKTI TRANSFER ANGGOTA */}
      {activeMainTab === 'pending' && (
        <div ref={tableTopRef} className="bg-white rounded-2xl p-6 border border-[#DCE3DE] shadow-xs space-y-4">
          <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
            <div>
              <h2 className="text-base font-bold text-[#17211C]">
                Antrean Bukti Transfer Setoran Anggota ({totalPending})
              </h2>
              <p className="text-xs text-[#526158]">
                Periksa kesesuaian struk transfer yang dikirim anggota sebelum menyetujui mutasi kas masuk.
              </p>
            </div>

            {totalPending > 10 && (
              <div className="flex items-center gap-1.5 text-xs text-[#526158]">
                <span>Baris:</span>
                <div className="inline-flex bg-[#F0F3EF] p-0.5 rounded-lg border border-[#DCE3DE]">
                  {[10, 20, 50].map((limit) => (
                    <button
                      key={limit}
                      type="button"
                      onClick={() => {
                        setPageSize(limit)
                        setPendingPage(1)
                      }}
                      className={`px-2.5 py-1 rounded-md text-xs font-semibold cursor-pointer transition-colors ${
                        pageSize === limit
                          ? 'bg-white text-[#075D20] shadow-2xs font-bold'
                          : 'text-[#7A857F] hover:text-[#17211C]'
                      }`}
                    >
                      {limit}
                    </button>
                  ))}
                </div>
              </div>
            )}
          </div>

          {totalPending === 0 ? (
            <EmptyState
              icon={<IconCheck size={28} className="text-emerald-700" />}
              title="Semua Setoran Telah Diverifikasi"
              description="Tidak ada antrean bukti transfer simpanan yang perlu diproses saat ini."
            />
          ) : (
            <>
              <div className="overflow-x-auto rounded-xl border border-[#DCE3DE]">
                <table className="w-full text-left text-sm border-collapse">
                  <thead>
                    <tr className="bg-[#F8FAF7] border-b border-[#DCE3DE] text-xs text-[#7A857F] uppercase tracking-wider font-semibold">
                      <th className="py-2.5 px-3">Tanggal</th>
                      <th className="py-2.5 px-3">No. Pengajuan</th>
                      <th className="py-2.5 px-3">Nama Anggota</th>
                      <th className="py-2.5 px-3">Jenis Simpanan</th>
                      <th className="py-2.5 px-3">Nominal</th>
                      <th className="py-2.5 px-3">Metode</th>
                      <th className="py-2.5 px-3">Bukti Struk</th>
                      <th className="py-2.5 px-3 text-right">Tindakan Bendahara</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#F0F3EF]">
                    {paginatedPendingDeposits.map((s) => (
                      <tr key={s.id} className="hover:bg-[#F8FAF7] transition-colors">
                        <td className="py-3 px-3 text-xs text-[#526158] whitespace-nowrap">
                          {s.transactionDate}
                        </td>
                        <td className="py-3 px-3 font-mono text-xs text-[#17211C] font-semibold whitespace-nowrap">
                          {s.referenceNumber}
                        </td>
                        <td className="py-3 px-3 font-semibold text-[#17211C]">
                          {s.memberName}
                          {s.notes && <span className="block text-[11px] font-normal text-[#526158]">{s.notes}</span>}
                        </td>
                        <td className="py-3 px-3 whitespace-nowrap">
                          <Badge variant={s.type === 'POKOK' ? 'info' : s.type === 'WAJIB' ? 'success' : 'neutral'} size="sm">
                            {s.type === 'POKOK' ? 'Simpanan Pokok' : s.type === 'WAJIB' ? 'Simpanan Wajib' : 'Sukarela'}
                          </Badge>
                        </td>
                        <td className="py-3 px-3 font-mono font-bold text-sm text-[#075D20] tabular-nums whitespace-nowrap">
                          Rp{s.amount.toLocaleString('id-ID')}
                        </td>
                        <td className="py-3 px-3 text-xs text-[#526158] whitespace-nowrap">
                          {s.paymentMethod ? s.paymentMethod.replace('_', ' ') : 'TRANSFER BANK'}
                        </td>
                        <td className="py-3 px-3 text-xs whitespace-nowrap">
                          {s.proofImageUrl ? (
                            <button
                              type="button"
                              onClick={() => setPreviewProofModal(s.proofImageUrl!)}
                              className="inline-flex items-center gap-1 text-xs font-bold text-emerald-800 bg-emerald-50 border border-emerald-200 px-3 py-1 rounded-lg hover:bg-emerald-100 cursor-pointer shadow-2xs"
                            >
                              <IconEye size={14} />
                              Periksa Bukti
                            </button>
                          ) : (
                            <span className="text-xs text-amber-700 font-medium">Tanpa Bukti (Tunai)</span>
                          )}
                        </td>
                        <td className="py-3 px-3 text-right whitespace-nowrap">
                          <div className="inline-flex items-center gap-1.5">
                            <Button
                              variant="primary"
                              size="sm"
                              onClick={() => handleApproveDeposit(s)}
                              className="bg-[#09A46E] hover:bg-[#078559] text-xs py-1 px-3 shadow-xs"
                            >
                              <IconCheck size={14} />
                              Terima & Bukukan
                            </Button>
                            <Button
                              variant="outline"
                              size="sm"
                              onClick={() => setRejectModalItem(s)}
                              className="border-red-300 text-red-700 hover:bg-red-50 text-xs py-1 px-2.5"
                            >
                              Tolak
                            </Button>
                          </div>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>

              {/* Pagination Controls Pending */}
              {totalPendingPages > 1 && (
                <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-3 border-t border-[#DCE3DE]">
                  <div className="text-xs text-[#526158]">
                    Menampilkan <strong>{(pendingPage - 1) * pageSize + 1}</strong> -{' '}
                    <strong>{Math.min(pendingPage * pageSize, totalPending)}</strong> dari{' '}
                    <strong className="text-[#17211C]">{totalPending}</strong> antrean
                  </div>

                  <div className="flex items-center gap-1">
                    <button
                      onClick={() => handlePendingPageChange(1)}
                      disabled={pendingPage === 1}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Pertama"
                    >
                      <ChevronsLeft size={16} />
                    </button>
                    <button
                      onClick={() => handlePendingPageChange(pendingPage - 1)}
                      disabled={pendingPage === 1}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Sebelumnya"
                    >
                      <ChevronLeft size={16} />
                    </button>

                    <div className="flex items-center gap-1 px-1">
                      {pendingPageNumbers.map((p, idx) => {
                        if (p === '...') {
                          return (
                            <span key={`pending-ellipsis-${idx}`} className="px-2 text-stone-400 text-xs">
                              ...
                            </span>
                          )
                        }
                        const pageNum = Number(p)
                        const isCurrent = pageNum === pendingPage
                        return (
                          <button
                            key={pageNum}
                            onClick={() => handlePendingPageChange(pageNum)}
                            className={`min-w-8 h-8 px-2 text-xs font-semibold rounded-lg transition-colors cursor-pointer ${
                              isCurrent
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
                      onClick={() => handlePendingPageChange(pendingPage + 1)}
                      disabled={pendingPage === totalPendingPages}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Berikutnya"
                    >
                      <ChevronRight size={16} />
                    </button>
                    <button
                      onClick={() => handlePendingPageChange(totalPendingPages)}
                      disabled={pendingPage === totalPendingPages}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Terakhir"
                    >
                      <ChevronsRight size={16} />
                    </button>
                  </div>
                </div>
              )}
            </>
          )}
        </div>
      )}

      {/* Modal Catat Simpanan Manual oleh Bendahara */}
      <Modal
        isOpen={isDepositModalOpen}
        onClose={() => setIsDepositModalOpen(false)}
        title="Catat Setoran Simpanan Wajib (Manual)"
        subtitle="Hanya dilakukan oleh Bendahara saat menerima uang langsung"
      >
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-semibold text-[#17211C] mb-1.5">
              Pilih Anggota:
            </label>
            <select
              value={selectedMemberId}
              onChange={(e) => setSelectedMemberId(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-white"
            >
              {activeMembers.map((m) => (
                <option key={m.id} value={m.id}>
                  {m.memberNumber} - {m.fullName}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-xs font-semibold text-[#17211C] mb-1.5">
              Jumlah Bulan Setoran:
            </label>
            <div className="grid grid-cols-4 gap-2">
              {[1, 3, 6, 12].map((m) => (
                <button
                  key={m}
                  type="button"
                  onClick={() => setDepositMonths(m)}
                  className={`py-2 px-3 rounded-xl text-xs font-medium border cursor-pointer transition-all ${
                    depositMonths === m
                      ? 'border-[#075D20] bg-emerald-50 text-[#075D20] font-bold shadow-xs'
                      : 'border-[#DCE3DE] text-[#526158] hover:bg-stone-50'
                  }`}
                >
                  {m} Bulan
                </button>
              ))}
            </div>
          </div>

          <div className="p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-1.5 text-xs">
            <div className="flex justify-between text-[#526158]">
              <span>Tarif per bulan:</span>
              <span className="font-mono tabular-nums">Rp{COOPERATIVE_RULES.MONTHLY_SAVINGS.toLocaleString('id-ID')}</span>
            </div>
            <div className="flex justify-between text-[#526158]">
              <span>Periode:</span>
              <span>{depositMonths} Bulan</span>
            </div>
            <div className="border-t border-[#DCE3DE] pt-2 flex justify-between font-bold text-sm text-[#17211C]">
              <span>Total Diterima:</span>
              <span className="text-[#075D20] font-mono tabular-nums">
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
            <Button variant="primary" size="sm" onClick={handleDeposit}>
              Simpan & Bukukan Kas
            </Button>
          </div>
        </div>
      </Modal>

      {/* Modal Tolak Setoran */}
      <Modal
        isOpen={!!rejectModalItem}
        onClose={() => setRejectModalItem(null)}
        title="Tolak Pengajuan Setoran Simpanan"
        subtitle={`Setoran ${rejectModalItem?.referenceNumber} milik ${rejectModalItem?.memberName}`}
      >
        <div className="space-y-4 text-xs">
          <div>
            <label className="block font-semibold text-[#17211C] mb-1">
              Alasan Penolakan: *
            </label>
            <textarea
              rows={3}
              value={rejectionReason}
              onChange={(e) => setRejectionReason(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-red-300 focus:border-red-500 focus:outline-none"
              placeholder="Jelaskan alasan bukti transfer ditolak..."
              required
            />
          </div>
          <div className="flex justify-end gap-2">
            <Button variant="secondary" size="sm" onClick={() => setRejectModalItem(null)}>
              Batal
            </Button>
            <Button
              variant="primary"
              size="sm"
              onClick={handleExecuteReject}
              className="bg-red-600 hover:bg-red-700 text-white"
            >
              Konfirmasi Penolakan
            </Button>
          </div>
        </div>
      </Modal>

      {/* Modal Preview Bukti Transfer Full Size */}
      <Modal
        isOpen={!!previewProofModal}
        onClose={() => setPreviewProofModal(null)}
        title="Bukti Struk Transfer Pembayaran"
        subtitle="Dokumen sah yang diunggah anggota untuk diverifikasi"
      >
        <div className="space-y-4">
          <div className="max-h-[70vh] overflow-auto rounded-xl border border-[#DCE3DE] bg-stone-100 p-2 flex items-center justify-center">
            {previewProofModal && (
              <img
                src={previewProofModal}
                alt="Bukti Struk Penuh"
                className="max-w-full max-h-[60vh] object-contain rounded-lg"
              />
            )}
          </div>
          <div className="flex justify-end">
            <Button variant="secondary" size="sm" onClick={() => setPreviewProofModal(null)}>
              Tutup Pratinjau
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  )
}
