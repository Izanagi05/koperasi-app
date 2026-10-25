import { useMemo, useState, type FormEvent } from 'react'
import { useNavigate, useParams } from 'react-router-dom'
import { BookOpen, CalendarDays, BarChart3, CirclePlus, FileCheck2, Pencil, Printer, Trash2 } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { useAuth } from '@/context/AuthContext'
import { ROUTES } from '@/config/routes'
import { useAppDispatch, useAppSelector } from '@/store/hooks'
import { accountingActions } from '@/store/slices/accountingSlice'
import type { AccountType, AccountingAccount, AccountingPeriod, GeneralJournal, JournalLine } from '@/types/cooperative-modules'
import { calculateBalanceSheet, calculateProfitAndLoss, calculateTrialBalance, formatRupiah } from '@/services/accountingCalculations'
import { SectionCard, WorkspaceHeader, MetricCard, StatusPill, tableCellClass, tableHeadClass, EmptyTableRow } from './WorkspaceUI'

export type AccountingView = 'overview' | 'accounts' | 'periods' | 'opening' | 'journals' | 'journal-detail' | 'trial-balance'

const inputClass = 'w-full rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-sm text-[#17211C] outline-none transition focus:border-emerald-600 focus:ring-2 focus:ring-emerald-100'
const buttonPrimary = 'inline-flex items-center justify-center gap-2 rounded-xl bg-emerald-800 px-4 py-2.5 text-xs font-bold text-white transition hover:bg-emerald-900 disabled:cursor-not-allowed disabled:opacity-50'
const buttonSecondary = 'inline-flex items-center justify-center gap-2 rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs font-bold text-[#37453C] transition hover:bg-[#F8FAF7]'
const rupiah = formatRupiah

function makeJournalNumber(journals: GeneralJournal[]) {
  const next = journals.length + 1
  return `JU-2026-${String(next).padStart(3, '0')}`
}

function AccountForm({ value, onSave, onCancel }: { value?: AccountingAccount; onSave: (account: AccountingAccount) => void; onCancel: () => void }) {
  const [code, setCode] = useState(value?.code ?? '')
  const [name, setName] = useState(value?.name ?? '')
  const [type, setType] = useState<AccountType>(value?.type ?? 'ASSET')
  const [group, setGroup] = useState(value?.group ?? 'Aset Lancar')
  const [normalBalance, setNormalBalance] = useState<AccountingAccount['normalBalance']>(value?.normalBalance ?? 'DEBIT')
  const [reportPosition, setReportPosition] = useState<AccountingAccount['reportPosition']>(value?.reportPosition ?? 'BALANCE_SHEET')
  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (!code.trim() || !name.trim()) return
    onSave({ id: value?.id ?? `ACC-${code.trim()}`, code: code.trim(), name: name.trim(), type, group: group.trim() || type, normalBalance, reportPosition, isActive: value?.isActive ?? true })
  }
  return <form onSubmit={submit} className="space-y-4">
    <div className="grid gap-4 sm:grid-cols-2">
      <label className="block text-xs font-semibold text-[#526158]">Kode akun<input className={`${inputClass} mt-1.5`} value={code} onChange={(e) => setCode(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Nama akun<input className={`${inputClass} mt-1.5`} value={name} onChange={(e) => setName(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Kelompok akun<select className={`${inputClass} mt-1.5`} value={type} onChange={(e) => { const next = e.target.value as AccountType; setType(next); setNormalBalance(next === 'ASSET' || next === 'EXPENSE' ? 'DEBIT' : 'CREDIT') }}><option value="ASSET">Aset</option><option value="LIABILITY">Liabilitas</option><option value="EQUITY">Ekuitas / Modal</option><option value="REVENUE">Pendapatan</option><option value="EXPENSE">Beban</option></select></label>
      <label className="block text-xs font-semibold text-[#526158]">Grup laporan<input className={`${inputClass} mt-1.5`} value={group} onChange={(e) => setGroup(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Saldo normal<select className={`${inputClass} mt-1.5`} value={normalBalance} onChange={(e) => setNormalBalance(e.target.value as AccountingAccount['normalBalance'])}><option value="DEBIT">Debit</option><option value="CREDIT">Kredit</option></select></label>
      <label className="block text-xs font-semibold text-[#526158]">Tampil pada laporan<select className={`${inputClass} mt-1.5`} value={reportPosition} onChange={(e) => setReportPosition(e.target.value as AccountingAccount['reportPosition'])}><option value="BALANCE_SHEET">Neraca</option><option value="PHU">PHU</option><option value="RELATED">Laporan terkait</option></select></label>
    </div>
    <div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button type="submit" className={buttonPrimary}>Simpan akun</button></div>
  </form>
}

function PeriodForm({ value, onSave, onCancel }: { value?: AccountingPeriod; onSave: (period: AccountingPeriod) => void; onCancel: () => void }) {
  const [name, setName] = useState(value?.name ?? '')
  const [startDate, setStartDate] = useState(value?.startDate ?? '2027-01-01')
  const [endDate, setEndDate] = useState(value?.endDate ?? '2027-12-31')
  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (!name.trim() || startDate > endDate) return
    onSave({ id: value?.id ?? `FY-${startDate.slice(0, 4)}`, name: name.trim(), startDate, endDate, status: value?.status ?? 'OPEN' })
  }
  return <form onSubmit={submit} className="space-y-4">
    <label className="block text-xs font-semibold text-[#526158]">Nama periode<input className={`${inputClass} mt-1.5`} value={name} onChange={(e) => setName(e.target.value)} placeholder="Tahun Buku 2027" required /></label>
    <div className="grid gap-4 sm:grid-cols-2"><label className="block text-xs font-semibold text-[#526158]">Tanggal mulai<input type="date" className={`${inputClass} mt-1.5`} value={startDate} onChange={(e) => setStartDate(e.target.value)} required /></label><label className="block text-xs font-semibold text-[#526158]">Tanggal akhir<input type="date" className={`${inputClass} mt-1.5`} value={endDate} onChange={(e) => setEndDate(e.target.value)} min={startDate} required /></label></div>
    <div className="rounded-xl bg-amber-50 p-3 text-[11px] leading-5 text-amber-900">Periode baru dimulai dengan status terbuka. Periode yang sudah ditutup atau dikunci tidak boleh menerima jurnal baru.</div>
    <div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button type="submit" className={buttonPrimary}>Simpan periode</button></div>
  </form>
}

function JournalForm({
  view,
  accounts,
  periods,
  journals,
  onSave,
  onCancel,
  userName,
}: {
  view: 'TRANSACTION' | 'OPENING_BALANCE' | 'ADJUSTMENT'
  accounts: AccountingAccount[]
  periods: AccountingPeriod[]
  journals: GeneralJournal[]
  onSave: (journal: GeneralJournal) => void
  onCancel: () => void
  userName: string
}) {
  const activeAccounts = accounts.filter((account) => account.isActive)
  const openPeriods = periods.filter((period) => period.status === 'OPEN')
  const defaultPeriod = openPeriods.find((period) => period.id === 'FY-2026') ?? openPeriods[0]
  const [date, setDate] = useState(new Date().toISOString().slice(0, 10))
  const [periodId, setPeriodId] = useState(defaultPeriod?.id ?? '')
  const [description, setDescription] = useState(view === 'OPENING_BALANCE' ? 'Saldo awal akun' : '')
  const [debitAccountId, setDebitAccountId] = useState(activeAccounts[0]?.id ?? '')
  const [creditAccountId, setCreditAccountId] = useState(activeAccounts[1]?.id ?? '')
  const [amountText, setAmountText] = useState('')
  const [error, setError] = useState('')
  const submit = (event: FormEvent) => {
    event.preventDefault()
    const amount = Number(amountText)
    if (!periodId || !date || !description.trim() || !debitAccountId || !creditAccountId) { setError('Lengkapi periode, tanggal, deskripsi, dan dua akun.'); return }
    if (debitAccountId === creditAccountId) { setError('Akun debit dan kredit harus berbeda.'); return }
    if (!Number.isFinite(amount) || amount <= 0) { setError('Nominal harus lebih besar dari nol.'); return }
    if (date < (periods.find((period) => period.id === periodId)?.startDate ?? '') || date > (periods.find((period) => period.id === periodId)?.endDate ?? '')) { setError('Tanggal jurnal harus berada di dalam periode yang dipilih.'); return }
    const lines: JournalLine[] = [
      { id: `JL-${Date.now()}-D`, accountingAccountId: debitAccountId, debit: amount, credit: 0 },
      { id: `JL-${Date.now()}-K`, accountingAccountId: creditAccountId, debit: 0, credit: amount },
    ]
    onSave({
      id: `JRN-${Date.now()}`,
      number: makeJournalNumber(journals),
      accountingPeriodId: periodId,
      date,
      type: view,
      description: description.trim(),
      status: 'DRAFT',
      createdBy: userName,
      lines,
      totalDebit: amount,
      totalCredit: amount,
    })
  }
  return <form onSubmit={submit} className="space-y-4">
    {openPeriods.length === 0 ? <div className="rounded-xl border border-amber-200 bg-amber-50 p-3 text-xs text-amber-900">Tidak ada periode buku yang terbuka. Buka periode terlebih dahulu sebelum membuat jurnal.</div> : <>
      <div className="grid gap-4 sm:grid-cols-2">
        <label className="block text-xs font-semibold text-[#526158]">Periode buku<select className={`${inputClass} mt-1.5`} value={periodId} onChange={(e) => setPeriodId(e.target.value)} required>{openPeriods.map((period) => <option key={period.id} value={period.id}>{period.name}</option>)}</select></label>
        <label className="block text-xs font-semibold text-[#526158]">Tanggal jurnal<input type="date" className={`${inputClass} mt-1.5`} value={date} onChange={(e) => setDate(e.target.value)} required /></label>
      </div>
      <label className="block text-xs font-semibold text-[#526158]">Deskripsi<input className={`${inputClass} mt-1.5`} value={description} onChange={(e) => setDescription(e.target.value)} placeholder="Keterangan transaksi" required /></label>
      <div className="grid gap-4 sm:grid-cols-2">
        <label className="block text-xs font-semibold text-[#526158]">Akun debit<select className={`${inputClass} mt-1.5`} value={debitAccountId} onChange={(e) => setDebitAccountId(e.target.value)} required>{activeAccounts.map((account) => <option key={account.id} value={account.id}>{account.code} — {account.name}</option>)}</select></label>
        <label className="block text-xs font-semibold text-[#526158]">Akun kredit<select className={`${inputClass} mt-1.5`} value={creditAccountId} onChange={(e) => setCreditAccountId(e.target.value)} required>{activeAccounts.map((account) => <option key={account.id} value={account.id}>{account.code} — {account.name}</option>)}</select></label>
      </div>
      <label className="block text-xs font-semibold text-[#526158]">Nominal (Rp)<input inputMode="numeric" className={`${inputClass} mt-1.5`} value={amountText} onChange={(e) => setAmountText(e.target.value.replace(/[^0-9]/g, ''))} placeholder="0" required /></label>
      <div className="grid grid-cols-2 gap-3 rounded-xl border border-[#E8EDE8] bg-[#F8FAF7] p-3 text-xs"><div><p className="text-[#7A857F]">Total debit</p><p className="mt-1 font-extrabold text-[#17211C]">{amountText ? rupiah(Number(amountText)) : rupiah(0)}</p></div><div><p className="text-[#7A857F]">Total kredit</p><p className="mt-1 font-extrabold text-[#17211C]">{amountText ? rupiah(Number(amountText)) : rupiah(0)}</p></div></div>
      {error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-xs text-red-700">{error}</p>}
    </>}
    <div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button disabled={openPeriods.length === 0} type="submit" className={buttonPrimary}>Simpan sebagai draft</button></div>
  </form>
}

export default function AccountingWorkspace({ view }: { view: AccountingView }) {
  const dispatch = useAppDispatch()
  const { accounts, periods, journals } = useAppSelector((state) => state.accounting)
  const { user } = useAuth()
  const params = useParams<{ id: string }>()
  const navigate = useNavigate()
  const [modal, setModal] = useState<'account' | 'period' | 'journal' | 'opening' | null>(null)
  const [editingAccount, setEditingAccount] = useState<AccountingAccount | undefined>()
  const [editingPeriod, setEditingPeriod] = useState<AccountingPeriod | undefined>()
  const [search, setSearch] = useState('')
  const [message, setMessage] = useState('')
  const yearEnd = periods.find((period) => period.id === 'FY-2026')?.endDate ?? `${new Date().getFullYear()}-12-31`
  const trialBalance = useMemo(() => calculateTrialBalance(accounts, journals, yearEnd), [accounts, journals, yearEnd])
  const phu = useMemo(() => calculateProfitAndLoss('Koperasi Berkah Bersama', accounts, journals, 2026), [accounts, journals])
  const balanceSheet = useMemo(() => calculateBalanceSheet('Koperasi Berkah Bersama', accounts, journals, yearEnd, phu.shuSetelahPajak), [accounts, journals, yearEnd, phu.shuSetelahPajak])
  const canMutate = user?.role === 'ketua' || user?.role === 'bendahara'
  const selectedJournal = journals.find((journal) => journal.id === params.id || journal.number === params.id)

  const saveAccount = (account: AccountingAccount) => {
    dispatch(accountingActions.accountSaved(account)); setModal(null); setEditingAccount(undefined); setMessage('Akun berhasil disimpan.')
  }
  const savePeriod = (period: AccountingPeriod) => {
    if (periods.some((item) => item.id === period.id && item.id !== editingPeriod?.id)) { setMessage('Kode periode tersebut sudah ada.'); return }
    dispatch(accountingActions.periodSaved(period)); setModal(null); setEditingPeriod(undefined); setMessage('Periode buku berhasil disimpan.')
  }
  const saveJournal = (journal: GeneralJournal) => {
    dispatch(accountingActions.journalSaved(journal)); setModal(null); setMessage(`${journal.number} tersimpan sebagai draft. Posting jurnal setelah diperiksa.`)
  }
  const postJournal = (journal: GeneralJournal) => {
    if (journal.status !== 'DRAFT') return
    if (Math.abs(journal.totalDebit - journal.totalCredit) > 0.5) { setMessage('Jurnal tidak seimbang.'); return }
    dispatch(accountingActions.journalSaved({ ...journal, status: 'POSTED', postedBy: user?.name ?? 'Pengguna', postedAt: new Date().toISOString() }))
    setMessage(`${journal.number} berhasil diposting ke buku besar.`)
  }

  if (view === 'journal-detail') {
    if (!selectedJournal) return <div className="space-y-4"><WorkspaceHeader title="Detail Jurnal" description="Jurnal tidak ditemukan atau tidak tersedia di sesi ini." actions={<button className={buttonSecondary} onClick={() => navigate(ROUTES.admin.akuntansi.jurnal.root)}>Kembali ke jurnal</button>} /></div>
    const hasBalanced = Math.abs(selectedJournal.totalDebit - selectedJournal.totalCredit) < 0.5
    return <div className="space-y-5"><WorkspaceHeader title={`Detail ${selectedJournal.number}`} description={selectedJournal.description} actions={<><button className={buttonSecondary} onClick={() => window.print()}><Printer size={14} /> Cetak</button><button className={buttonSecondary} onClick={() => navigate(ROUTES.admin.akuntansi.jurnal.root)}>Kembali</button>{canMutate && selectedJournal.status === 'DRAFT' && <button className={buttonPrimary} onClick={() => postJournal(selectedJournal)}><FileCheck2 size={14} /> Posting</button>}</>} /><div className="grid gap-4 sm:grid-cols-3"><MetricCard label="Total debit" value={rupiah(selectedJournal.totalDebit)} /><MetricCard label="Total kredit" value={rupiah(selectedJournal.totalCredit)} tone="blue" /><MetricCard label="Keseimbangan" value={hasBalanced ? 'Seimbang' : 'Tidak seimbang'} tone={hasBalanced ? 'green' : 'amber'} note={selectedJournal.status} /></div><SectionCard title="Baris jurnal" description={`${selectedJournal.date} · Periode ${periods.find((period) => period.id === selectedJournal.accountingPeriodId)?.name ?? selectedJournal.accountingPeriodId}`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Kode akun</th><th className={tableHeadClass}>Nama akun</th><th className={tableHeadClass}>Keterangan</th><th className={`${tableHeadClass} text-right`}>Debit</th><th className={`${tableHeadClass} text-right`}>Kredit</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{selectedJournal.lines.map((line, index) => { const account = accounts.find((item) => item.id === line.accountingAccountId); return <tr key={line.id ?? index}><td className={tableCellClass}>{account?.code ?? '—'}</td><td className={tableCellClass}>{account?.name ?? line.accountingAccountId}</td><td className={tableCellClass}>{line.description ?? selectedJournal.description}</td><td className={`${tableCellClass} text-right tabular-nums`}>{line.debit ? rupiah(line.debit) : '—'}</td><td className={`${tableCellClass} text-right tabular-nums`}>{line.credit ? rupiah(line.credit) : '—'}</td></tr>})}<tr className="bg-[#F8FAF7] font-bold"><td className={tableCellClass} colSpan={3}>Total</td><td className={`${tableCellClass} text-right`}>{rupiah(selectedJournal.totalDebit)}</td><td className={`${tableCellClass} text-right`}>{rupiah(selectedJournal.totalCredit)}</td></tr></tbody></table></div></SectionCard><p className="text-[11px] leading-5 text-[#7A857F]">Status jurnal berpengaruh pada laporan setelah jurnal diposting. Jurnal draft dan batal tidak dihitung pada PHU atau neraca.</p></div>
  }

  if (view === 'overview') {
    return <div className="space-y-5"><WorkspaceHeader title="Akuntansi & Buku Besar" description="Kelola bagan akun, periode buku, saldo awal, jurnal umum, dan neraca saldo. Laporan dihitung dari jurnal yang berstatus posted." actions={<button className={buttonPrimary} onClick={() => setModal('journal')}><CirclePlus size={15} /> Jurnal baru</button>} />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4"><MetricCard label="Akun aktif" value={String(accounts.filter((account) => account.isActive).length)} note="Bagan akun / chart of accounts" /><MetricCard label="Jurnal terposting" value={String(journals.filter((journal) => journal.status === 'POSTED').length)} note="Hanya jurnal posted masuk laporan" tone="blue" /><MetricCard label="SHU sebelum pajak" value={rupiah(phu.shuSebelumPajak)} note="Berdasarkan jurnal tahun 2026" tone="amber" /><MetricCard label="SHU setelah pajak" value={rupiah(phu.shuSetelahPajak)} note="Angka pajak masih berupa simulasi" /></div>
      <div className="grid gap-5 xl:grid-cols-2"><SectionCard title="Akses cepat" description="Setiap pengelolaan dibuka sebagai modal; detail jurnal disediakan pada halaman tersendiri."><div className="grid gap-3 p-4 sm:grid-cols-2">{[{ title: 'Bagan akun', text: 'Tambah dan ubah daftar akun', href: ROUTES.admin.akuntansi.akun, icon: BookOpen }, { title: 'Periode buku', text: 'Buka atau tutup periode pembukuan', href: ROUTES.admin.akuntansi.periode, icon: CalendarDays }, { title: 'Jurnal umum', text: 'Lihat, buat, dan posting jurnal', href: ROUTES.admin.akuntansi.jurnal.root, icon: FileCheck2 }, { title: 'Neraca saldo', text: 'Periksa debit dan kredit', href: ROUTES.admin.akuntansi.neracaSaldo, icon: BarChart3 }].map(({ title, text, href, icon: Icon }) => <button key={href} onClick={() => navigate(href)} className="flex items-start gap-3 rounded-xl border border-[#E8EDE8] p-4 text-left transition hover:border-emerald-300 hover:bg-emerald-50/40"><span className="rounded-lg bg-emerald-50 p-2 text-emerald-800"><Icon size={17} /></span><span><span className="block text-sm font-bold text-[#17211C]">{title}</span><span className="mt-1 block text-[11px] leading-5 text-[#7A857F]">{text}</span></span></button>)}</div></SectionCard><SectionCard title="Pemeriksaan neraca saldo" description={`Sampai ${yearEnd}`}><div className="space-y-4 p-5"><div className="flex items-center justify-between"><span className="text-xs text-[#526158]">Total debit</span><span className="text-sm font-extrabold">{rupiah(trialBalance.totalDebit)}</span></div><div className="flex items-center justify-between"><span className="text-xs text-[#526158]">Total kredit</span><span className="text-sm font-extrabold">{rupiah(trialBalance.totalCredit)}</span></div><div className={`rounded-xl p-3 text-xs font-semibold ${Math.abs(trialBalance.totalDebit - trialBalance.totalCredit) < 1 ? 'bg-emerald-50 text-emerald-800' : 'bg-red-50 text-red-700'}`}>{Math.abs(trialBalance.totalDebit - trialBalance.totalCredit) < 1 ? 'Debit dan kredit seimbang.' : `Selisih: ${rupiah(Math.abs(trialBalance.totalDebit - trialBalance.totalCredit))}`}</div><button className={buttonSecondary} onClick={() => navigate(ROUTES.admin.akuntansi.neracaSaldo)}>Buka neraca saldo</button></div></SectionCard></div>
      <p className="rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-[11px] leading-5 text-amber-900">Data contoh ini dibuat untuk menguji alur laporan tahun buku 2026. Setelah backend terhubung, sinkronkan data dari API dan jangan gunakan angka simulasi untuk pelaporan resmi.</p>
      <Modal isOpen={modal === 'journal'} onClose={() => setModal(null)} title="Buat jurnal umum" subtitle="Masukkan jurnal berpasangan agar debit dan kredit seimbang" maxWidth="xl"><JournalForm view="TRANSACTION" accounts={accounts} periods={periods} journals={journals} userName={user?.name ?? 'Pengguna'} onSave={saveJournal} onCancel={() => setModal(null)} /></Modal>
    </div>
  }

  if (view === 'accounts') {
    const filtered = accounts.filter((account) => `${account.code} ${account.name} ${account.group}`.toLowerCase().includes(search.toLowerCase()))
    return <div className="space-y-5"><WorkspaceHeader title="Bagan Akun" description="Kelola akun buku besar yang dipakai jurnal, PHU, dan neraca. Akun yang sudah digunakan jurnal tidak dapat dihapus; nonaktifkan melalui edit." actions={<><input aria-label="Cari akun" className="w-full rounded-xl border border-[#DCE3DE] bg-white px-3 py-2 text-xs sm:w-48" placeholder="Cari akun..." value={search} onChange={(e) => setSearch(e.target.value)} /><button className={buttonPrimary} onClick={() => { setEditingAccount(undefined); setModal('account') }}><CirclePlus size={14} /> Tambah akun</button></>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<SectionCard title="Daftar akun" description={`${filtered.length} akun ditemukan`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Kode</th><th className={tableHeadClass}>Nama akun</th><th className={tableHeadClass}>Tipe</th><th className={tableHeadClass}>Grup</th><th className={tableHeadClass}>Saldo normal</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{filtered.map((account) => { const used = journals.some((journal) => journal.lines.some((line) => line.accountingAccountId === account.id)); return <tr key={account.id} className="hover:bg-[#FBFCFA]"><td className={`${tableCellClass} font-mono font-bold`}>{account.code}</td><td className={`${tableCellClass} min-w-48 font-semibold`}>{account.name}</td><td className={tableCellClass}>{account.type}</td><td className={tableCellClass}>{account.group}</td><td className={tableCellClass}>{account.normalBalance}</td><td className={tableCellClass}><StatusPill status={account.isActive ? 'ACTIVE' : 'INACTIVE'} /></td><td className={tableCellClass}><div className="flex items-center gap-1"><button title="Edit akun" className="rounded-lg p-2 text-emerald-800 hover:bg-emerald-50" onClick={() => { setEditingAccount(account); setModal('account') }}><Pencil size={14} /></button>{!used && <button title="Hapus akun" className="rounded-lg p-2 text-red-600 hover:bg-red-50" onClick={() => { dispatch(accountingActions.accountDeleted(account.id)); setMessage('Akun dihapus.') }}><Trash2 size={14} /></button>}</div></td></tr>})}{filtered.length === 0 && <EmptyTableRow columns={7} />}</tbody></table></div></SectionCard><Modal isOpen={modal === 'account'} onClose={() => { setModal(null); setEditingAccount(undefined) }} title={editingAccount ? 'Ubah akun' : 'Tambah akun'} subtitle="Kode akun harus unik" maxWidth="lg"><AccountForm value={editingAccount} onSave={saveAccount} onCancel={() => { setModal(null); setEditingAccount(undefined) }} /></Modal></div>
  }

  if (view === 'periods') {
    return <div className="space-y-5"><WorkspaceHeader title="Periode Akuntansi" description="Periode buku mengendalikan tanggal jurnal serta status penutupan laporan." actions={<button className={buttonPrimary} onClick={() => { setEditingPeriod(undefined); setModal('period') }}><CirclePlus size={14} /> Periode baru</button>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<SectionCard title="Daftar periode buku" description="Periode tertutup tidak menerima jurnal baru."><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Periode</th><th className={tableHeadClass}>Mulai</th><th className={tableHeadClass}>Akhir</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Jumlah jurnal</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{periods.map((period) => <tr key={period.id}><td className={`${tableCellClass} font-bold`}>{period.name}</td><td className={tableCellClass}>{period.startDate}</td><td className={tableCellClass}>{period.endDate}</td><td className={tableCellClass}><StatusPill status={period.status} /></td><td className={tableCellClass}>{journals.filter((journal) => journal.accountingPeriodId === period.id).length}</td><td className={tableCellClass}><div className="flex gap-1"><button className="rounded-lg p-2 text-emerald-800 hover:bg-emerald-50" title="Edit periode" disabled={period.status === 'CLOSED' || period.status === 'LOCKED'} onClick={() => { setEditingPeriod(period); setModal('period') }}><Pencil size={14} /></button>{period.status === 'OPEN' && <button className="rounded-lg border border-[#DCE3DE] px-3 py-1.5 text-[10px] font-bold hover:bg-[#F8FAF7]" onClick={() => { dispatch(accountingActions.periodSaved({ ...period, status: 'CLOSED', closedBy: user?.name, closedAt: new Date().toISOString() })); setMessage(`${period.name} ditutup.`) }}>Tutup periode</button>}{period.status === 'CLOSED' && user?.role === 'ketua' && <button className="rounded-lg border border-[#DCE3DE] px-3 py-1.5 text-[10px] font-bold hover:bg-[#F8FAF7]" onClick={() => { dispatch(accountingActions.periodSaved({ ...period, status: 'OPEN', closedBy: undefined, closedAt: undefined })); setMessage(`${period.name} dibuka kembali oleh Ketua.`) }}>Buka kembali</button>}</div></td></tr>)}</tbody></table></div></SectionCard><Modal isOpen={modal === 'period'} onClose={() => { setModal(null); setEditingPeriod(undefined) }} title={editingPeriod ? 'Ubah periode' : 'Tambah periode'} subtitle="Pastikan tanggal periode tidak tumpang tindih" maxWidth="lg"><PeriodForm value={editingPeriod} onSave={savePeriod} onCancel={() => { setModal(null); setEditingPeriod(undefined) }} /></Modal></div>
  }

  if (view === 'opening') {
    const openingJournals = journals.filter((journal) => journal.type === 'OPENING_BALANCE')
    return <div className="space-y-5"><WorkspaceHeader title="Saldo Awal" description="Saldo awal dimasukkan melalui jurnal seimbang supaya tiap saldo dapat ditelusuri dan tidak mengubah PHU periode berjalan." actions={<button className={buttonPrimary} onClick={() => setModal('opening')}><CirclePlus size={14} /> Tambah saldo awal</button>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<SectionCard title="Jurnal saldo awal" description="Saldo awal demonstrasi yang membentuk kas Rp10 juta, persediaan Rp5 juta, dan inventaris Rp1,2 juta."><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>No. jurnal</th><th className={tableHeadClass}>Tanggal</th><th className={tableHeadClass}>Deskripsi</th><th className={`${tableHeadClass} text-right`}>Debit</th><th className={`${tableHeadClass} text-right`}>Kredit</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{openingJournals.map((journal) => <tr key={journal.id}><td className={`${tableCellClass} font-mono font-bold`}>{journal.number}</td><td className={tableCellClass}>{journal.date}</td><td className={`${tableCellClass} min-w-48`}>{journal.description}</td><td className={`${tableCellClass} text-right`}>{rupiah(journal.totalDebit)}</td><td className={`${tableCellClass} text-right`}>{rupiah(journal.totalCredit)}</td><td className={tableCellClass}><StatusPill status={journal.status} /></td><td className={tableCellClass}><button className={buttonSecondary} onClick={() => navigate(ROUTES.admin.akuntansi.jurnal.detail.replace(':id', journal.id))}>Detail</button></td></tr>)}{openingJournals.length === 0 && <EmptyTableRow columns={7} />}</tbody></table></div></SectionCard><Modal isOpen={modal === 'opening'} onClose={() => setModal(null)} title="Tambah jurnal saldo awal" subtitle="Jurnal akan tersimpan sebagai draft terlebih dahulu" maxWidth="xl"><JournalForm view="OPENING_BALANCE" accounts={accounts} periods={periods} journals={journals} userName={user?.name ?? 'Pengguna'} onSave={saveJournal} onCancel={() => setModal(null)} /></Modal></div>
  }

  if (view === 'trial-balance') {
    const filteredRows = trialBalance.rows.filter((row) => `${row.accountCode} ${row.accountName}`.toLowerCase().includes(search.toLowerCase()))
    return <div className="space-y-5"><WorkspaceHeader title="Neraca Saldo" description="Ringkasan saldo debit dan kredit per akun berdasarkan jurnal posted sampai tanggal laporan." actions={<><input type="search" className="rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs" placeholder="Cari akun" value={search} onChange={(e) => setSearch(e.target.value)} /><button className={buttonSecondary} onClick={() => window.print()}><Printer size={14} /> Cetak</button></>} /><div className="grid gap-4 sm:grid-cols-3"><MetricCard label="Total debit" value={rupiah(trialBalance.totalDebit)} /><MetricCard label="Total kredit" value={rupiah(trialBalance.totalCredit)} tone="blue" /><MetricCard label="Selisih" value={rupiah(Math.abs(trialBalance.totalDebit - trialBalance.totalCredit))} tone={Math.abs(trialBalance.totalDebit - trialBalance.totalCredit) < 1 ? 'green' : 'amber'} note={Math.abs(trialBalance.totalDebit - trialBalance.totalCredit) < 1 ? 'Saldo seimbang' : 'Periksa jurnal yang diposting'} /></div><SectionCard title="Saldo per akun" description={`Tanggal laporan ${yearEnd}`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Kode</th><th className={tableHeadClass}>Nama akun</th><th className={`${tableHeadClass} text-right`}>Debit</th><th className={`${tableHeadClass} text-right`}>Kredit</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{filteredRows.map((row) => <tr key={row.accountingAccountId}><td className={`${tableCellClass} font-mono`}>{row.accountCode}</td><td className={tableCellClass}>{row.accountName}</td><td className={`${tableCellClass} text-right tabular-nums`}>{row.debit ? rupiah(row.debit) : '—'}</td><td className={`${tableCellClass} text-right tabular-nums`}>{row.credit ? rupiah(row.credit) : '—'}</td></tr>)}{filteredRows.length === 0 && <EmptyTableRow columns={4} label="Akun tidak ditemukan." />}<tr className="bg-[#F8FAF7] font-extrabold"><td className={tableCellClass} colSpan={2}>TOTAL</td><td className={`${tableCellClass} text-right`}>{rupiah(trialBalance.totalDebit)}</td><td className={`${tableCellClass} text-right`}>{rupiah(trialBalance.totalCredit)}</td></tr></tbody></table></div></SectionCard></div>
  }

  const filtered = journals.filter((journal) => `${journal.number} ${journal.description} ${journal.type} ${journal.status}`.toLowerCase().includes(search.toLowerCase()))
  return <div className="space-y-5"><WorkspaceHeader title="Jurnal Umum" description="Setiap transaksi dicatat menggunakan prinsip debit-kredit. Draft tidak memengaruhi laporan sampai diposting." actions={<><input aria-label="Cari jurnal" className="w-full rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs sm:w-48" placeholder="Cari jurnal..." value={search} onChange={(e) => setSearch(e.target.value)} /><button className={buttonPrimary} onClick={() => setModal('journal')}><CirclePlus size={14} /> Jurnal baru</button></>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<SectionCard title="Daftar jurnal" description={`${filtered.length} jurnal · tahun buku 2026`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>No. jurnal</th><th className={tableHeadClass}>Tanggal</th><th className={tableHeadClass}>Deskripsi</th><th className={tableHeadClass}>Tipe</th><th className={`${tableHeadClass} text-right`}>Debit</th><th className={`${tableHeadClass} text-right`}>Kredit</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{filtered.map((journal) => <tr key={journal.id} className="hover:bg-[#FBFCFA]"><td className={`${tableCellClass} whitespace-nowrap font-mono font-bold`}>{journal.number}</td><td className={`${tableCellClass} whitespace-nowrap`}>{journal.date}</td><td className={`${tableCellClass} min-w-52`}>{journal.description}</td><td className={tableCellClass}>{journal.type.replaceAll('_', ' ')}</td><td className={`${tableCellClass} whitespace-nowrap text-right tabular-nums`}>{rupiah(journal.totalDebit)}</td><td className={`${tableCellClass} whitespace-nowrap text-right tabular-nums`}>{rupiah(journal.totalCredit)}</td><td className={tableCellClass}><StatusPill status={journal.status} /></td><td className={tableCellClass}><div className="flex items-center gap-1"><button className="rounded-lg border border-[#DCE3DE] px-2.5 py-1.5 text-[10px] font-bold hover:bg-[#F8FAF7]" onClick={() => navigate(ROUTES.admin.akuntansi.jurnal.detail.replace(':id', journal.id))}>Detail</button>{canMutate && journal.status === 'DRAFT' && <button className="rounded-lg bg-emerald-800 px-2.5 py-1.5 text-[10px] font-bold text-white" onClick={() => postJournal(journal)}>Posting</button>}{canMutate && journal.status === 'DRAFT' && <button className="rounded-lg p-1.5 text-red-600 hover:bg-red-50" title="Hapus draft" onClick={() => dispatch(accountingActions.journalDeleted(journal.id))}><Trash2 size={13} /></button>}</div></td></tr>)}{filtered.length === 0 && <EmptyTableRow columns={8} />}</tbody></table></div></SectionCard><p className="text-[11px] leading-5 text-[#7A857F]">Untuk transaksi nyata yang melibatkan banyak akun, gunakan satu nomor jurnal dengan beberapa baris. Form demonstrasi membuat jurnal dua akun dan memvalidasi nominal yang sama di sisi debit dan kredit.</p><Modal isOpen={modal === 'journal'} onClose={() => setModal(null)} title="Buat jurnal umum" subtitle="Jurnal berpasangan, disimpan sebagai draft" maxWidth="xl"><JournalForm view="TRANSACTION" accounts={accounts} periods={periods} journals={journals} userName={user?.name ?? 'Pengguna'} onSave={saveJournal} onCancel={() => setModal(null)} /></Modal></div>
}
