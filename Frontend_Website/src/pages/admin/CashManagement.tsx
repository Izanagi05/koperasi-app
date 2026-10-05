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
} from '../../components/ui/Icons'
import { hasPermission } from '../../services/rbac'
import { CashTransactionCategory } from '../../types'

export const CashManagement: React.FC = () => {
  const { currentUser, cashTransactions, addCashTransaction } = useApp()

  const [isModalOpen, setIsModalOpen] = useState(false)
  const [type, setType] = useState<'INCOME' | 'EXPENSE'>('INCOME')
  const [category, setCategory] = useState<CashTransactionCategory>('OPERASIONAL_MASUK')
  const [amount, setAmount] = useState<number>(50_000)
  const [description, setDescription] = useState('')
  const [filterType, setFilterType] = useState<'ALL' | 'INCOME' | 'EXPENSE'>('ALL')
  const [searchQuery, setSearchQuery] = useState('')

  const canMutate = hasPermission(currentUser.role, 'cash.create') || currentUser.role === 'ketua'

  const totalIn = cashTransactions
    .filter((c) => c.type === 'INCOME')
    .reduce((sum, c) => sum + c.amount, 0)
  const totalOut = cashTransactions
    .filter((c) => c.type === 'EXPENSE')
    .reduce((sum, c) => sum + c.amount, 0)
  const saldoKas = totalIn - totalOut

  const filteredCash = cashTransactions.filter((c) => {
    if (filterType === 'INCOME' && c.type !== 'INCOME') return false
    if (filterType === 'EXPENSE' && c.type !== 'EXPENSE') return false
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase()
      return (
        c.referenceNumber.toLowerCase().includes(q) ||
        c.description.toLowerCase().includes(q) ||
        c.recordedBy.toLowerCase().includes(q)
      )
    }
    return true
  })

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!description.trim() || amount <= 0) return
    addCashTransaction({
      type,
      category,
      amount,
      date: new Date().toISOString().split('T')[0],
      description,
    })
    setIsModalOpen(false)
    setDescription('')
    setAmount(50_000)
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-6 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <h1 className="text-2xl font-bold text-[#17211C] tracking-tight">Buku Kas & Arus Kas Koperasi</h1>
          <p className="text-xs sm:text-sm text-[#526158] mt-0.5">
            Pencatatan real-time seluruh arus kas masuk, pengeluaran modal pinjaman, dan pendapatan administrasi.
          </p>
        </div>

        {canMutate && (
          <Button
            variant="primary"
            size="sm"
            onClick={() => setIsModalOpen(true)}
            className="flex items-center gap-1.5"
          >
            <IconPlus size={16} />
            Catat Arus Kas Operasional
          </Button>
        )}
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-5">
        <StatCard
          label="Saldo Kas Tunai Saat Ini"
          value={`Rp${saldoKas.toLocaleString('id-ID')}`}
          subValue="Likuiditas kas siap pakai di rekening/brankas"
          variant="highlight"
          icon={<IconCash size={22} />}
        />

        <StatCard
          label="Total Kas Masuk (Inflow)"
          value={`Rp${totalIn.toLocaleString('id-ID')}`}
          subValue="Simpanan pokok, wajib, angsuran, admin"
          trend={{ text: 'Penerimaan tercatat tertib', isPositive: true }}
          icon={<IconArrowDownLeft size={22} className="text-emerald-600" />}
        />

        <StatCard
          label="Total Kas Keluar (Outflow)"
          value={`Rp${totalOut.toLocaleString('id-ID')}`}
          subValue="Pencairan dana pinjaman dan operasional"
          icon={<IconArrowUpRight size={22} className="text-amber-600" />}
        />
      </div>

      {/* Tabel Mutasi Kas */}
      <div className="bg-white rounded-2xl p-6 border border-[#DCE3DE] shadow-xs space-y-4">
        <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
          <h2 className="text-base font-bold text-[#17211C]">
            Jurnal Buku Kas Koperasi ({filteredCash.length})
          </h2>

          <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
            <div className="relative">
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Cari transaksi kas..."
                className="w-full sm:w-52 pl-8 pr-3 py-1.5 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#0B6B4F] focus:outline-none bg-[#F8FAF7]"
              />
              <span className="absolute left-2.5 top-1/2 -translate-y-1/2 text-[#7A857F]">
                <IconSearch size={14} />
              </span>
            </div>

            <div className="flex items-center gap-1 bg-[#F8FAF7] p-1 rounded-xl border border-[#DCE3DE] text-xs">
              <button
                onClick={() => setFilterType('ALL')}
                className={`px-3 py-1.5 rounded-lg font-medium cursor-pointer transition-colors ${
                  filterType === 'ALL'
                    ? 'bg-white text-[#17211C] font-semibold shadow-xs'
                    : 'text-[#526158] hover:text-[#17211C]'
                }`}
              >
                Semua ({cashTransactions.length})
              </button>
              <button
                onClick={() => setFilterType('INCOME')}
                className={`px-3 py-1.5 rounded-lg font-medium cursor-pointer transition-colors ${
                  filterType === 'INCOME'
                    ? 'bg-white text-[#17211C] font-semibold shadow-xs'
                    : 'text-[#526158] hover:text-[#17211C]'
                }`}
              >
                Penerimaan
              </button>
              <button
                onClick={() => setFilterType('EXPENSE')}
                className={`px-3 py-1.5 rounded-lg font-medium cursor-pointer transition-colors ${
                  filterType === 'EXPENSE'
                    ? 'bg-white text-[#17211C] font-semibold shadow-xs'
                    : 'text-[#526158] hover:text-[#17211C]'
                }`}
              >
                Pengeluaran
              </button>
            </div>
          </div>
        </div>

        {filteredCash.length === 0 ? (
          <EmptyState
            icon={<IconCash size={28} />}
            title="Tidak Ada Mutasi Kas"
            description={
              searchQuery
                ? 'Tidak ditemukan catatan arus kas yang cocok dengan kata kunci.'
                : 'Belum ada transaksi kas pada kategori ini.'
            }
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead>
                <tr className="border-b border-[#DCE3DE] text-xs text-[#7A857F] uppercase tracking-wider">
                  <th className="py-2.5 font-medium">No. Bukti Kas</th>
                  <th className="py-2.5 font-medium">Tanggal</th>
                  <th className="py-2.5 font-medium">Kategori Transaksi</th>
                  <th className="py-2.5 font-medium">Uraian / Deskripsi</th>
                  <th className="py-2.5 font-medium">Petugas</th>
                  <th className="py-2.5 font-medium text-right">Nominal (Rp)</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#F0F3EF]">
                {filteredCash.map((c) => {
                  const isIncome = c.type === 'INCOME'
                  return (
                    <tr key={c.id} className="hover:bg-[#F8FAF7] transition-colors">
                      <td className="py-3 font-mono text-xs text-[#0B6B4F] font-semibold">
                        {c.referenceNumber}
                      </td>
                      <td className="py-3 text-xs text-[#526158]">{c.date}</td>
                      <td className="py-3">
                        <Badge variant={isIncome ? 'emerald' : 'danger'} size="sm">
                          {c.category.replace(/_/g, ' ')}
                        </Badge>
                      </td>
                      <td className="py-3 font-medium text-[#17211C] max-w-sm truncate">
                        {c.description}
                      </td>
                      <td className="py-3 text-xs text-[#526158]">{c.recordedBy}</td>
                      <td
                        className={`py-3 text-right font-bold tabular-nums ${
                          isIncome ? 'text-[#0B6B4F]' : 'text-rose-600'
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
        )}
      </div>

      {/* Modal Catat Kas */}
      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title="Catat Transaksi Kas Operasional"
        subtitle="Oleh Bendahara / Kasir Koperasi"
      >
        <form onSubmit={handleSubmit} className="space-y-4 text-xs">
          <div>
            <label className="block font-semibold text-[#17211C] mb-1">Jenis Arus Kas:</label>
            <div className="grid grid-cols-2 gap-2">
              <button
                type="button"
                onClick={() => {
                  setType('INCOME')
                  setCategory('OPERASIONAL_MASUK')
                }}
                className={`py-2 px-3 rounded-xl font-medium border cursor-pointer transition-all ${
                  type === 'INCOME'
                    ? 'border-[#0B6B4F] bg-emerald-50 text-[#0B6B4F] font-bold shadow-xs'
                    : 'border-[#DCE3DE] text-[#526158]'
                }`}
              >
                Pemasukan (Income)
              </button>
              <button
                type="button"
                onClick={() => {
                  setType('EXPENSE')
                  setCategory('OPERASIONAL_KELUAR')
                }}
                className={`py-2 px-3 rounded-xl font-medium border cursor-pointer transition-all ${
                  type === 'EXPENSE'
                    ? 'border-rose-600 bg-rose-50 text-rose-700 font-bold shadow-xs'
                    : 'border-[#DCE3DE] text-[#526158]'
                }`}
              >
                Pengeluaran (Expense)
              </button>
            </div>
          </div>

          <div>
            <label className="block font-semibold text-[#17211C] mb-1">Nominal (Rupiah):</label>
            <input
              type="number"
              min={1000}
              step={1000}
              value={amount}
              onChange={(e) => setAmount(Number(e.target.value))}
              className="w-full px-3 py-2 text-sm font-bold rounded-xl border border-[#DCE3DE] focus:border-[#0B6B4F] focus:outline-none tabular-nums"
              required
            />
          </div>

          <div>
            <label className="block font-semibold text-[#17211C] mb-1">Uraian / Keterangan Transaksi:</label>
            <textarea
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Contoh: Pembelian buku kas dan ATK sekretariat"
              rows={2}
              className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#0B6B4F] focus:outline-none"
              required
            />
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <Button variant="secondary" size="sm" type="button" onClick={() => setIsModalOpen(false)}>
              Batal
            </Button>
            <Button variant="primary" size="sm" type="submit">
              Simpan ke Buku Kas
            </Button>
          </div>
        </form>
      </Modal>
    </div>
  )
}
