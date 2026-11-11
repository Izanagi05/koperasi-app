import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { StatCard } from '../../components/ui/StatCard'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Modal } from '../../components/ui/Modal'
import { EmptyState } from '../../components/ui/EmptyState'
import {
  IconCash,
  IconArrowDownLeft,
  IconArrowUpRight,
  IconPlus,
  IconSearch,
  IconCheck,
} from '../../components/ui/Icons'
import {
  ChevronLeft,
  ChevronRight,
  ChevronsLeft,
  ChevronsRight,
  X,
  Filter,
  Landmark,
  Wallet,
  Eye,
} from 'lucide-react'
import { hasPermission } from '../../services/rbac'
import { CashTransactionCategory, InstallmentPayment } from '../../types'

const formatCategoryLabel = (cat: string): string => {
  const map: Record<string, string> = {
    SIMPANAN_POKOK: 'Simpanan Pokok',
    SIMPANAN_WAJIB: 'Simpanan Wajib',
    SIMPANAN_SUKARELA: 'Simpanan Sukarela',
    ANGSURAN_PINJAMAN: 'Angsuran Pinjaman',
    BIAYA_ADMINISTRASI: 'Jasa & Administrasi',
    DONASI_HIBAH: 'Donasi / Hibah',
    PENCAIRAN_PINJAMAN: 'Pencairan Pinjaman',
    PENARIKAN_SIMPANAN: 'Penarikan Simpanan',
    BIAYA_OPERASIONAL_ATK: 'Operasional ATK',
    BIAYA_OPERASIONAL_KONSUMSI: 'Operasional Konsumsi',
    BIAYA_OPERASIONAL_TRANSPORT: 'Operasional Transport',
    BIAYA_OPERASIONAL_RAPAT: 'Operasional Rapat',
    LAINNYA: 'Lainnya',
  }
  if (map[cat]) return map[cat]
  return cat
    .replace(/_/g, ' ')
    .toLowerCase()
    .replace(/\b\w/g, (char) => char.toUpperCase())
}

export const CashManagement: React.FC = () => {
  const {
    currentUser,
    cashTransactions,
    addCashTransaction,
    recordOperationalExpense,
    installmentPayments,
    verifyInstallmentPayment,
    importLegacyData,
  } = useApp()

  const [activeTab, setActiveTab] = useState<'buku_kas' | 'verifikasi_qris'>('buku_kas')

  // Pagination states
  const [currentPage, setCurrentPage] = useState<number>(1)
  const [pageSize, setPageSize] = useState<number>(10)
  const [jumpPageInput, setJumpPageInput] = useState<string>('')
  const [qrisPage, setQrisPage] = useState<number>(1)
  const tableTopRef = React.useRef<HTMLDivElement>(null)

  // Modal Pengeluaran Operasional Mandiri
  const [isExpenseModalOpen, setIsExpenseModalOpen] = useState(false)
  const [expenseForm, setExpenseForm] = useState({
    category: 'BIAYA_OPERASIONAL_ATK' as CashTransactionCategory,
    amount: 150_000,
    source: 'KAS_TUNAI' as 'KAS_TUNAI' | 'BANK',
    recipientOrVendor: '',
    description: '',
    date: new Date().toISOString().split('T')[0],
  })

  // Modal Pemasukan/Pengeluaran Umum
  const [isGeneralModalOpen, setIsGeneralModalOpen] = useState(false)
  const [type, setType] = useState<'INCOME' | 'EXPENSE'>('INCOME')
  const [category, setCategory] = useState<CashTransactionCategory>('OPERASIONAL_MASUK')
  const [amount, setAmount] = useState<number>(50_000)
  const [description, setDescription] = useState('')

  // Modal Verifikasi Bukti QRIS
  const [selectedProofPayment, setSelectedProofPayment] = useState<InstallmentPayment | null>(null)
  const [rejectionReason, setRejectionReason] = useState('')

  // Modal Impor Saldo Awal
  const [isImportModalOpen, setIsImportModalOpen] = useState(false)
  const [initialCashAmount, setInitialCashAmount] = useState(15_000_000)

  const [filterType, setFilterType] = useState<'ALL' | 'INCOME' | 'EXPENSE'>('ALL')
  const [searchQuery, setSearchQuery] = useState('')

  // Sinkronisasi dengan Sidebar Kiri (Sub-Fitur AdminLayout)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'cash') return
      const { subId } = custom.detail
      if (subId === 'buku_kas') {
        setActiveTab('buku_kas')
        setFilterType('ALL')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'verifikasi_qris') {
        setActiveTab('verifikasi_qris')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'INCOME') {
        setActiveTab('buku_kas')
        setFilterType('INCOME')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'EXPENSE') {
        setActiveTab('buku_kas')
        setFilterType('EXPENSE')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'add_expense') {
        setIsExpenseModalOpen(true)
      } else if (subId === 'add_general') {
        setIsGeneralModalOpen(true)
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [])

  // Two-way sync: Update status active sub-feature di sidebar saat tab/filter berubah
  React.useEffect(() => {
    let subId = activeTab === 'verifikasi_qris' ? 'verifikasi_qris' : 'buku_kas'
    if (activeTab === 'buku_kas') {
      if (filterType === 'INCOME') subId = 'INCOME'
      else if (filterType === 'EXPENSE') subId = 'EXPENSE'
    }
    window.dispatchEvent(
      new CustomEvent('admin-subfeature-sync', {
        detail: { module: 'cash', subId },
      })
    )
  }, [activeTab, filterType])

  const canMutate = hasPermission(currentUser.role, 'cash.create') || currentUser.role === 'ketua'

  const totalIn = cashTransactions
    .filter((c) => c.type === 'INCOME')
    .reduce((sum, c) => sum + c.amount, 0)
  const totalOut = cashTransactions
    .filter((c) => c.type === 'EXPENSE')
    .reduce((sum, c) => sum + c.amount, 0)
  const saldoKas = totalIn - totalOut

  const pendingQrisPayments = installmentPayments.filter(
    (p) => p.status === 'PENDING_VERIFIKASI'
  )

  const filteredCash = cashTransactions.filter((c) => {
    if (filterType === 'INCOME' && c.type !== 'INCOME') return false
    if (filterType === 'EXPENSE' && c.type !== 'EXPENSE') return false
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase()
      return (
        c.referenceNumber.toLowerCase().includes(q) ||
        c.description.toLowerCase().includes(q) ||
        c.recordedBy.toLowerCase().includes(q) ||
        (c.recipientOrVendor && c.recipientOrVendor.toLowerCase().includes(q))
      )
    }
    return true
  })

  // Reset pagination on tab, filter, or search change
  React.useEffect(() => {
    setCurrentPage(1)
    setQrisPage(1)
  }, [activeTab, filterType, searchQuery])

  // Pagination calculations for Cash Transactions
  const totalCashItems = filteredCash.length
  const totalCashPages = Math.max(1, Math.ceil(totalCashItems / pageSize))
  const paginatedCash = filteredCash.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  )

  const cashPageNumbers = React.useMemo(() => {
    if (totalCashPages <= 7) {
      return Array.from({ length: totalCashPages }, (_, i) => i + 1)
    }
    if (currentPage <= 4) {
      return [1, 2, 3, 4, 5, '...', totalCashPages]
    }
    if (currentPage >= totalCashPages - 3) {
      return [1, '...', totalCashPages - 4, totalCashPages - 3, totalCashPages - 2, totalCashPages - 1, totalCashPages]
    }
    return [1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalCashPages]
  }, [currentPage, totalCashPages])

  const handlePageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalCashPages))
    setCurrentPage(valid)
    if (tableTopRef.current) {
      tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handleJumpSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const target = parseInt(jumpPageInput, 10)
    if (!isNaN(target) && target >= 1 && target <= totalCashPages) {
      setCurrentPage(target)
      setJumpPageInput('')
      if (tableTopRef.current) {
        tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
      }
    }
  }

  // Pagination calculations for QRIS / Bank Payments
  const totalQrisItems = installmentPayments.length
  const totalQrisPages = Math.max(1, Math.ceil(totalQrisItems / pageSize))
  const paginatedQris = installmentPayments.slice(
    (qrisPage - 1) * pageSize,
    qrisPage * pageSize
  )

  const qrisPageNumbers = React.useMemo(() => {
    if (totalQrisPages <= 7) {
      return Array.from({ length: totalQrisPages }, (_, i) => i + 1)
    }
    if (qrisPage <= 4) {
      return [1, 2, 3, 4, 5, '...', totalQrisPages]
    }
    if (qrisPage >= totalQrisPages - 3) {
      return [1, '...', totalQrisPages - 4, totalQrisPages - 3, totalQrisPages - 2, totalQrisPages - 1, totalQrisPages]
    }
    return [1, '...', qrisPage - 1, qrisPage, qrisPage + 1, '...', totalQrisPages]
  }, [qrisPage, totalQrisPages])

  const handleQrisPageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalQrisPages))
    setQrisPage(valid)
    if (tableTopRef.current) {
      tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handleExpenseSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!expenseForm.recipientOrVendor || expenseForm.amount <= 0 || !expenseForm.description) return
    recordOperationalExpense(expenseForm)
    setIsExpenseModalOpen(false)
    setExpenseForm({
      category: 'BIAYA_OPERASIONAL_ATK',
      amount: 150_000,
      source: 'KAS_TUNAI',
      recipientOrVendor: '',
      description: '',
      date: new Date().toISOString().split('T')[0],
    })
  }

  const handleGeneralSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!description.trim() || amount <= 0) return
    addCashTransaction({
      type,
      category,
      amount,
      date: new Date().toISOString().split('T')[0],
      description,
    })
    setIsGeneralModalOpen(false)
    setDescription('')
    setAmount(50_000)
  }

  const handleVerifyQris = (isApproved: boolean) => {
    if (!selectedProofPayment) return
    verifyInstallmentPayment(selectedProofPayment.id, isApproved, isApproved ? undefined : rejectionReason)
    setSelectedProofPayment(null)
    setRejectionReason('')
  }

  const handleImportInitialCash = (e: React.FormEvent) => {
    e.preventDefault()
    if (initialCashAmount <= 0) return
    importLegacyData([], initialCashAmount)
    setIsImportModalOpen(false)
  }

  return (
    <div className="space-y-5 w-full">
      {/* Header Bento: Clean & Focused (Aksi dialihkan via Sidebar Kiri) */}
      <div className="bg-white p-5 sm:p-6 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
          <div className="space-y-1">
            <h1 className="text-xl sm:text-2xl font-bold text-stone-900 tracking-tight">
              Buku Kas & Jurnal Operasional
            </h1>
            <p className="text-xs sm:text-sm text-stone-600 max-w-2xl mt-0.5">
              Pencatatan real-time kas masuk, beban operasional kantor, serta verifikasi bukti transfer QRIS dan bank secara akuntabel.
            </p>
          </div>

          <div className="flex items-center gap-3 shrink-0">
            {canMutate && (
              <Button
                variant="outline"
                size="sm"
                onClick={() => setIsImportModalOpen(true)}
                className="border-stone-300 text-stone-700 hover:bg-stone-50 hover:border-stone-400 font-semibold text-xs"
              >
                + Saldo Kas Awal Mitra
              </Button>
            )}
          </div>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4 sm:gap-5 items-stretch">
        <StatCard
          label="Saldo Kas Tunai & Bank"
          value={`Rp${saldoKas.toLocaleString('id-ID')}`}
          subValue="Likuiditas kas siap pakai di rekening bank / kas tunai"
          variant="highlight"
          icon={<IconCash size={22} />}
        />

        <StatCard
          label="Total Kas Masuk (Inflow)"
          value={`Rp${totalIn.toLocaleString('id-ID')}`}
          subValue="Simpanan pokok, wajib, angsuran cicilan, fee admin"
          trend={{ text: 'Penerimaan tercatat tertib', isPositive: true }}
          icon={<IconArrowDownLeft size={22} className="text-emerald-600" />}
        />

        <StatCard
          label="Total Kas Keluar (Outflow)"
          value={`Rp${totalOut.toLocaleString('id-ID')}`}
          subValue="Pencairan pinjaman dan biaya operasional kantor"
          icon={<IconArrowUpRight size={22} className="text-amber-600" />}
        />
      </div>

      {/* Tab 1: Buku Kas */}
      {activeTab === 'buku_kas' && (
        <div ref={tableTopRef} className="bg-white rounded-2xl border border-stone-200/90 shadow-xs overflow-hidden space-y-4 p-6">
          {/* Header Tabel & Kontrol */}
          <div className="flex flex-col md:flex-row items-stretch md:items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              <h2 className="text-base font-bold text-stone-900">
                Catatan Mutasi Buku Kas ({totalCashItems})
              </h2>
              {filterType !== 'ALL' && (
                <div className={`inline-flex items-center gap-1.5 px-3 py-1 rounded-xl text-xs font-semibold border shadow-2xs ${
                  filterType === 'INCOME'
                    ? 'bg-emerald-50 text-emerald-800 border-emerald-200'
                    : 'bg-rose-50 text-rose-800 border-rose-200'
                }`}>
                  <Filter size={12} />
                  <span>Filter: {filterType === 'INCOME' ? 'Kas Masuk (+)' : 'Kas Keluar (-)'}</span>
                  <button
                    onClick={() => setFilterType('ALL')}
                    className="ml-1 p-0.5 hover:bg-black/10 rounded-full cursor-pointer transition-colors"
                    title="Reset filter"
                  >
                    <X size={12} />
                  </button>
                </div>
              )}
            </div>

            <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-3">
              {/* Search */}
              <div className="relative min-w-[240px]">
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Cari transaksi, vendor, atau no ref..."
                  className="w-full pl-9 pr-8 py-2 text-xs rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none bg-white placeholder-stone-400"
                />
                <span className="absolute left-3 top-1/2 -translate-y-1/2 text-stone-400">
                  <IconSearch size={15} />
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

          {totalCashItems === 0 ? (
            <div className="p-8">
              <EmptyState
                icon={<IconCash size={28} />}
                title="Tidak Ada Data Mutasi Kas"
                description={
                  searchQuery || filterType !== 'ALL'
                    ? 'Tidak ditemukan transaksi kas yang cocok dengan kriteria filter Anda.'
                    : 'Belum ada data mutasi kas yang tercatat.'
                }
              />
            </div>
          ) : (
            <>
              <div className="overflow-x-auto rounded-xl border border-stone-200 shadow-2xs">
                <table className="w-full text-left text-sm border-collapse min-w-[980px]">
                  <thead>
                    <tr className="bg-stone-50/90 border-b border-stone-200/80 text-xs font-bold text-stone-600 uppercase tracking-wider">
                      <th className="px-5 py-3.5 w-[14%] whitespace-nowrap">No. Referensi</th>
                      <th className="px-5 py-3.5 w-[11%] whitespace-nowrap">Tanggal</th>
                      <th className="px-5 py-3.5 w-[20%] whitespace-nowrap">Kategori & Sumber</th>
                      <th className="px-5 py-3.5 w-[28%]">Uraian / Vendor Penerima</th>
                      <th className="px-5 py-3.5 w-[12%] whitespace-nowrap">Pencatat</th>
                      <th className="px-5 py-3.5 w-[15%] text-right whitespace-nowrap">Nominal Arus</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-stone-100">
                    {paginatedCash.map((c) => {
                      const isIncome = c.type === 'INCOME'
                      return (
                        <tr key={c.id} className="hover:bg-stone-50/70 transition-colors">
                          <td className="px-5 py-3.5 font-mono text-xs text-stone-600 font-semibold whitespace-nowrap align-middle">
                            {c.referenceNumber}
                          </td>
                          <td className="px-5 py-3.5 text-xs text-stone-500 font-medium whitespace-nowrap align-middle">
                            {c.date}
                          </td>
                          <td className="px-5 py-3.5 align-middle">
                            <div className="flex items-center gap-2">
                              <span
                                className={`w-2 h-2 rounded-full shrink-0 ${
                                  isIncome ? 'bg-emerald-500' : 'bg-rose-500'
                                }`}
                              />
                              <span className="font-semibold text-stone-800 text-xs whitespace-nowrap">
                                {formatCategoryLabel(c.category)}
                              </span>
                            </div>
                            {c.source && (
                              <div className="flex items-center gap-1.5 text-[11px] text-stone-400 font-medium mt-1 pl-4 whitespace-nowrap">
                                {c.source === 'BANK' ? (
                                  <>
                                    <Landmark size={11} className="text-stone-400 shrink-0" />
                                    <span>Rekening Bank</span>
                                  </>
                                ) : (
                                  <>
                                    <Wallet size={11} className="text-stone-400 shrink-0" />
                                    <span>Kas Tunai</span>
                                  </>
                                )}
                              </div>
                            )}
                          </td>
                          <td className="px-5 py-3.5 align-middle">
                            <div className="font-medium text-stone-800 text-xs sm:text-sm leading-snug break-words">
                              {c.description}
                            </div>
                            {c.recipientOrVendor && (
                              <div className="text-[11px] text-stone-400 mt-0.5">
                                Penerima: <span className="text-stone-600 font-medium">{c.recipientOrVendor}</span>
                              </div>
                            )}
                          </td>
                          <td className="px-5 py-3.5 text-xs text-stone-500 font-medium align-middle">
                            <span className="line-clamp-1">{c.recordedBy}</span>
                          </td>
                          <td
                            className={`px-5 py-3.5 text-right font-bold text-sm tabular-nums whitespace-nowrap align-middle ${
                              isIncome ? 'text-emerald-700' : 'text-rose-600'
                            }`}
                          >
                            {isIncome ? '+' : '-'}Rp{c.amount.toLocaleString('id-ID')}
                          </td>
                        </tr>
                      )
                    })}
                  </tbody>
                </table>
              </div>

              {/* Pagination Controls Buku Kas */}
              <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-3 border-t border-[#DCE3DE]">
                <div className="flex items-center gap-3 text-xs text-[#526158]">
                  <span>
                    Menampilkan <strong>{paginatedCash.length > 0 ? (currentPage - 1) * pageSize + 1 : 0}</strong> -{' '}
                    <strong>{Math.min(currentPage * pageSize, totalCashItems)}</strong> dari{' '}
                    <strong className="text-[#17211C]">{totalCashItems}</strong> mutasi
                  </span>

                  {totalCashPages > 5 && (
                    <form onSubmit={handleJumpSubmit} className="flex items-center gap-1.5 ml-2">
                      <span className="text-stone-300">|</span>
                      <span className="text-[11px] text-[#7A857F]">Lompat:</span>
                      <input
                        type="number"
                        min={1}
                        max={totalCashPages}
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
                    {cashPageNumbers.map((p, idx) => {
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
                    disabled={currentPage === totalCashPages}
                    className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                    title="Halaman Berikutnya"
                  >
                    <ChevronRight size={16} />
                  </button>
                  <button
                    onClick={() => handlePageChange(totalCashPages)}
                    disabled={currentPage === totalCashPages}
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

      {/* Tab 2: Verifikasi Pembayaran QRIS / Bank Transfer Anggota */}
      {activeTab === 'verifikasi_qris' && (
        <div ref={tableTopRef} className="bg-white rounded-2xl border border-stone-200/90 shadow-xs overflow-hidden space-y-4 p-6">
          <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
            <div>
              <h2 className="text-base font-bold text-stone-900">
                Antrean Verifikasi Pembayaran Angsuran QRIS / Transfer Bank ({totalQrisItems})
              </h2>
              <p className="text-xs text-stone-600 mt-1 max-w-2xl leading-relaxed">
                Tinjau bukti pembayaran yang diunggah anggota secara mandiri. Setelah diverifikasi sah, dana akan otomatis dicatat ke Buku Kas dan memotong sisa pokok/margin pinjaman anggota.
              </p>
            </div>

            {totalQrisItems > 10 && (
              <div className="flex items-center gap-1.5 text-xs text-[#526158]">
                <span>Baris:</span>
                <div className="inline-flex bg-[#F0F3EF] p-0.5 rounded-lg border border-[#DCE3DE]">
                  {[10, 20, 50].map((limit) => (
                    <button
                      key={limit}
                      type="button"
                      onClick={() => {
                        setPageSize(limit)
                        setQrisPage(1)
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

          {totalQrisItems === 0 ? (
            <div className="p-8">
              <EmptyState
                icon={<IconCheck size={28} />}
                title="Tidak Ada Pembayaran QRIS"
                description="Belum ada transaksi pembayaran angsuran mandiri yang diajukan oleh anggota."
              />
            </div>
          ) : (
            <>
              <div className="overflow-x-auto rounded-xl border border-stone-200 shadow-2xs">
                <table className="w-full text-left text-sm border-collapse min-w-[1020px]">
                  <thead>
                    <tr className="bg-stone-50/90 border-b border-stone-200/80 text-xs font-bold text-stone-600 uppercase tracking-wider">
                      <th className="px-5 py-3.5 w-[14%] whitespace-nowrap">No. Pembayaran</th>
                      <th className="px-5 py-3.5 w-[20%]">Nama Anggota</th>
                      <th className="px-5 py-3.5 w-[16%]">Metode & Nominal</th>
                      <th className="px-5 py-3.5 w-[13%] whitespace-nowrap">Waktu Submit</th>
                      <th className="px-5 py-3.5 w-[12%] whitespace-nowrap">Bukti Bayar</th>
                      <th className="px-5 py-3.5 w-[13%]">Status Verifikasi</th>
                      <th className="px-5 py-3.5 w-[12%] text-right whitespace-nowrap">Aksi Bendahara</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-stone-100">
                    {paginatedQris.map((p) => {
                      const isPending = p.status === 'PENDING_VERIFIKASI'
                      return (
                        <tr key={p.id} className="hover:bg-stone-50/70 transition-colors">
                          <td className="px-5 py-3.5 font-mono text-xs text-stone-600 font-semibold whitespace-nowrap align-middle">
                            {p.paymentNumber}
                          </td>
                          <td className="px-5 py-3.5 align-middle">
                            <div className="font-semibold text-stone-800 text-xs sm:text-sm break-words">{p.memberName}</div>
                            <div className="text-[11px] text-stone-400 font-mono mt-0.5">ID: {p.loanId}</div>
                          </td>
                          <td className="px-5 py-3.5 align-middle whitespace-nowrap">
                            <div className="font-bold text-stone-900 text-sm tabular-nums">
                              Rp{p.amount.toLocaleString('id-ID')}
                            </div>
                            <div className="text-[11px] text-stone-400 font-medium mt-0.5">
                              {p.method.replace(/_/g, ' ')}
                            </div>
                          </td>
                          <td className="px-5 py-3.5 text-xs text-stone-500 font-medium whitespace-nowrap align-middle">
                            {p.submittedAt}
                          </td>
                          <td className="px-5 py-3.5 whitespace-nowrap align-middle">
                            {p.proofImage ? (
                              <button
                                type="button"
                                onClick={() => setSelectedProofPayment(p)}
                                className="inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-medium text-stone-700 hover:text-stone-900 bg-stone-50 hover:bg-stone-100 rounded-lg border border-stone-200 cursor-pointer transition-colors"
                              >
                                <Eye size={13} className="text-stone-500" />
                                <span>Lihat Bukti</span>
                              </button>
                            ) : (
                              <span className="text-xs text-stone-400 font-mono">-</span>
                            )}
                          </td>
                          <td className="px-5 py-3.5 align-middle">
                            <Badge
                              variant={
                                p.status === 'TERVERIFIKASI'
                                  ? 'success'
                                  : p.status === 'DITOLAK'
                                  ? 'danger'
                                  : 'warning'
                              }
                              size="sm"
                            >
                              {p.status === 'TERVERIFIKASI'
                                ? 'Terverifikasi'
                                : p.status === 'DITOLAK'
                                ? 'Ditolak'
                                : 'Menunggu'}
                            </Badge>
                            {p.rejectionReason && (
                              <div className="text-[11px] text-rose-600 mt-1 font-medium leading-tight break-words">
                                {p.rejectionReason}
                              </div>
                            )}
                          </td>
                          <td className="px-5 py-3.5 text-right whitespace-nowrap align-middle">
                            {isPending ? (
                              <Button
                                variant="outline"
                                size="sm"
                                onClick={() => setSelectedProofPayment(p)}
                                className="text-xs border-stone-300 text-stone-700 hover:bg-stone-50 font-semibold"
                              >
                                Tinjau
                              </Button>
                            ) : (
                              <span className="text-xs text-stone-400 font-medium">
                                {p.verifiedBy || '-'}
                              </span>
                            )}
                          </td>
                        </tr>
                      )
                    })}
                  </tbody>
                </table>
              </div>

              {/* Pagination Controls QRIS */}
              {totalQrisPages > 1 && (
                <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-3 border-t border-[#DCE3DE]">
                  <div className="text-xs text-[#526158]">
                    Menampilkan <strong>{(qrisPage - 1) * pageSize + 1}</strong> -{' '}
                    <strong>{Math.min(qrisPage * pageSize, totalQrisItems)}</strong> dari{' '}
                    <strong className="text-[#17211C]">{totalQrisItems}</strong> antrean
                  </div>

                  <div className="flex items-center gap-1">
                    <button
                      onClick={() => handleQrisPageChange(1)}
                      disabled={qrisPage === 1}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Pertama"
                    >
                      <ChevronsLeft size={16} />
                    </button>
                    <button
                      onClick={() => handleQrisPageChange(qrisPage - 1)}
                      disabled={qrisPage === 1}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Sebelumnya"
                    >
                      <ChevronLeft size={16} />
                    </button>

                    <div className="flex items-center gap-1 px-1">
                      {qrisPageNumbers.map((p, idx) => {
                        if (p === '...') {
                          return (
                            <span key={`qris-ellipsis-${idx}`} className="px-2 text-stone-400 text-xs">
                              ...
                            </span>
                          )
                        }
                        const pageNum = Number(p)
                        const isCurrent = pageNum === qrisPage
                        return (
                          <button
                            key={pageNum}
                            onClick={() => handleQrisPageChange(pageNum)}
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
                      onClick={() => handleQrisPageChange(qrisPage + 1)}
                      disabled={qrisPage === totalQrisPages}
                      className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                      title="Halaman Berikutnya"
                    >
                      <ChevronRight size={16} />
                    </button>
                    <button
                      onClick={() => handleQrisPageChange(totalQrisPages)}
                      disabled={qrisPage === totalQrisPages}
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

      {/* Modal Tinjau & Verifikasi Bukti QRIS */}
      <Modal
        isOpen={!!selectedProofPayment}
        onClose={() => setSelectedProofPayment(null)}
        title="Verifikasi Bukti Pembayaran QRIS"
        subtitle={
          selectedProofPayment
            ? `${selectedProofPayment.memberName} - Rp${selectedProofPayment.amount.toLocaleString('id-ID')} (${selectedProofPayment.method})`
            : ''
        }
      >
        {selectedProofPayment && (
          <div className="space-y-4 text-xs">
            <div className="rounded-xl overflow-hidden border border-stone-200 bg-stone-900/5 flex items-center justify-center p-3">
              <img
                src={selectedProofPayment.proofImage || 'https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=500&fit=crop'}
                alt="Bukti Transfer QRIS"
                className="max-h-80 object-contain rounded-lg shadow-sm"
              />
            </div>

            <div className="p-4 bg-stone-50 rounded-xl space-y-1.5 text-xs border border-stone-200/80">
              <div className="flex justify-between">
                <span className="text-stone-500">Anggota Pemohon:</span>
                <strong className="text-stone-900 font-semibold">{selectedProofPayment.memberName}</strong>
              </div>
              <div className="flex justify-between">
                <span className="text-stone-500">Nominal Transfer:</span>
                <strong className="text-emerald-700 font-bold text-sm tabular-nums">Rp{selectedProofPayment.amount.toLocaleString('id-ID')}</strong>
              </div>
              <div className="flex justify-between">
                <span className="text-stone-500">Metode & ID Pinjaman:</span>
                <span className="font-mono text-stone-700">{selectedProofPayment.method} ({selectedProofPayment.loanId})</span>
              </div>
              <div className="flex justify-between">
                <span className="text-stone-500">Waktu Pengajuan:</span>
                <span className="text-stone-700 font-medium">{selectedProofPayment.submittedAt}</span>
              </div>
              {selectedProofPayment.notes && (
                <div className="pt-1.5 border-t border-stone-200/60 text-stone-600 italic">
                  "{selectedProofPayment.notes}"
                </div>
              )}
            </div>

            {selectedProofPayment.status === 'PENDING_VERIFIKASI' ? (
              <div className="space-y-3 pt-3 border-t border-stone-200/70">
                <div>
                  <label className="block text-xs font-semibold text-stone-700 mb-1">
                    Alasan Penolakan <span className="font-normal text-stone-400">(Hanya jika transfer tidak sah/belum masuk)</span>:
                  </label>
                  <input
                    type="text"
                    value={rejectionReason}
                    onChange={(e) => setRejectionReason(e.target.value)}
                    placeholder="Contoh: Dana belum masuk mutasi rekening / struk tidak terbaca"
                    className="w-full px-3.5 py-2 rounded-xl border border-stone-200 text-xs focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none"
                  />
                </div>

                <div className="flex justify-end gap-2.5 pt-1">
                  <Button
                    variant="outline"
                    size="sm"
                    onClick={() => handleVerifyQris(false)}
                    className="border-rose-300 text-rose-700 hover:bg-rose-50 font-semibold"
                  >
                    Tolak Pembayaran
                  </Button>
                  <Button
                    variant="primary"
                    size="sm"
                    onClick={() => handleVerifyQris(true)}
                    className="bg-emerald-800 hover:bg-emerald-900 font-semibold shadow-xs"
                  >
                    ✓ Konfirmasi Dana Masuk & Sahkan
                  </Button>
                </div>
              </div>
            ) : (
              <div className="flex justify-end pt-2">
                <Button variant="secondary" size="sm" onClick={() => setSelectedProofPayment(null)}>
                  Tutup
                </Button>
              </div>
            )}
          </div>
        )}
      </Modal>

      {/* Modal Catat Pengeluaran Operasional Non-Anggota */}
      <Modal
        isOpen={isExpenseModalOpen}
        onClose={() => setIsExpenseModalOpen(false)}
        title="Catat Pengeluaran Beban Operasional Non-Anggota"
        subtitle="Formulir khusus Bendahara untuk mencatat beban biaya kantor, utilitas, ATK, dan perawatan"
      >
        <form onSubmit={handleExpenseSubmit} className="space-y-4 text-xs">
          <div>
            <label className="block font-semibold text-stone-800 mb-1.5">Kategori Beban Operasional: *</label>
            <select
              value={expenseForm.category}
              onChange={(e) => setExpenseForm({ ...expenseForm, category: e.target.value as any })}
              className="w-full px-3.5 py-2.5 rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none bg-white text-stone-800 font-medium"
            >
              <option value="BIAYA_OPERASIONAL_ATK">ATK & Perlengkapan Kantor</option>
              <option value="BIAYA_OPERASIONAL_LISTRIK_AIR">Listrik, Air & Internet</option>
              <option value="BIAYA_OPERASIONAL_SEWA">Sewa Tempat / Kantor</option>
              <option value="BIAYA_OPERASIONAL_PERAWATAN">Perawatan Gedung & Aset Fisik</option>
              <option value="BIAYA_OPERASIONAL_LAINNYA">Konsumsi Rapat / Biaya Jasa Lainnya</option>
            </select>
          </div>

          <div className="grid grid-cols-2 gap-3.5">
            <div>
              <label className="block font-semibold text-stone-800 mb-1.5">Nominal Biaya (Rp): *</label>
              <input
                type="number"
                min={1000}
                step={1000}
                required
                value={expenseForm.amount}
                onChange={(e) => setExpenseForm({ ...expenseForm, amount: Number(e.target.value) })}
                className="w-full px-3.5 py-2 font-bold text-sm rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none tabular-nums"
              />
            </div>
            <div>
              <label className="block font-semibold text-stone-800 mb-1.5">Tanggal Pengeluaran: *</label>
              <input
                type="date"
                required
                value={expenseForm.date}
                onChange={(e) => setExpenseForm({ ...expenseForm, date: e.target.value })}
                className="w-full px-3.5 py-2 rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none text-stone-800 font-medium"
              />
            </div>
          </div>

          <div>
            <label className="block font-semibold text-stone-800 mb-1.5">Sumber Pengeluaran Kas: *</label>
            <div className="grid grid-cols-2 gap-2.5">
              <button
                type="button"
                onClick={() => setExpenseForm({ ...expenseForm, source: 'KAS_TUNAI' })}
                className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                  expenseForm.source === 'KAS_TUNAI'
                    ? 'border-emerald-700 bg-emerald-50 text-emerald-900 font-semibold ring-1 ring-emerald-700/40 shadow-2xs'
                    : 'border-stone-200 bg-white text-stone-600 hover:border-stone-300'
                }`}
              >
                <div className="font-bold">💵 Kas Tunai Brankas</div>
                <div className="text-[11px] text-stone-500 mt-0.5">Dibayar fisik di kantor</div>
              </button>
              <button
                type="button"
                onClick={() => setExpenseForm({ ...expenseForm, source: 'BANK' })}
                className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                  expenseForm.source === 'BANK'
                    ? 'border-emerald-700 bg-emerald-50 text-emerald-900 font-semibold ring-1 ring-emerald-700/40 shadow-2xs'
                    : 'border-stone-200 bg-white text-stone-600 hover:border-stone-300'
                }`}
              >
                <div className="font-bold">🏦 Rekening Bank Koperasi</div>
                <div className="text-[11px] text-stone-500 mt-0.5">Transfer bank / Giro</div>
              </button>
            </div>
          </div>

          <div>
            <label className="block font-semibold text-stone-800 mb-1.5">Penerima Dana / Vendor Toko: *</label>
            <input
              type="text"
              required
              value={expenseForm.recipientOrVendor}
              onChange={(e) => setExpenseForm({ ...expenseForm, recipientOrVendor: e.target.value })}
              placeholder="Contoh: Toko Buku Gramedia / PT PLN Persero"
              className="w-full px-3.5 py-2 rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none"
            />
          </div>

          <div>
            <label className="block font-semibold text-stone-800 mb-1.5">Deskripsi & Keperluan: *</label>
            <textarea
              required
              rows={2}
              value={expenseForm.description}
              onChange={(e) => setExpenseForm({ ...expenseForm, description: e.target.value })}
              placeholder="Contoh: Pembelian tinta printer, kertas A4 5 rim, dan buku kas folio"
              className="w-full px-3.5 py-2 rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none"
            />
          </div>

          <div className="flex justify-end gap-2.5 pt-3 border-t border-stone-100">
            <Button variant="secondary" size="sm" type="button" onClick={() => setIsExpenseModalOpen(false)}>
              Batal
            </Button>
            <Button variant="primary" size="sm" type="submit" className="bg-rose-700 hover:bg-rose-800 text-white font-semibold shadow-xs">
              Simpan Pengeluaran (Rp{expenseForm.amount.toLocaleString('id-ID')})
            </Button>
          </div>
        </form>
      </Modal>

      {/* Modal Saldo Awal Mitra */}
      <Modal
        isOpen={isImportModalOpen}
        onClose={() => setIsImportModalOpen(false)}
        title="Pencatatan Saldo Awal Keuangan Mitra"
        subtitle="Masukkan saldo kas awal yang telah dimiliki mitra koperasi sebelum sistem ini dibuat"
      >
        <form onSubmit={handleImportInitialCash} className="space-y-4 text-xs">
          <div>
            <label className="block font-semibold text-stone-800 mb-1.5">Nominal Saldo Awal (Rp):</label>
            <input
              type="number"
              min={1000000}
              step={500000}
              required
              value={initialCashAmount}
              onChange={(e) => setInitialCashAmount(Number(e.target.value))}
              className="w-full px-3.5 py-2.5 text-base font-bold rounded-xl border border-stone-200 focus:border-emerald-700 focus:ring-1 focus:ring-emerald-700/20 focus:outline-none tabular-nums"
            />
            <p className="text-[11px] text-stone-500 mt-1.5">
              Saldo ini akan dicatat ke arus kas masuk sebagai modal awal kas/bank koperasi mitra.
            </p>
          </div>

          <div className="flex justify-end gap-2.5 pt-3 border-t border-stone-100">
            <Button variant="secondary" size="sm" type="button" onClick={() => setIsImportModalOpen(false)}>
              Batal
            </Button>
            <Button variant="primary" size="sm" type="submit" className="bg-emerald-800 hover:bg-emerald-900 font-semibold shadow-xs">
              Simpan Saldo Awal
            </Button>
          </div>
        </form>
      </Modal>
    </div>
  )
}
