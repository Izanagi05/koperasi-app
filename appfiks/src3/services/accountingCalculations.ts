import type { AccountingAccount, GeneralJournal, TrialBalanceRow } from '../types/cooperative-modules'
import type { BalanceSheet, FinancialAmount, ProfitAndLossStatement } from '../types/cooperative-reports'

export const DEMO_OPENING_CASH = 10_000_000

const sumByAccount = (journals: GeneralJournal[], asOfDate?: string) => {
  const balances = new Map<string, { debit: number; credit: number }>()
  journals
    .filter((journal) => journal.status === 'POSTED' && (!asOfDate || journal.date <= asOfDate))
    .forEach((journal) => journal.lines.forEach((line) => {
      const current = balances.get(line.accountingAccountId) ?? { debit: 0, credit: 0 }
      current.debit += line.debit
      current.credit += line.credit
      balances.set(line.accountingAccountId, current)
    }))
  return balances
}

export function accountMovement(accountId: string, journals: GeneralJournal[], asOfDate?: string) {
  return sumByAccount(journals, asOfDate).get(accountId) ?? { debit: 0, credit: 0 }
}

export function naturalBalance(account: AccountingAccount, debit: number, credit: number): number {
  return account.normalBalance === 'DEBIT' ? debit - credit : credit - debit
}

export function calculateTrialBalance(accounts: AccountingAccount[], journals: GeneralJournal[], asOfDate: string): {
  asOfDate: string; rows: TrialBalanceRow[]; totalDebit: number; totalCredit: number
} {
  const movements = sumByAccount(journals, asOfDate)
  const rows = accounts.filter((account) => account.isActive).map((account) => {
    const movement = movements.get(account.id) ?? { debit: 0, credit: 0 }
    const natural = naturalBalance(account, movement.debit, movement.credit)
    const debit = natural >= 0 && account.normalBalance === 'DEBIT' || natural < 0 && account.normalBalance === 'CREDIT'
      ? Math.abs(natural) : 0
    const credit = natural >= 0 && account.normalBalance === 'CREDIT' || natural < 0 && account.normalBalance === 'DEBIT'
      ? Math.abs(natural) : 0
    return { accountingAccountId: account.id, accountCode: account.code, accountName: account.name, debit, credit, balance: natural }
  }).filter((row) => row.debit !== 0 || row.credit !== 0)
  return {
    asOfDate,
    rows,
    totalDebit: rows.reduce((total, row) => total + row.debit, 0),
    totalCredit: rows.reduce((total, row) => total + row.credit, 0),
  }
}

function movementForCode(accounts: AccountingAccount[], movements: Map<string, { debit: number; credit: number }>, code: string) {
  const account = accounts.find((item) => item.code === code)
  if (!account) return 0
  const row = movements.get(account.id) ?? { debit: 0, credit: 0 }
  return naturalBalance(account, row.debit, row.credit)
}

function journalActivity(accounts: AccountingAccount[], journals: GeneralJournal[], description: RegExp, accountCode: string) {
  const target = accounts.find((account) => account.code === accountCode)
  if (!target) return 0
  return journals
    .filter((journal) => journal.status === 'POSTED' && description.test(journal.description))
    .reduce((sum, journal) => sum + journal.lines
      .filter((line) => line.accountingAccountId === target.id)
      .reduce((lineSum, line) => lineSum + line.debit - line.credit, 0), 0)
}

export function calculateProfitAndLoss(
  cooperativeName: string,
  accounts: AccountingAccount[],
  journals: GeneralJournal[],
  year: number,
): ProfitAndLossStatement {
  const startDate = `${year}-01-01`
  const endDate = `${year}-12-31`
  const inYear = journals.filter((journal) => journal.date >= startDate && journal.date <= endDate && journal.status === 'POSTED')
  const movements = sumByAccount(inYear)
  const accountAmount = (code: string) => movementForCode(accounts, movements, code)
  const penjualan = accountAmount('4000')
  const jasaPinjaman = accountAmount('4010')
  const bungaBank = accountAmount('4020')
  const hpp = accountAmount('5000')
  const persediaanAwal = journalActivity(accounts, inYear, /saldo awal/i, '1200')
  const pembelian = journalActivity(accounts, inYear, /pembelian barang dagangan/i, '1200')
  const persediaanAkhir = accountAmount('1200')
  const expenseAccounts = accounts.filter((account) => account.type === 'EXPENSE' && account.code.startsWith('600') && account.isActive)
  const bebanUsaha: FinancialAmount[] = expenseAccounts.map((account) => ({
    akun: account.name,
    currentYear: naturalBalance(account, (movements.get(account.id) ?? { debit: 0, credit: 0 }).debit, (movements.get(account.id) ?? { debit: 0, credit: 0 }).credit),
    previousYear: 0,
  })).filter((amount) => amount.currentYear !== 0)
  const jumlahBebanUsaha = bebanUsaha.reduce((total, item) => total + item.currentYear, 0)
  const pajakPenghasilan = accountAmount('7000')
  const pendapatanPenjualanBruto = penjualan - hpp
  const shuSebelumPajak = pendapatanPenjualanBruto + jasaPinjaman + bungaBank - jumlahBebanUsaha
  const shuSetelahPajak = shuSebelumPajak - pajakPenghasilan

  return {
    koperasi: cooperativeName,
    startDate,
    endDate,
    penjualan,
    persediaanAwal,
    pembelian,
    barangSiapDijual: persediaanAwal + pembelian,
    persediaanAkhir,
    hargaPokokPembelian: hpp,
    pendapatanPenjualanBruto,
    pendapatanJasaSimpanPinjam: jasaPinjaman,
    pendapatanBungaBank: bungaBank,
    partisipasiNetoAnggota: 0,
    bebanUsaha,
    jumlahBebanUsaha,
    shuSebelumPajak,
    pajakPenghasilan,
    shuSetelahPajak,
  }
}

export function calculateBalanceSheet(
  cooperativeName: string,
  accounts: AccountingAccount[],
  journals: GeneralJournal[],
  asOfDate: string,
  currentYearSurplus: number,
): BalanceSheet {
  const movements = sumByAccount(journals, asOfDate)
  const amount = (account: AccountingAccount) => {
    const row = movements.get(account.id) ?? { debit: 0, credit: 0 }
    const natural = naturalBalance(account, row.debit, row.credit)
    // Akumulasi penyusutan merupakan kontra aset, sehingga mengurangi total aset.
    if (account.type === 'ASSET' && account.normalBalance === 'CREDIT') return -natural
    return natural
  }
  const currentYear: FinancialAmount[] = accounts.filter((account) => account.isActive && ['ASSET', 'LIABILITY', 'EQUITY'].includes(account.type)).map((account) => ({
    akun: account.name,
    currentYear: amount(account),
    previousYear: 0,
  })).filter((row) => row.currentYear !== 0)
  const totalAssets = accounts.filter((account) => account.type === 'ASSET' && account.isActive).reduce((sum, account) => sum + amount(account), 0)
  const totalLiabilities = accounts.filter((account) => account.type === 'LIABILITY' && account.isActive).reduce((sum, account) => sum + amount(account), 0)
  const postedEquity = accounts.filter((account) => account.type === 'EQUITY' && account.isActive).reduce((sum, account) => sum + amount(account), 0)
  const totalEquity = postedEquity + currentYearSurplus
  if (currentYearSurplus !== 0) currentYear.push({ akun: 'SHU Tahun Berjalan Setelah Pajak', currentYear: currentYearSurplus, previousYear: 0 })
  return {
    koperasi: cooperativeName,
    asOfDate,
    currentYear,
    previousYear: [],
    totalAssets,
    totalLiabilities,
    totalEquity,
    totalLiabilitiesAndEquity: totalLiabilities + totalEquity,
  }
}

export function formatRupiah(value: number): string {
  return new Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', maximumFractionDigits: 0 }).format(value)
}
