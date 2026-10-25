import { useEffect, useMemo, useState, type FormEvent } from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { ArrowDownLeft, ArrowUpRight, CirclePlus, CreditCard, Pencil, Printer, Trash2 } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { useAuth } from '@/context/AuthContext'
import { useAppDispatch, useAppSelector } from '@/store/hooks'
import { financeActions } from '@/store/slices/financeSlice'
import { accountingActions } from '@/store/slices/accountingSlice'
import type { AccountingAccount, AccountingPeriod, CashBankAccount, FinanceCategory, FinanceTransaction, GeneralJournal, JournalLine, OperatingExpense } from '@/types/cooperative-modules'
import { formatRupiah } from '@/services/accountingCalculations'
import { EmptyTableRow, MetricCard, SectionCard, StatusPill, WorkspaceHeader, tableCellClass, tableHeadClass } from './WorkspaceUI'

export type FinanceView = 'transactions' | 'income' | 'expenses' | 'cash-bank' | 'categories'

const inputClass = 'w-full rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-sm text-[#17211C] outline-none transition focus:border-emerald-600 focus:ring-2 focus:ring-emerald-100'
const buttonPrimary = 'inline-flex items-center justify-center gap-2 rounded-xl bg-emerald-800 px-4 py-2.5 text-xs font-bold text-white transition hover:bg-emerald-900 disabled:cursor-not-allowed disabled:opacity-50'
const buttonSecondary = 'inline-flex items-center justify-center gap-2 rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs font-bold text-[#37453C] transition hover:bg-[#F8FAF7]'
const fmt = formatRupiah

function TransactionForm({
  view,
  categories,
  accounts,
  userName,
  onSave,
  onCancel,
}: {
  view: FinanceView
  categories: FinanceCategory[]
  accounts: CashBankAccount[]
  userName: string
  onSave: (data: FinanceTransaction) => void
  onCancel: () => void
}) {
  const directionFixed = view === 'income' ? 'INCOME' : view === 'expenses' ? 'EXPENSE' : null
  const [direction, setDirection] = useState<FinanceTransaction['direction']>(directionFixed ?? 'INCOME')
  const [date, setDate] = useState(new Date().toISOString().slice(0, 10))
  const availableCategories = categories.filter((category) => category.isActive && category.direction === direction)
  const [categoryId, setCategoryId] = useState(availableCategories[0]?.id ?? '')
  const [accountId, setAccountId] = useState(accounts.find((account) => account.isActive)?.id ?? '')
  const [targetAccountId, setTargetAccountId] = useState(accounts.find((account) => account.isActive && account.id !== accountId)?.id ?? '')
  const [amountText, setAmountText] = useState('')
  const [description, setDescription] = useState('')
  const [error, setError] = useState('')

  useEffect(() => {
    if (!availableCategories.some((category) => category.id === categoryId)) setCategoryId(availableCategories[0]?.id ?? '')
  }, [direction, categories, categoryId])

  const submit = (event: FormEvent) => {
    event.preventDefault()
    const amount = Number(amountText)
    if (!date || !categoryId || !accountId || !description.trim()) { setError('Lengkapi tanggal, kategori, akun kas/bank, dan deskripsi.'); return }
    if (!Number.isFinite(amount) || amount <= 0) { setError('Nominal harus lebih besar dari nol.'); return }
    if (!accounts.some((account) => account.id === accountId && account.isActive)) { setError('Pilih akun kas/bank yang masih aktif.'); return }
    if (direction === 'TRANSFER' && (!targetAccountId || targetAccountId === accountId || !accounts.some((account) => account.id === targetAccountId && account.isActive))) { setError('Untuk transfer, pilih akun tujuan aktif yang berbeda dari akun sumber.'); return }
    onSave({
      id: `FIN-${Date.now()}`,
      referenceNumber: `TRX-${date.slice(0, 4)}-${String(Date.now()).slice(-6)}`,
      date,
      direction,
      categoryId,
      cashBankAccountId: accountId,
      targetCashBankAccountId: direction === 'TRANSFER' ? targetAccountId : undefined,
      amount,
      description: description.trim(),
      status: 'PENDING_VERIFICATION',
      createdBy: userName,
    })
  }

  return <form onSubmit={submit} className="space-y-4">
    {directionFixed ? <div className={`rounded-xl px-3 py-2 text-xs font-bold ${direction === 'INCOME' ? 'bg-emerald-50 text-emerald-800' : 'bg-amber-50 text-amber-800'}`}>{direction === 'INCOME' ? 'Pencatatan penerimaan uang' : 'Pencatatan pengeluaran uang'}</div> : <label className="block text-xs font-semibold text-[#526158]">Arah transaksi<select className={`${inputClass} mt-1.5`} value={direction} onChange={(e) => setDirection(e.target.value as FinanceTransaction['direction'])}><option value="INCOME">Pemasukan</option><option value="EXPENSE">Pengeluaran</option><option value="TRANSFER">Transfer antar kas/bank</option></select></label>}
    <div className="grid gap-4 sm:grid-cols-2"><label className="block text-xs font-semibold text-[#526158]">Tanggal<input type="date" className={`${inputClass} mt-1.5`} value={date} onChange={(e) => setDate(e.target.value)} required /></label><label className="block text-xs font-semibold text-[#526158]">Akun kas/bank {direction === 'TRANSFER' ? 'sumber' : ''}<select className={`${inputClass} mt-1.5`} value={accountId} onChange={(e) => setAccountId(e.target.value)} required>{accounts.filter((account) => account.isActive).map((account) => <option key={account.id} value={account.id}>{account.name}</option>)}</select></label></div>
    {direction === 'TRANSFER' && <label className="block text-xs font-semibold text-[#526158]">Akun kas/bank tujuan<select className={`${inputClass} mt-1.5`} value={targetAccountId} onChange={(e) => setTargetAccountId(e.target.value)} required>{accounts.filter((account) => account.isActive && account.id !== accountId).map((account) => <option key={account.id} value={account.id}>{account.name}</option>)}</select></label>}
    <label className="block text-xs font-semibold text-[#526158]">Kategori<select className={`${inputClass} mt-1.5`} value={categoryId} onChange={(e) => setCategoryId(e.target.value)} required>{availableCategories.map((category) => <option key={category.id} value={category.id}>{category.name}</option>)}</select></label>
    <label className="block text-xs font-semibold text-[#526158]">Deskripsi<input className={`${inputClass} mt-1.5`} value={description} onChange={(e) => setDescription(e.target.value)} placeholder="Mis. penerimaan setoran simpanan" required /></label>
    <label className="block text-xs font-semibold text-[#526158]">Nominal (Rp)<input inputMode="numeric" className={`${inputClass} mt-1.5`} value={amountText} onChange={(e) => setAmountText(e.target.value.replace(/[^0-9]/g, ''))} placeholder="0" required /></label>
    <div className="rounded-xl border border-blue-100 bg-blue-50 p-3 text-[11px] leading-5 text-blue-900">Transaksi baru berstatus <strong>Pending Verification</strong>. Bendahara dapat memverifikasi, kemudian mem-posting agar memengaruhi laporan arus kas.</div>
    {error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-xs text-red-700">{error}</p>}
    <div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button type="submit" className={buttonPrimary}>Simpan transaksi</button></div>
  </form>
}

function CashBankForm({ value, accounts, onSave, onCancel }: { value?: CashBankAccount; accounts: CashBankAccount[]; onSave: (account: CashBankAccount) => void; onCancel: () => void }) {
  const [name, setName] = useState(value?.name ?? '')
  const [type, setType] = useState<CashBankAccount['type']>(value?.type ?? 'CASH')
  const [bankName, setBankName] = useState(value?.bankName ?? '')
  const [accountNumber, setAccountNumber] = useState(value?.accountNumber ?? '')
  const [accountOwner, setAccountOwner] = useState(value?.accountOwner ?? 'Koperasi Berkah Bersama')
  const [accountingAccountId, setAccountingAccountId] = useState(value?.accountingAccountId ?? 'ACC-1000')
  const submit = (event: FormEvent) => { event.preventDefault(); if (!name.trim() || !accountingAccountId) return; onSave({ id: value?.id ?? `CASH-${Date.now()}`, name: name.trim(), type, bankName: type === 'BANK' ? bankName.trim() : undefined, accountNumber: type === 'BANK' ? accountNumber.trim() : undefined, accountOwner: accountOwner.trim(), accountingAccountId, isActive: value?.isActive ?? true }) }
  return <form onSubmit={submit} className="space-y-4">
    <label className="block text-xs font-semibold text-[#526158]">Nama akun<input className={`${inputClass} mt-1.5`} value={name} onChange={(e) => setName(e.target.value)} required placeholder="Kas Kecil / Bank BRI" /></label>
    <label className="block text-xs font-semibold text-[#526158]">Jenis akun<select className={`${inputClass} mt-1.5`} value={type} onChange={(e) => setType(e.target.value as CashBankAccount['type'])}><option value="CASH">Kas</option><option value="BANK">Bank</option><option value="PETTY_CASH">Kas kecil</option></select></label>
    {type === 'BANK' && <div className="grid gap-4 sm:grid-cols-2"><label className="block text-xs font-semibold text-[#526158]">Nama bank<input className={`${inputClass} mt-1.5`} value={bankName} onChange={(e) => setBankName(e.target.value)} required /></label><label className="block text-xs font-semibold text-[#526158]">Nomor rekening<input className={`${inputClass} mt-1.5`} value={accountNumber} onChange={(e) => setAccountNumber(e.target.value)} required /></label></div>}
    <label className="block text-xs font-semibold text-[#526158]">Pemilik akun<input className={`${inputClass} mt-1.5`} value={accountOwner} onChange={(e) => setAccountOwner(e.target.value)} required /></label>
    <label className="block text-xs font-semibold text-[#526158]">Akun buku besar<select className={`${inputClass} mt-1.5`} value={accountingAccountId} onChange={(e) => setAccountingAccountId(e.target.value)}>{accounts.map((account) => <option key={account.id} value={account.id}>{account.code} — {account.name}</option>)}</select></label>
    <div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button type="submit" className={buttonPrimary}>Simpan akun kas/bank</button></div>
  </form>
}

function CategoryForm({ value, accounts, onSave, onCancel }: { value?: FinanceCategory; accounts: AccountingAccount[]; onSave: (category: FinanceCategory) => void; onCancel: () => void }) {
  const [code, setCode] = useState(value?.code ?? '')
  const [name, setName] = useState(value?.name ?? '')
  const [direction, setDirection] = useState<FinanceCategory['direction']>(value?.direction ?? 'INCOME')
  const [accountingAccountId, setAccountingAccountId] = useState(value?.accountingAccountId ?? accounts.find((account) => account.isActive)?.id ?? '')
  const [error, setError] = useState('')
  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (!code.trim() || !name.trim()) { setError('Kode dan nama kategori wajib diisi.'); return }
    if (direction !== 'TRANSFER' && !accounts.some((account) => account.id === accountingAccountId && account.isActive)) { setError('Pilih akun buku besar aktif untuk kategori ini.'); return }
    onSave({ id: value?.id ?? `CAT-${Date.now()}`, code: code.trim().toUpperCase().replace(/\s+/g, '_'), name: name.trim(), direction, accountingAccountId: direction === 'TRANSFER' ? undefined : accountingAccountId, isActive: value?.isActive ?? true })
  }
  return <form onSubmit={submit} className="space-y-4"><label className="block text-xs font-semibold text-[#526158]">Kode kategori<input className={`${inputClass} mt-1.5`} value={code} onChange={(e) => setCode(e.target.value)} required /></label><label className="block text-xs font-semibold text-[#526158]">Nama kategori<input className={`${inputClass} mt-1.5`} value={name} onChange={(e) => setName(e.target.value)} required /></label><label className="block text-xs font-semibold text-[#526158]">Arah default<select className={`${inputClass} mt-1.5`} value={direction} onChange={(e) => setDirection(e.target.value as FinanceCategory['direction'])}><option value="INCOME">Pemasukan</option><option value="EXPENSE">Pengeluaran</option><option value="TRANSFER">Transfer</option></select></label>{direction !== 'TRANSFER' && <label className="block text-xs font-semibold text-[#526158]">Akun buku besar tujuan<select className={`${inputClass} mt-1.5`} value={accountingAccountId} onChange={(e) => setAccountingAccountId(e.target.value)} required>{accounts.filter((account) => account.isActive).map((account) => <option key={account.id} value={account.id}>{account.code} — {account.name}</option>)}</select><span className="mt-1 block text-[10px] font-normal leading-4 text-[#7A857F]">Akun ini dipakai ketika transaksi diposting ke jurnal umum.</span></label>}{error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-xs text-red-700">{error}</p>}<div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button type="submit" className={buttonPrimary}>Simpan kategori</button></div></form>
}

function ExpenseForm({ categories, onSave, onCancel, userName }: { categories: FinanceCategory[]; onSave: (expense: OperatingExpense) => void; onCancel: () => void; userName: string }) {
  const [date, setDate] = useState(new Date().toISOString().slice(0, 10))
  const [categoryId, setCategoryId] = useState(categories.find((category) => category.direction === 'EXPENSE')?.id ?? '')
  const [description, setDescription] = useState('')
  const [payee, setPayee] = useState('')
  const [receiptNumber, setReceiptNumber] = useState('')
  const [amountText, setAmountText] = useState('')
  const [notes, setNotes] = useState('')
  const [error, setError] = useState('')
  const submit = (event: FormEvent) => { event.preventDefault(); const amount = Number(amountText); if (!description.trim() || !categoryId || !date || !Number.isFinite(amount) || amount <= 0) { setError('Lengkapi tanggal, kategori, deskripsi, dan nominal lebih dari nol.'); return }; onSave({ id: `EXP-${Date.now()}`, referenceNumber: `BOP-${date.slice(0, 4)}-${String(Date.now()).slice(-6)}`, date, categoryId, description: description.trim(), amount, payee: payee.trim() || undefined, receiptNumber: receiptNumber.trim() || undefined, status: 'PENDING_APPROVAL', recordedBy: userName, notes: notes.trim() || undefined }) }
  return <form onSubmit={submit} className="space-y-4"><div className="grid gap-4 sm:grid-cols-2"><label className="block text-xs font-semibold text-[#526158]">Tanggal<input type="date" className={`${inputClass} mt-1.5`} value={date} onChange={(e) => setDate(e.target.value)} required /></label><label className="block text-xs font-semibold text-[#526158]">Kategori<select className={`${inputClass} mt-1.5`} value={categoryId} onChange={(e) => setCategoryId(e.target.value)} required>{categories.filter((category) => category.isActive && category.direction === 'EXPENSE').map((category) => <option value={category.id} key={category.id}>{category.name}</option>)}</select></label></div><label className="block text-xs font-semibold text-[#526158]">Uraian pengeluaran<input className={`${inputClass} mt-1.5`} value={description} onChange={(e) => setDescription(e.target.value)} required /></label><div className="grid gap-4 sm:grid-cols-2"><label className="block text-xs font-semibold text-[#526158]">Penerima/vendor<input className={`${inputClass} mt-1.5`} value={payee} onChange={(e) => setPayee(e.target.value)} /></label><label className="block text-xs font-semibold text-[#526158]">Nomor kuitansi<input className={`${inputClass} mt-1.5`} value={receiptNumber} onChange={(e) => setReceiptNumber(e.target.value)} /></label></div><label className="block text-xs font-semibold text-[#526158]">Nominal (Rp)<input inputMode="numeric" className={`${inputClass} mt-1.5`} value={amountText} onChange={(e) => setAmountText(e.target.value.replace(/[^0-9]/g, ''))} required /></label><label className="block text-xs font-semibold text-[#526158]">Catatan<textarea className={`${inputClass} mt-1.5 min-h-20 resize-y`} value={notes} onChange={(e) => setNotes(e.target.value)} /></label>{error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-xs text-red-700">{error}</p>}<div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={buttonSecondary} onClick={onCancel}>Batal</button><button type="submit" className={buttonPrimary}>Ajukan pengeluaran</button></div></form>
}

export default function FinanceWorkspace({ view }: { view: FinanceView }) {
  const dispatch = useAppDispatch()
  const { transactions, accounts, expenses, categories } = useAppSelector((state) => state.finance)
  const { accounts: chartAccounts, journals: accountingJournals, periods: accountingPeriods } = useAppSelector((state) => state.accounting)
  const { user } = useAuth()
  const params = useParams<{ id: string }>()
  const [searchParams, setSearchParams] = useSearchParams()
  const navigate = useNavigate()
  const [modalOpen, setModalOpen] = useState(searchParams.get('modal') === 'baru')
  const [editingAccount, setEditingAccount] = useState<CashBankAccount | undefined>()
  const [editingCategory, setEditingCategory] = useState<FinanceCategory | undefined>()
  const [message, setMessage] = useState('')
  const [search, setSearch] = useState('')
  const [expenseModalOpen, setExpenseModalOpen] = useState(false)

  useEffect(() => setModalOpen(searchParams.get('modal') === 'baru'), [searchParams])
  useEffect(() => setExpenseModalOpen(searchParams.get('modal') === 'baru'), [searchParams, view])

  const activeTransactions = useMemo(() => transactions.filter((transaction) => {
    const matchesView = view === 'income' ? transaction.direction === 'INCOME' : view === 'expenses' ? transaction.direction === 'EXPENSE' : true
    const matchesSearch = `${transaction.referenceNumber} ${transaction.description} ${transaction.status}`.toLowerCase().includes(search.toLowerCase())
    return matchesView && matchesSearch
  }), [transactions, search, view])
  const selectedTransaction = params.id
    ? transactions.find((transaction) => transaction.id === params.id || transaction.referenceNumber === params.id)
    : searchParams.get('detail')
      ? transactions.find((transaction) => transaction.id === searchParams.get('detail') || transaction.referenceNumber === searchParams.get('detail'))
      : undefined
  const canMutate = user?.role === 'ketua' || user?.role === 'bendahara'

  const closeTransactionModal = () => {
    setModalOpen(false)
    if (searchParams.has('modal')) { const next = new URLSearchParams(searchParams); next.delete('modal'); setSearchParams(next, { replace: true }) }
  }
  const saveTransaction = (transaction: FinanceTransaction) => {
    dispatch(financeActions.transactionSaved(transaction)); closeTransactionModal(); setMessage(`${transaction.referenceNumber} disimpan untuk verifikasi.`)
  }
  const verifyTransaction = (transaction: FinanceTransaction) => {
    dispatch(financeActions.transactionSaved({ ...transaction, status: 'VERIFIED', verifiedBy: user?.name }))
    setMessage(`${transaction.referenceNumber} berhasil diverifikasi.`)
  }
  const postLedgerTransaction = (transaction: FinanceTransaction): boolean => {
    if (transaction.status !== 'VERIFIED') { setMessage('Transaksi harus diverifikasi sebelum diposting.'); return false }
    const duplicateJournal = accountingJournals.find((journal) => journal.financeTransactionId === transaction.id)
    if (duplicateJournal) {
      if (duplicateJournal.status === 'POSTED') {
        dispatch(financeActions.transactionSaved({ ...transaction, status: 'POSTED', postedAt: transaction.postedAt ?? duplicateJournal.postedAt ?? new Date().toISOString() }))
        setMessage(`${transaction.referenceNumber} sudah memiliki jurnal posted; transaksi disinkronkan tanpa membuat jurnal ganda.`)
        return true
      }
      setMessage(`Transaksi sudah terhubung dengan jurnal ${duplicateJournal.number}. Periksa jurnal tersebut sebelum melanjutkan.`)
      return false
    }

    const category = categories.find((item) => item.id === transaction.categoryId && item.isActive)
    const sourceCashBank = accounts.find((item) => item.id === transaction.cashBankAccountId && item.isActive)
    const targetCashBank = transaction.direction === 'TRANSFER' ? accounts.find((item) => item.id === transaction.targetCashBankAccountId && item.isActive) : undefined
    const period: AccountingPeriod | undefined = accountingPeriods.find((item) => item.status === 'OPEN' && transaction.date >= item.startDate && transaction.date <= item.endDate)
    const cashAccount = chartAccounts.find((item) => item.id === sourceCashBank?.accountingAccountId && item.isActive)
    const targetLedgerAccount = chartAccounts.find((item) => item.id === targetCashBank?.accountingAccountId && item.isActive)
    const categoryLedgerAccount = chartAccounts.find((item) => item.id === category?.accountingAccountId && item.isActive)

    if (!category) { setMessage('Kategori transaksi tidak ditemukan atau tidak aktif.'); return false }
    if (!sourceCashBank || !cashAccount) { setMessage('Akun kas/bank sumber belum terhubung ke akun buku besar yang aktif.'); return false }
    if (!period) { setMessage(`Tidak ada periode akuntansi terbuka untuk tanggal ${transaction.date}. Buka periode terkait terlebih dahulu.`); return false }
    if (transaction.direction === 'TRANSFER' && (!targetCashBank || !targetLedgerAccount || targetCashBank.id === sourceCashBank.id || targetLedgerAccount.id === cashAccount.id)) { setMessage('Akun sumber dan tujuan transfer harus aktif dan berbeda pada kas/bank maupun buku besar.'); return false }
    if (transaction.direction !== 'TRANSFER' && (!categoryLedgerAccount || category.direction !== transaction.direction)) { setMessage('Kategori harus memiliki arah yang sesuai dan terhubung ke akun buku besar aktif. Periksa menu Kategori Transaksi.'); return false }
    if (!Number.isFinite(transaction.amount) || transaction.amount <= 0) { setMessage('Nominal transaksi tidak valid.'); return false }

    let lines: JournalLine[]
    if (transaction.direction === 'INCOME') {
      lines = [
        { id: `JL-${transaction.id}-D`, accountingAccountId: cashAccount.id, description: sourceCashBank.name, debit: transaction.amount, credit: 0 },
        { id: `JL-${transaction.id}-K`, accountingAccountId: categoryLedgerAccount!.id, description: category.name, debit: 0, credit: transaction.amount },
      ]
    } else if (transaction.direction === 'EXPENSE') {
      lines = [
        { id: `JL-${transaction.id}-D`, accountingAccountId: categoryLedgerAccount!.id, description: category.name, debit: transaction.amount, credit: 0 },
        { id: `JL-${transaction.id}-K`, accountingAccountId: cashAccount.id, description: sourceCashBank.name, debit: 0, credit: transaction.amount },
      ]
    } else {
      lines = [
        { id: `JL-${transaction.id}-D`, accountingAccountId: targetLedgerAccount!.id, description: targetCashBank!.name, debit: transaction.amount, credit: 0 },
        { id: `JL-${transaction.id}-K`, accountingAccountId: cashAccount.id, description: sourceCashBank.name, debit: 0, credit: transaction.amount },
      ]
    }

    const year = transaction.date.slice(0, 4)
    const sameYearCount = accountingJournals.filter((journal) => journal.date.startsWith(year)).length
    const timestamp = new Date().toISOString()
    const journal: GeneralJournal = {
      id: `JRN-FIN-${transaction.id}`,
      number: `JU-${year}-${String(sameYearCount + 1).padStart(3, '0')}`,
      accountingPeriodId: period.id,
      date: transaction.date,
      type: 'TRANSACTION',
      description: `${transaction.referenceNumber} — ${transaction.description}`,
      financeTransactionId: transaction.id,
      status: 'POSTED',
      createdBy: user?.name ?? transaction.createdBy,
      postedBy: user?.name ?? transaction.createdBy,
      postedAt: timestamp,
      lines,
      totalDebit: transaction.amount,
      totalCredit: transaction.amount,
    }
    dispatch(accountingActions.journalSaved(journal))
    dispatch(financeActions.transactionSaved({ ...transaction, status: 'POSTED', postedAt: timestamp }))
    setMessage(`${transaction.referenceNumber} berhasil diposting sebagai ${journal.number}; jurnal debit dan kredit seimbang.`)
    return true
  }
  const postTransaction = (transaction: FinanceTransaction) => { postLedgerTransaction(transaction) }
  const saveAccount = (account: CashBankAccount) => { dispatch(financeActions.accountSaved(account)); setEditingAccount(undefined); setModalOpen(false); setMessage('Akun kas/bank berhasil disimpan.') }
  const saveCategory = (category: FinanceCategory) => { dispatch(financeActions.categorySaved(category)); setEditingCategory(undefined); setModalOpen(false); setMessage('Kategori transaksi berhasil disimpan.') }
  const closeExpenseModal = () => { setExpenseModalOpen(false); if (searchParams.has('modal')) { const next = new URLSearchParams(searchParams); next.delete('modal'); setSearchParams(next, { replace: true }) } }
  const saveExpense = (expense: OperatingExpense) => { dispatch(financeActions.expenseSaved(expense)); closeExpenseModal(); setMessage(`${expense.referenceNumber} diajukan untuk persetujuan.`) }
  const approveExpense = (expense: OperatingExpense) => { dispatch(financeActions.expenseSaved({ ...expense, status: 'APPROVED' })); setMessage(`${expense.referenceNumber} disetujui.`) }
  const payExpense = (expense: OperatingExpense) => {
    if (expense.status !== 'APPROVED') return
    if (expense.financeTransactionId || transactions.some((transaction) => transaction.sourceModule === 'PENGELUARAN' && transaction.sourceId === expense.id && transaction.status === 'POSTED')) {
      setMessage('Pengeluaran ini sudah terhubung ke transaksi posted. Hindari pembayaran ganda.')
      return
    }
    const cashAccountId = expense.cashBankAccountId ?? accounts.find((account) => account.isActive)?.id
    if (!cashAccountId) { setMessage('Buat atau aktifkan akun kas/bank terlebih dahulu.'); return }
    const timestamp = new Date().toISOString()
    const transaction: FinanceTransaction = {
      id: `FIN-EXP-${expense.id}`,
      referenceNumber: `TRX-${expense.date.slice(0, 4)}-${String(Date.now()).slice(-6)}`,
      date: expense.date,
      direction: 'EXPENSE',
      categoryId: expense.categoryId,
      cashBankAccountId: cashAccountId,
      amount: expense.amount,
      description: expense.description,
      sourceModule: 'PENGELUARAN',
      sourceId: expense.id,
      status: 'VERIFIED',
      createdBy: user?.name ?? expense.recordedBy,
      verifiedBy: user?.name ?? undefined,
    }
    dispatch(financeActions.transactionSaved(transaction))
    const posted = postLedgerTransaction(transaction)
    if (posted) {
      dispatch(financeActions.expenseSaved({ ...expense, status: 'PAID', cashBankAccountId: cashAccountId, financeTransactionId: transaction.id }))
    } else {
      dispatch(financeActions.transactionSaved({ ...transaction, status: 'CANCELLED' }))
    }
  }

  if (view === 'cash-bank') {
    return <div className="space-y-5"><WorkspaceHeader title="Kas & Bank" description="Kelola rekening kas/bank yang dipilih saat transaksi keuangan dibuat." actions={canMutate ? <button className={buttonPrimary} onClick={() => { setEditingAccount(undefined); setModalOpen(true) }}><CirclePlus size={14} /> Tambah akun</button> : undefined} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">{accounts.map((account) => <div key={account.id} className="rounded-2xl border border-[#DCE3DE] bg-white p-5 shadow-xs"><div className="flex items-start justify-between"><span className="rounded-xl bg-emerald-50 p-2.5 text-emerald-800"><CreditCard size={18} /></span><StatusPill status={account.isActive ? 'ACTIVE' : 'INACTIVE'} /></div><h2 className="mt-4 text-sm font-extrabold text-[#17211C]">{account.name}</h2><p className="mt-1 text-xs text-[#526158]">{account.type === 'BANK' ? account.bankName : account.type === 'PETTY_CASH' ? 'Kas kecil' : 'Kas tunai'}</p>{account.accountNumber && <p className="mt-1 text-xs text-[#7A857F]">Rekening · {account.accountNumber}</p>}<p className="mt-3 text-[10px] text-[#7A857F]">Terkait akun buku besar: {chartAccounts.find((item) => item.id === account.accountingAccountId)?.code ?? account.accountingAccountId}</p>{canMutate && <div className="mt-4 flex gap-2 border-t border-[#E8EDE8] pt-3"><button className={buttonSecondary} onClick={() => { setEditingAccount(account); setModalOpen(true) }}><Pencil size={13} /> Ubah</button><button className={buttonSecondary} onClick={() => dispatch(financeActions.accountSaved({ ...account, isActive: !account.isActive }))}>{account.isActive ? 'Nonaktifkan' : 'Aktifkan'}</button></div>}</div>)}{accounts.length === 0 && <div className="rounded-2xl border border-dashed border-[#DCE3DE] bg-white p-8 text-xs text-[#7A857F]">Belum ada akun kas/bank.</div>}</div><Modal isOpen={modalOpen} onClose={() => { setModalOpen(false); setEditingAccount(undefined) }} title={editingAccount ? 'Ubah akun kas/bank' : 'Tambah akun kas/bank'} subtitle="Setiap akun harus terhubung dengan akun buku besar" maxWidth="lg"><CashBankForm value={editingAccount} accounts={chartAccounts.filter((account) => account.type === 'ASSET')} onSave={saveAccount} onCancel={() => { setModalOpen(false); setEditingAccount(undefined) }} /></Modal></div>
  }

  if (view === 'categories') {
    return <div className="space-y-5"><WorkspaceHeader title="Kategori Transaksi" description="Kategori membedakan sumber penerimaan, jenis pengeluaran, dan transfer. Kategori yang telah dipakai transaksi sebaiknya dinonaktifkan, bukan dihapus." actions={canMutate ? <button className={buttonPrimary} onClick={() => { setEditingCategory(undefined); setModalOpen(true) }}><CirclePlus size={14} /> Tambah kategori</button> : undefined} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<SectionCard title="Daftar kategori" description={`${categories.length} kategori`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Kode</th><th className={tableHeadClass}>Nama kategori</th><th className={tableHeadClass}>Arah default</th><th className={tableHeadClass}>Transaksi terkait</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{categories.map((category) => <tr key={category.id}><td className={`${tableCellClass} font-mono font-bold`}>{category.code}</td><td className={tableCellClass}>{category.name}</td><td className={tableCellClass}>{category.direction}</td><td className={tableCellClass}>{transactions.filter((transaction) => transaction.categoryId === category.id).length}</td><td className={tableCellClass}><StatusPill status={category.isActive ? 'ACTIVE' : 'INACTIVE'} /></td><td className={tableCellClass}><div className="flex gap-1"><button className="rounded-lg p-2 text-emerald-800 hover:bg-emerald-50" onClick={() => { setEditingCategory(category); setModalOpen(true) }}><Pencil size={14} /></button>{!transactions.some((transaction) => transaction.categoryId === category.id) && <button className="rounded-lg p-2 text-red-600 hover:bg-red-50" onClick={() => dispatch(financeActions.categoryDeleted(category.id))}><Trash2 size={14} /></button>}</div></td></tr>)}</tbody></table></div></SectionCard><Modal isOpen={modalOpen} onClose={() => { setModalOpen(false); setEditingCategory(undefined) }} title={editingCategory ? 'Ubah kategori' : 'Tambah kategori'} subtitle="Kategori digunakan untuk klasifikasi transaksi" maxWidth="md"><CategoryForm value={editingCategory} accounts={chartAccounts} onSave={saveCategory} onCancel={() => { setModalOpen(false); setEditingCategory(undefined) }} /></Modal></div>
  }

  if (view === 'expenses') {
    const filteredExpenses = expenses.filter((expense) => `${expense.referenceNumber} ${expense.description} ${expense.payee ?? ''} ${expense.status}`.toLowerCase().includes(search.toLowerCase()))
    return <div className="space-y-5"><WorkspaceHeader title="Pengeluaran Operasional" description="Catat pengeluaran, ajukan persetujuan, dan lakukan pembayaran. Pembayaran membuat transaksi kas keluar pada ledger." actions={<><input className="rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs" placeholder="Cari pengeluaran" value={search} onChange={(e) => setSearch(e.target.value)} /><button className={buttonPrimary} onClick={() => setExpenseModalOpen(true)}><CirclePlus size={14} /> Pengeluaran baru</button></>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<div className="grid gap-4 sm:grid-cols-3"><MetricCard label="Total diajukan" value={fmt(expenses.filter((expense) => expense.status === 'PENDING_APPROVAL').reduce((sum, expense) => sum + expense.amount, 0))} note="Menunggu keputusan" tone="amber" /><MetricCard label="Total disetujui" value={fmt(expenses.filter((expense) => expense.status === 'APPROVED').reduce((sum, expense) => sum + expense.amount, 0))} note="Belum dibayar" tone="blue" /><MetricCard label="Total dibayar" value={fmt(expenses.filter((expense) => expense.status === 'PAID').reduce((sum, expense) => sum + expense.amount, 0))} note="Pengeluaran yang ditandai lunas" /></div><SectionCard title="Daftar pengeluaran" description={`${filteredExpenses.length} catatan`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Referensi</th><th className={tableHeadClass}>Tanggal</th><th className={tableHeadClass}>Uraian</th><th className={tableHeadClass}>Penerima</th><th className={`${tableHeadClass} text-right`}>Nominal</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{filteredExpenses.map((expense) => <tr key={expense.id}><td className={`${tableCellClass} whitespace-nowrap font-mono`}>{expense.referenceNumber}</td><td className={`${tableCellClass} whitespace-nowrap`}>{expense.date}</td><td className={`${tableCellClass} min-w-48`}>{expense.description}<span className="mt-1 block text-[10px] text-[#7A857F]">{categories.find((category) => category.id === expense.categoryId)?.name ?? expense.categoryId}</span></td><td className={tableCellClass}>{expense.payee ?? '—'}</td><td className={`${tableCellClass} whitespace-nowrap text-right font-semibold`}>{fmt(expense.amount)}</td><td className={tableCellClass}><StatusPill status={expense.status} /></td><td className={tableCellClass}><div className="flex flex-wrap gap-1">{canMutate && expense.status === 'PENDING_APPROVAL' && <button className="rounded-lg border border-emerald-200 bg-emerald-50 px-2.5 py-1.5 text-[10px] font-bold text-emerald-800" onClick={() => approveExpense(expense)}>Setujui</button>}{canMutate && expense.status === 'APPROVED' && <button className="rounded-lg bg-emerald-800 px-2.5 py-1.5 text-[10px] font-bold text-white" onClick={() => payExpense(expense)}>Bayar</button>}{canMutate && ['PENDING_APPROVAL', 'APPROVED'].includes(expense.status) && <button className="rounded-lg p-1.5 text-red-600 hover:bg-red-50" title="Batalkan" onClick={() => dispatch(financeActions.expenseSaved({ ...expense, status: 'CANCELLED' }))}><Trash2 size={13} /></button>}</div></td></tr>)}{filteredExpenses.length === 0 && <EmptyTableRow columns={7} />}</tbody></table></div></SectionCard><Modal isOpen={expenseModalOpen} onClose={closeExpenseModal} title="Pengeluaran baru" subtitle="Pengeluaran baru membutuhkan persetujuan sebelum dibayar" maxWidth="xl"><ExpenseForm categories={categories} userName={user?.name ?? 'Pengguna'} onSave={saveExpense} onCancel={closeExpenseModal} /></Modal></div>
  }

  const closeDetails = () => { if (searchParams.has('detail')) { const next = new URLSearchParams(searchParams); next.delete('detail'); setSearchParams(next, { replace: true }) } if (params.id) navigate('/admin/keuangan/transaksi') }
  return <div className="space-y-5"><WorkspaceHeader title={view === 'income' ? 'Pemasukan' : 'Transaksi Keuangan'} description="Pencatatan transaksi memiliki alur draft/verifikasi/posting. Laporan hanya menghitung transaksi berstatus posted." actions={<><input className="rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs" placeholder="Cari referensi/deskripsi" value={search} onChange={(e) => setSearch(e.target.value)} /><button className={buttonPrimary} onClick={() => { setModalOpen(true); const next = new URLSearchParams(searchParams); next.set('modal', 'baru'); setSearchParams(next, { replace: true }) }}><CirclePlus size={14} /> Transaksi baru</button></>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4"><MetricCard label="Penerimaan posted" value={fmt(transactions.filter((transaction) => transaction.status === 'POSTED' && transaction.direction === 'INCOME').reduce((sum, transaction) => sum + transaction.amount, 0))} note="Masuk ke laporan arus kas" /><MetricCard label="Pengeluaran posted" value={fmt(transactions.filter((transaction) => transaction.status === 'POSTED' && transaction.direction === 'EXPENSE').reduce((sum, transaction) => sum + transaction.amount, 0))} note="Termasuk pembelian dan pencairan" tone="amber" /><MetricCard label="Menunggu verifikasi" value={String(transactions.filter((transaction) => transaction.status === 'PENDING_VERIFICATION').length)} note="Perlu dicek oleh petugas" tone="blue" /><MetricCard label="Draft/verifikasi" value={String(transactions.filter((transaction) => ['DRAFT', 'VERIFIED'].includes(transaction.status)).length)} note="Belum terposting" tone="slate" /></div><SectionCard title={view === 'income' ? 'Daftar pemasukan' : 'Daftar transaksi'} description={`${activeTransactions.length} transaksi ditampilkan`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Referensi</th><th className={tableHeadClass}>Tanggal</th><th className={tableHeadClass}>Kategori</th><th className={tableHeadClass}>Deskripsi</th><th className={tableHeadClass}>Arah</th><th className={`${tableHeadClass} text-right`}>Nominal</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{activeTransactions.map((transaction) => <tr key={transaction.id}><td className={`${tableCellClass} whitespace-nowrap font-mono font-bold`}>{transaction.referenceNumber}</td><td className={`${tableCellClass} whitespace-nowrap`}>{transaction.date}</td><td className={`${tableCellClass} min-w-36`}>{categories.find((category) => category.id === transaction.categoryId)?.name ?? transaction.categoryId}</td><td className={`${tableCellClass} min-w-48`}>{transaction.description}</td><td className={tableCellClass}><span className="inline-flex items-center gap-1">{transaction.direction === 'INCOME' ? <ArrowDownLeft size={13} className="text-emerald-700" /> : <ArrowUpRight size={13} className="text-amber-700" />}{transaction.direction === 'INCOME' ? 'Masuk' : transaction.direction === 'EXPENSE' ? 'Keluar' : 'Transfer'}</span></td><td className={`${tableCellClass} whitespace-nowrap text-right font-semibold`}>{fmt(transaction.amount)}</td><td className={tableCellClass}><StatusPill status={transaction.status} /></td><td className={tableCellClass}><div className="flex flex-wrap gap-1"><button className="rounded-lg border border-[#DCE3DE] px-2 py-1.5 text-[10px] font-bold hover:bg-[#F8FAF7]" onClick={() => { const next = new URLSearchParams(searchParams); next.set('detail', transaction.id); setSearchParams(next, { replace: true }) }}>Detail</button>{canMutate && transaction.status === 'PENDING_VERIFICATION' && <button className="rounded-lg border border-emerald-200 bg-emerald-50 px-2 py-1.5 text-[10px] font-bold text-emerald-800" onClick={() => verifyTransaction(transaction)}>Verifikasi</button>}{canMutate && transaction.status === 'VERIFIED' && <button className="rounded-lg bg-emerald-800 px-2 py-1.5 text-[10px] font-bold text-white" onClick={() => postTransaction(transaction)}>Posting</button>}{canMutate && transaction.status !== 'POSTED' && transaction.status !== 'CANCELLED' && <button className="rounded-lg p-1.5 text-red-600 hover:bg-red-50" title="Batalkan transaksi" onClick={() => dispatch(financeActions.transactionSaved({ ...transaction, status: 'CANCELLED' }))}><Trash2 size={13} /></button>}</div></td></tr>)}{activeTransactions.length === 0 && <EmptyTableRow columns={8} />}</tbody></table></div></SectionCard>
    <Modal isOpen={modalOpen && !selectedTransaction} onClose={closeTransactionModal} title="Transaksi baru" subtitle="Transaksi harus diverifikasi sebelum diposting" maxWidth="xl"><TransactionForm view={view} categories={categories} accounts={accounts} userName={user?.name ?? 'Pengguna'} onSave={saveTransaction} onCancel={closeTransactionModal} /></Modal>
    <Modal isOpen={Boolean(selectedTransaction)} onClose={closeDetails} title={`Detail ${selectedTransaction?.referenceNumber ?? ''}`} subtitle={selectedTransaction?.description} maxWidth="lg">{selectedTransaction && <div className="space-y-4"><div className="grid gap-3 sm:grid-cols-2"><div className="rounded-xl bg-[#F8FAF7] p-3"><p className="text-[10px] text-[#7A857F]">Nominal</p><p className="mt-1 text-lg font-extrabold text-[#17211C]">{fmt(selectedTransaction.amount)}</p></div><div className="rounded-xl bg-[#F8FAF7] p-3"><p className="text-[10px] text-[#7A857F]">Status</p><div className="mt-2"><StatusPill status={selectedTransaction.status} /></div></div><div className="rounded-xl bg-[#F8FAF7] p-3"><p className="text-[10px] text-[#7A857F]">Tanggal</p><p className="mt-1 text-xs font-bold text-[#17211C]">{selectedTransaction.date}</p></div><div className="rounded-xl bg-[#F8FAF7] p-3"><p className="text-[10px] text-[#7A857F]">Akun kas/bank</p><p className="mt-1 text-xs font-bold text-[#17211C]">{accounts.find((account) => account.id === selectedTransaction.cashBankAccountId)?.name ?? '—'}</p></div></div><p className="text-xs leading-5 text-[#526158]">Kategori: {categories.find((category) => category.id === selectedTransaction.categoryId)?.name ?? selectedTransaction.categoryId}. Dibuat oleh {selectedTransaction.createdBy}.</p><div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button className={buttonSecondary} onClick={closeDetails}>Tutup</button>{canMutate && selectedTransaction.status === 'PENDING_VERIFICATION' && <button className={buttonPrimary} onClick={() => verifyTransaction(selectedTransaction)}>Verifikasi</button>}{canMutate && selectedTransaction.status === 'VERIFIED' && <button className={buttonPrimary} onClick={() => postTransaction(selectedTransaction)}>Posting transaksi</button>}</div></div>}</Modal>
  </div>
}
