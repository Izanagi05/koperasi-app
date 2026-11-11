import React, { useEffect, useMemo, useRef, useState } from 'react'
import {
  ArrowDownLeft,
  ArrowRight,
  ArrowUpRight,
  BookOpen,
  Coins,
  CornerDownLeft,
  LayoutGrid,
  Search,
  Settings,
  Sparkles,
  Users,
  Wallet,
  X,
} from 'lucide-react'
import { useApp } from '../../context/AppContext'

export interface GlobalSearchMenuItem {
  id: string
  label: string
  shortLabel: string
  icon: React.ReactNode
  badgeCount?: number
}

interface GlobalSearchModalProps {
  isOpen: boolean
  onClose: () => void
  menuItems: GlobalSearchMenuItem[]
  currentModule: string
  onNavigate: (moduleId: string) => void
  onOpenProfile: () => void
}

type ResultCategory = 'modules' | 'members' | 'loans' | 'savings' | 'cash'
type FilterKey = 'all' | ResultCategory

interface ResultItem {
  key: string
  category: ResultCategory
  title: string
  subtitle: React.ReactNode
  icon: React.ReactNode
  iconClass: string
  trailing?: React.ReactNode
  target: string
}

const CATEGORY_META: Record<ResultCategory, { label: string; icon: React.ReactNode }> = {
  modules: { label: 'Modul Navigasi', icon: <LayoutGrid size={13} /> },
  members: { label: 'Data Anggota', icon: <Users size={13} /> },
  loans: { label: 'Pinjaman & Pembiayaan', icon: <Coins size={13} /> },
  savings: { label: 'Simpanan Anggota', icon: <Wallet size={13} /> },
  cash: { label: 'Buku Kas & Jurnal', icon: <BookOpen size={13} /> },
}

const formatRupiah = (n: number) => `Rp ${Number(n || 0).toLocaleString('id-ID')}`

/** Highlight teks yang cocok dengan kata kunci pencarian */
const Highlight: React.FC<{ text: string; query: string }> = ({ text, query }) => {
  if (!query) return <>{text}</>
  const idx = text.toLowerCase().indexOf(query)
  if (idx === -1) return <>{text}</>
  return (
    <>
      {text.slice(0, idx)}
      <mark className="bg-[#E8F7F1] text-[#09A46E] font-bold px-0.5 rounded">
        {text.slice(idx, idx + query.length)}
      </mark>
      {text.slice(idx + query.length)}
    </>
  )
}

export const GlobalSearchModal: React.FC<GlobalSearchModalProps> = ({
  isOpen,
  onClose,
  menuItems,
  currentModule,
  onNavigate,
  onOpenProfile,
}) => {
  const { members, loans, savings, cashTransactions } = useApp()
  const [query, setQuery] = useState('')
  const [filter, setFilter] = useState<FilterKey>('all')
  const [activeIndex, setActiveIndex] = useState(0)
  const inputRef = useRef<HTMLInputElement>(null)
  const listRef = useRef<HTMLDivElement>(null)

  const q = query.trim().toLowerCase()

  // Reset state saat modal dibuka
  useEffect(() => {
    if (isOpen) {
      setQuery('')
      setFilter('all')
      setActiveIndex(0)
      setTimeout(() => inputRef.current?.focus(), 40)
    }
  }, [isOpen])

  // Hasil pencarian yang dikelompokkan
  const grouped = useMemo<Record<ResultCategory, ResultItem[]>>(() => {
    const empty: Record<ResultCategory, ResultItem[]> = {
      modules: [],
      members: [],
      loans: [],
      savings: [],
      cash: [],
    }
    if (!q) return empty

    const has = (v?: string | null) => !!v && v.toLowerCase().includes(q)

    // 1. Modul Navigasi
    empty.modules = menuItems
      .filter((m) => has(m.label) || has(m.shortLabel) || has(m.id))
      .map((m) => ({
        key: `mod-${m.id}`,
        category: 'modules',
        title: m.label,
        subtitle: `Buka modul ${m.shortLabel}`,
        icon: m.icon,
        iconClass: 'bg-[#E8F7F1] text-[#09A46E]',
        target: m.id,
      }))

    // 2. Data Anggota
    empty.members = members
      .filter((m) => has(m.fullName) || has(m.memberNumber) || has(m.nik) || has(m.phone))
      .slice(0, 6)
      .map((m) => ({
        key: `mem-${m.id}`,
        category: 'members',
        title: m.fullName,
        subtitle: (
          <span className="flex items-center gap-1.5 font-mono text-[11px]">
            <span className="text-[#09A46E] font-bold">{m.memberNumber || 'No-ID'}</span>
            <span className="text-[#D1D5DB]">•</span>
            <span className="text-[#6B7280]">NIK: {m.nik}</span>
          </span>
        ),
        icon: <span className="text-xs font-bold">{m.fullName.charAt(0).toUpperCase()}</span>,
        iconClass: 'bg-[#E8F7F1] text-[#09A46E] rounded-full',
        trailing: (
          <span
            className={`text-[10px] font-bold px-2 py-0.5 rounded-full ${
              m.status === 'ACTIVE'
                ? 'bg-[#E8F7F1] text-[#09A46E]'
                : 'bg-amber-50 text-amber-700'
            }`}
          >
            {m.status === 'ACTIVE' ? 'Aktif' : 'Calon'}
          </span>
        ),
        target: 'members',
      }))

    // 3. Pinjaman & Pembiayaan
    empty.loans = loans
      .filter((l) => has(l.loanNumber) || has(l.memberName))
      .slice(0, 6)
      .map((l) => ({
        key: `loan-${l.id}`,
        category: 'loans',
        title: l.memberName,
        subtitle: (
          <span className="flex items-center gap-1.5 font-mono text-[11px]">
            <span className="text-[#09A46E] font-bold">{l.loanNumber}</span>
            <span className="text-[#D1D5DB]">•</span>
            <span className="text-[#6B7280]">{formatRupiah(l.principalAmount)}</span>
          </span>
        ),
        icon: <Coins size={16} />,
        iconClass: 'bg-blue-50 text-blue-600',
        trailing: (
          <span className="text-[10px] font-bold font-mono px-2 py-0.5 rounded-full bg-[#F2F6F4] text-[#526158]">
            {l.status}
          </span>
        ),
        target: 'loans',
      }))

    // 4. Simpanan Anggota
    empty.savings = savings
      .filter((s) => has(s.referenceNumber) || has(s.memberName) || has(s.memberNumber))
      .slice(0, 6)
      .map((s) => ({
        key: `sav-${s.id}`,
        category: 'savings',
        title: `${s.memberName} · ${s.type}`,
        subtitle: (
          <span className="flex items-center gap-1.5 font-mono text-[11px]">
            <span className="text-[#09A46E] font-bold">{s.referenceNumber}</span>
            <span className="text-[#D1D5DB]">•</span>
            <span className="text-[#6B7280]">{formatRupiah(s.amount)}</span>
          </span>
        ),
        icon: <Wallet size={16} />,
        iconClass: 'bg-[#E8F7F1] text-[#09A46E]',
        trailing: (
          <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-[#E8F7F1] text-[#09A46E]">
            {s.status || 'BERHASIL'}
          </span>
        ),
        target: 'savings',
      }))

    // 5. Buku Kas & Jurnal
    empty.cash = (cashTransactions || [])
      .filter((c) => has(c.referenceNumber) || has(c.description) || has(c.recipientOrVendor))
      .slice(0, 6)
      .map((c) => {
        const isIncome = c.type === 'INCOME'
        return {
          key: `cash-${c.id}`,
          category: 'cash',
          title: c.description,
          subtitle: (
            <span className="flex items-center gap-1.5 font-mono text-[11px]">
              <span className="font-bold text-[#17211C]">{c.referenceNumber}</span>
              {c.recipientOrVendor && (
                <>
                  <span className="text-[#D1D5DB]">•</span>
                  <span className="text-[#6B7280] truncate">{c.recipientOrVendor}</span>
                </>
              )}
            </span>
          ),
          icon: isIncome ? <ArrowDownLeft size={16} /> : <ArrowUpRight size={16} />,
          iconClass: isIncome ? 'bg-[#E8F7F1] text-[#09A46E]' : 'bg-red-50 text-red-600',
          trailing: (
            <span
              className={`text-[11px] font-bold font-mono px-2 py-0.5 rounded-lg ${
                isIncome ? 'bg-[#E8F7F1] text-[#09A46E]' : 'bg-red-50 text-red-700'
              }`}
            >
              {isIncome ? '+' : '−'}
              {formatRupiah(c.amount)}
            </span>
          ),
          target: 'cash',
        }
      })

    return empty
  }, [q, menuItems, members, loans, savings, cashTransactions])

  const categoryOrder: ResultCategory[] = ['modules', 'members', 'loans', 'savings', 'cash']
  const visibleCategories = categoryOrder.filter(
    (c) => grouped[c].length > 0 && (filter === 'all' || filter === c)
  )
  const flatResults = visibleCategories.flatMap((c) => grouped[c])
  const totalCount = categoryOrder.reduce((sum, c) => sum + grouped[c].length, 0)

  useEffect(() => {
    setActiveIndex(0)
  }, [q, filter])

  // Scroll otomatis item aktif saat navigasi keyboard
  useEffect(() => {
    const el = listRef.current?.querySelector<HTMLElement>(`[data-index="${activeIndex}"]`)
    el?.scrollIntoView({ block: 'nearest' })
  }, [activeIndex])

  const openItem = (item: ResultItem) => {
    onNavigate(item.target)
    onClose()
  }

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (!flatResults.length) return
    if (e.key === 'ArrowDown') {
      e.preventDefault()
      setActiveIndex((i) => (i + 1) % flatResults.length)
    } else if (e.key === 'ArrowUp') {
      e.preventDefault()
      setActiveIndex((i) => (i - 1 + flatResults.length) % flatResults.length)
    } else if (e.key === 'Enter') {
      e.preventDefault()
      const item = flatResults[activeIndex]
      if (item) openItem(item)
    }
  }

  if (!isOpen) return null

  const filterChips: { key: FilterKey; label: string; count: number }[] = [
    { key: 'all', label: 'Semua', count: totalCount },
    ...categoryOrder.map((c) => ({
      key: c as FilterKey,
      label: CATEGORY_META[c].label,
      count: grouped[c].length,
    })),
  ]

  let runningIndex = -1

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Pencarian Global"
      className="fixed inset-0 z-50 flex items-start justify-center pt-10 sm:pt-16 p-3 sm:p-4"
    >
      {/* Backdrop konsisten dengan seluruh Modal Dashboard */}
      <div
        className="fixed inset-0 bg-black/50 backdrop-blur-[2px] transition-opacity"
        onClick={onClose}
        aria-hidden="true"
      />

      {/* Modal Container: Bersih, Konsisten dengan Card Dashboard (border #DCE3DE, rounded-2xl, bg-white) */}
      <div
        className="relative w-full max-w-2xl bg-white rounded-2xl shadow-2xl border border-[#DCE3DE] flex flex-col overflow-hidden max-h-[86vh] z-10 outline-none animate-in fade-in zoom-in-95 duration-150"
        onClick={(e) => e.stopPropagation()}
        onKeyDown={handleKeyDown}
      >
        {/* ─── 1. Modal Top Bar (Gaya Header Dashboard #F8FAF7) ─── */}
        <div className="px-4 sm:px-6 py-3.5 border-b border-[#DCE3DE] bg-[#F8FAF7] flex items-center justify-between shrink-0">
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="w-8 h-8 rounded-xl bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center shrink-0 border border-[#09A46E]/20">
              <Search size={16} />
            </div>
            <div className="min-w-0">
              <h3 className="text-sm sm:text-base font-bold text-[#17211C] leading-snug truncate">
                Pencarian Terpadu Koperasi
              </h3>
              <p className="text-[11px] text-[#526158] leading-tight truncate">
                Akses instan modul, anggota, pinjaman, simpanan & kas
              </p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="w-8 h-8 rounded-xl text-[#7A857F] hover:text-[#17211C] hover:bg-stone-200/60 flex items-center justify-center transition-colors cursor-pointer shrink-0"
            title="Tutup (ESC)"
            aria-label="Tutup pencarian"
          >
            <X size={16} />
          </button>
        </div>

        {/* ─── 2. Search Input Bar ─── */}
        <div className="px-4 sm:px-6 py-3 bg-white border-b border-[#E4EDE8] flex items-center gap-3 shrink-0">
          <Search size={18} className="text-[#09A46E] shrink-0" />
          <input
            ref={inputRef}
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Ketik nama anggota, NIK, nomor pinjaman, atau referensi kas..."
            className="flex-1 min-w-0 bg-transparent text-sm sm:text-[15px] font-semibold text-[#17211C] placeholder:text-[#9CA3AF] placeholder:font-normal focus:outline-hidden py-1"
          />
          {query ? (
            <button
              onClick={() => {
                setQuery('')
                inputRef.current?.focus()
              }}
              className="w-6 h-6 rounded-full bg-[#F2F6F4] hover:bg-[#E4EDE8] text-[#526158] flex items-center justify-center cursor-pointer transition-colors shrink-0"
              title="Hapus ketikan"
            >
              <X size={12} />
            </button>
          ) : (
            <kbd className="hidden sm:inline-flex items-center px-2 py-0.5 rounded-md bg-[#F8FAF7] border border-[#DCE3DE] text-[10px] font-mono font-bold text-[#6B7280] shrink-0">
              ESC
            </kbd>
          )}
        </div>

        {/* ─── 3. Filter Chips (Gaya Tab Pill Navbar Dashboard) ─── */}
        {q && (
          <div className="px-4 sm:px-6 py-2.5 bg-[#F8FAF7] border-b border-[#E4EDE8] flex items-center gap-1.5 overflow-x-auto no-scrollbar shrink-0">
            {filterChips.map((chip) => {
              const active = filter === chip.key
              const disabled = chip.key !== 'all' && chip.count === 0
              return (
                <button
                  key={chip.key}
                  disabled={disabled}
                  onClick={() => setFilter(chip.key)}
                  className={`px-3 py-1 rounded-full text-xs font-semibold whitespace-nowrap flex items-center gap-1.5 transition-all cursor-pointer ${
                    active
                      ? 'bg-[#09A46E] text-white font-bold shadow-xs shadow-[#09A46E]/20'
                      : disabled
                      ? 'text-[#9CA3AF] opacity-50 cursor-not-allowed'
                      : 'bg-white text-[#526158] hover:text-[#17211C] hover:bg-[#E8F7F1] border border-[#DCE3DE]'
                  }`}
                >
                  <span>{chip.label}</span>
                  <span
                    className={`min-w-4 h-4 px-1 rounded-full text-[9px] font-bold flex items-center justify-center ${
                      active ? 'bg-white text-[#09A46E]' : 'bg-[#F2F6F4] text-[#6B7280]'
                    }`}
                  >
                    {chip.count}
                  </span>
                </button>
              )
            })}
          </div>
        )}

        {/* ─── 4. Modal Body / Results Content ─── */}
        <div ref={listRef} className="flex-1 overflow-y-auto px-4 sm:px-6 py-4 space-y-4 bg-white">
          {!q ? (
            /* Tampilan Awal: Akses Cepat Modul & Aksi Profil */
            <div className="space-y-4">
              <div>
                <div className="flex items-center justify-between mb-2.5 px-0.5">
                  <div className="flex items-center gap-2">
                    <span className="w-1 h-3.5 rounded-full bg-[#09A46E]" />
                    <h4 className="text-xs font-bold uppercase tracking-wider text-[#526158]">
                      Akses Cepat Modul Utama
                    </h4>
                  </div>
                  <span className="text-[11px] font-bold text-[#09A46E] bg-[#E8F7F1] px-2 py-0.5 rounded-full border border-[#09A46E]/20">
                    {menuItems.length} Modul
                  </span>
                </div>

                <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                  {menuItems.map((item) => {
                    const active = currentModule === item.id
                    return (
                      <button
                        key={item.id}
                        onClick={() => {
                          onNavigate(item.id)
                          onClose()
                        }}
                        className={`p-2.5 rounded-xl border text-left transition-all cursor-pointer flex items-center gap-2.5 min-w-0 ${
                          active
                            ? 'bg-[#E8F7F1] border-[#09A46E] text-[#09A46E] font-bold shadow-xs'
                            : 'bg-white border-[#E4EDE8] hover:border-[#09A46E]/40 hover:bg-[#F8FAF7] text-[#17211C]'
                        }`}
                      >
                        <div
                          className={`w-8 h-8 rounded-lg flex items-center justify-center shrink-0 transition-colors ${
                            active
                              ? 'bg-[#09A46E] text-white'
                              : 'bg-[#F2F6F4] text-[#09A46E]'
                          }`}
                        >
                          {item.icon}
                        </div>
                        <div className="min-w-0 flex-1">
                          <div className={`text-xs font-bold truncate ${active ? 'text-[#09A46E]' : 'text-[#17211C]'}`}>
                            {item.shortLabel}
                          </div>
                          <div className="text-[10px] text-[#6B7280] truncate">{item.label}</div>
                        </div>
                        {item.badgeCount ? (
                          <span className="min-w-4 h-4 px-1 rounded-full bg-[#09A46E] text-white text-[9px] font-bold flex items-center justify-center shrink-0">
                            {item.badgeCount}
                          </span>
                        ) : null}
                      </button>
                    )
                  })}
                </div>
              </div>

              {/* Card Bawah: Pengaturan Profil & Tips Pencarian */}
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5 pt-1">
                <button
                  onClick={() => {
                    onOpenProfile()
                    onClose()
                  }}
                  className="bg-white rounded-xl border border-[#E4EDE8] p-3 flex items-center gap-3 text-left hover:border-[#09A46E]/40 hover:bg-[#F8FAF7] transition-all cursor-pointer group"
                >
                  <div className="w-8 h-8 rounded-lg bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center shrink-0 group-hover:bg-[#09A46E] group-hover:text-white transition-colors">
                    <Settings size={16} />
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="text-xs font-bold text-[#17211C]">Pengaturan Profil & Akun</div>
                    <div className="text-[10px] text-[#6B7280]">Kata sandi, foto & hak akses</div>
                  </div>
                  <ArrowRight size={14} className="text-[#9CA3AF] group-hover:text-[#09A46E] group-hover:translate-x-0.5 transition-all" />
                </button>

                <div className="bg-[#E8F7F1]/70 rounded-xl border border-[#09A46E]/20 p-3 flex items-start gap-2.5">
                  <div className="w-8 h-8 rounded-lg bg-white text-[#09A46E] flex items-center justify-center shrink-0 border border-[#09A46E]/20">
                    <Sparkles size={16} />
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="text-xs font-bold text-[#09A46E]">Tips Pencarian Cepat</div>
                    <p className="text-[10px] text-[#526158] leading-relaxed mt-0.5">
                      Ketik nama anggota, NIK, atau nomor pinjaman seperti{' '}
                      <code className="bg-white px-1 py-0.5 rounded text-[10px] font-mono font-bold text-[#09A46E] border border-[#09A46E]/20">
                        PINJ-
                      </code>
                    </p>
                  </div>
                </div>
              </div>
            </div>
          ) : flatResults.length === 0 ? (
            /* Status Kosong */
            <div className="py-12 text-center text-[#6B7280]">
              <div className="w-12 h-12 mx-auto rounded-full bg-[#F2F6F4] text-[#9CA3AF] flex items-center justify-center mb-3">
                <Search size={22} />
              </div>
              <p className="text-sm font-bold text-[#17211C]">Tidak ditemukan hasil</p>
              <p className="text-xs mt-1 text-[#6B7280]">
                Tidak ada data yang cocok dengan “<span className="font-semibold text-[#17211C]">{query}</span>”. Coba kata kunci lain.
              </p>
            </div>
          ) : (
            /* Daftar Hasil per Kategori */
            <div className="space-y-4">
              {visibleCategories.map((cat) => (
                <div key={cat} className="space-y-1.5">
                  <div className="flex items-center justify-between px-1">
                    <div className="flex items-center gap-2">
                      <span className="w-1 h-3.5 rounded-full bg-[#09A46E]" />
                      <span className="text-[#09A46E]">{CATEGORY_META[cat].icon}</span>
                      <h4 className="text-xs font-bold uppercase tracking-wider text-[#526158]">
                        {CATEGORY_META[cat].label}
                      </h4>
                    </div>
                    <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-[#E8F7F1] text-[#09A46E]">
                      {grouped[cat].length}
                    </span>
                  </div>

                  <div className="space-y-1">
                    {grouped[cat].map((item) => {
                      runningIndex += 1
                      const idx = runningIndex
                      const active = idx === activeIndex
                      return (
                        <button
                          key={item.key}
                          data-index={idx}
                          onMouseEnter={() => setActiveIndex(idx)}
                          onClick={() => openItem(item)}
                          className={`w-full p-2.5 sm:p-3 rounded-xl border text-left transition-all cursor-pointer flex items-center justify-between gap-3 ${
                            active
                              ? 'bg-[#E8F7F1]/80 border-[#09A46E] shadow-2xs'
                              : 'bg-white border-[#E4EDE8] hover:border-[#09A46E]/40 hover:bg-[#F8FAF7]'
                          }`}
                        >
                          <div className="flex items-center gap-3 min-w-0">
                            <div className={`w-8 h-8 rounded-lg flex items-center justify-center shrink-0 ${item.iconClass}`}>
                              {item.icon}
                            </div>
                            <div className="min-w-0">
                              <div className={`text-xs sm:text-sm font-bold truncate ${active ? 'text-[#09A46E]' : 'text-[#17211C]'}`}>
                                <Highlight text={item.title} query={q} />
                              </div>
                              <div className="text-[11px] text-[#6B7280] flex items-center gap-2 truncate mt-0.5">
                                {item.subtitle}
                              </div>
                            </div>
                          </div>
                          <div className="flex items-center gap-2 shrink-0">
                            {item.trailing}
                            {active ? (
                              <span className="w-5 h-5 rounded-md bg-[#09A46E] text-white flex items-center justify-center">
                                <CornerDownLeft size={12} />
                              </span>
                            ) : (
                              <ArrowRight size={14} className="text-[#9CA3AF]" />
                            )}
                          </div>
                        </button>
                      )
                    })}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        {/* ─── 5. Modal Footer: Status & Shortcut Keyboard ─── */}
        <div className="px-4 sm:px-6 py-2.5 bg-[#F8FAF7] border-t border-[#DCE3DE] flex items-center justify-between text-xs text-[#526158] shrink-0">
          <div className="text-[11px] truncate">
            {q ? (
              <span>
                Ditemukan <strong className="text-[#09A46E] font-bold">{totalCount}</strong> hasil
              </span>
            ) : (
              <span>Pencarian cepat terintegrasi seluruh data koperasi</span>
            )}
          </div>
          <div className="hidden sm:flex items-center gap-3 text-[10px] text-[#6B7280]">
            <span className="flex items-center gap-1">
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">↑</kbd>
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">↓</kbd>
              <span>pilih</span>
            </span>
            <span className="flex items-center gap-1">
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">Enter</kbd>
              <span>buka</span>
            </span>
            <span className="flex items-center gap-1">
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">ESC</kbd>
              <span>tutup</span>
            </span>
          </div>
        </div>
      </div>
    </div>
  )
}
export default GlobalSearchModal
