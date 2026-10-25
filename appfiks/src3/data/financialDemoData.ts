import type {
  AccountingAccount,
  AccountingPeriod,
  CashBankAccount,
  FinanceCategory,
  FinanceTransaction,
  GeneralJournal,
  OperatingExpense,
  ShuAllocation,
  ShuCalculation,
  ShuDeductionRule,
  ShuPeriod,
  ShuPayment,
  ShuRecipient,
  ShuRecipientComponent,
  ShuScheme,
  ShuSchemeComponent,
} from '../types/cooperative-modules'
import type { MemberShuRow } from '../types/cooperative-reports'

/**
 * Data demonstrasi front-end untuk menampilkan alur akuntansi 2026.
 * Ganti/hidrasi data ini melalui API saat backend koperasi sudah tersedia.
 */
export const DEMO_ACCOUNTS: AccountingAccount[] = [
  { id: 'ACC-1000', code: '1000', name: 'Kas dan Setara Kas', type: 'ASSET', group: 'Aset Lancar', reportPosition: 'BALANCE_SHEET', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-1100', code: '1100', name: 'Piutang Pinjaman Anggota', type: 'ASSET', group: 'Aset Lancar', reportPosition: 'BALANCE_SHEET', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-1200', code: '1200', name: 'Persediaan Barang Dagangan', type: 'ASSET', group: 'Aset Lancar', reportPosition: 'BALANCE_SHEET', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-1500', code: '1500', name: 'Inventaris Kantor', type: 'ASSET', group: 'Aset Tetap', reportPosition: 'BALANCE_SHEET', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-1590', code: '1590', name: 'Akumulasi Penyusutan Inventaris', type: 'ASSET', group: 'Kontra Aset Tetap', reportPosition: 'BALANCE_SHEET', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-2000', code: '2000', name: 'Utang Usaha', type: 'LIABILITY', group: 'Kewajiban Lancar', reportPosition: 'BALANCE_SHEET', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-3000', code: '3000', name: 'Modal Awal Koperasi', type: 'EQUITY', group: 'Modal Sendiri', reportPosition: 'BALANCE_SHEET', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-3100', code: '3100', name: 'Simpanan Pokok Anggota', type: 'EQUITY', group: 'Modal Sendiri', reportPosition: 'BALANCE_SHEET', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-3110', code: '3110', name: 'Simpanan Wajib Anggota', type: 'EQUITY', group: 'Modal Sendiri', reportPosition: 'BALANCE_SHEET', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-4000', code: '4000', name: 'Penjualan Barang', type: 'REVENUE', group: 'Pendapatan Usaha', reportPosition: 'PHU', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-4010', code: '4010', name: 'Pendapatan Jasa Pinjaman', type: 'REVENUE', group: 'Pendapatan Usaha', reportPosition: 'PHU', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-4020', code: '4020', name: 'Pendapatan Bunga Bank', type: 'REVENUE', group: 'Pendapatan Lain-lain', reportPosition: 'PHU', normalBalance: 'CREDIT', isActive: true },
  { id: 'ACC-5000', code: '5000', name: 'Harga Pokok Penjualan', type: 'EXPENSE', group: 'Harga Pokok Penjualan', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6001', code: '6001', name: 'Beban Administrasi Bank', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6002', code: '6002', name: 'Beban Transportasi', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6003', code: '6003', name: 'Beban ATK', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6004', code: '6004', name: 'Beban Honor Karyawan', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6005', code: '6005', name: 'Beban Legalitas', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6006', code: '6006', name: 'Beban Rapat', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6007', code: '6007', name: 'Beban Sewa', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-6008', code: '6008', name: 'Beban Penyusutan Inventaris', type: 'EXPENSE', group: 'Beban Usaha', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
  { id: 'ACC-7000', code: '7000', name: 'Beban Pajak Penghasilan', type: 'EXPENSE', group: 'Pajak Penghasilan', reportPosition: 'PHU', normalBalance: 'DEBIT', isActive: true },
]

export const DEMO_PERIODS: AccountingPeriod[] = [
  { id: 'FY-2026', name: 'Tahun Buku 2026', startDate: '2026-01-01', endDate: '2026-12-31', status: 'OPEN' },
  { id: 'FY-2025', name: 'Tahun Buku 2025', startDate: '2025-01-01', endDate: '2025-12-31', status: 'CLOSED', closedBy: 'Ketua Koperasi', closedAt: '2026-01-05T09:00:00.000Z' },
]

const journalLine = (accountingAccountId: string, debit: number, credit: number, description?: string) => ({
  id: `${accountingAccountId}-${debit}-${credit}-${description ?? 'line'}`,
  accountingAccountId,
  debit,
  credit,
  description,
})

function journal(
  id: string,
  number: string,
  date: string,
  type: GeneralJournal['type'],
  description: string,
  lines: GeneralJournal['lines'],
): GeneralJournal {
  return {
    id,
    number,
    accountingPeriodId: 'FY-2026',
    date,
    type,
    description,
    status: 'POSTED',
    createdBy: 'Bendahara Demo',
    postedBy: 'Bendahara Demo',
    postedAt: `${date}T12:00:00.000Z`,
    lines,
    totalDebit: lines.reduce((sum, line) => sum + line.debit, 0),
    totalCredit: lines.reduce((sum, line) => sum + line.credit, 0),
  }
}

export const DEMO_JOURNALS: GeneralJournal[] = [
  journal('JRN-001', 'JU-2026-001', '2026-01-01', 'OPENING_BALANCE', 'Saldo awal kas, persediaan, dan inventaris', [
    journalLine('ACC-1000', 10_000_000, 0),
    journalLine('ACC-1200', 5_000_000, 0),
    journalLine('ACC-1500', 1_200_000, 0),
    journalLine('ACC-1590', 0, 400_000),
    journalLine('ACC-3000', 0, 15_800_000),
  ]),
  journal('JRN-002', 'JU-2026-002', '2026-12-20', 'TRANSACTION', 'Setoran simpanan pokok dan wajib anggota', [
    journalLine('ACC-1000', 4_165_000, 0),
    journalLine('ACC-3100', 0, 4_000_000),
    journalLine('ACC-3110', 0, 165_000),
  ]),
  journal('JRN-003', 'JU-2026-003', '2026-04-10', 'TRANSACTION', 'Pembelian barang dagangan', [
    journalLine('ACC-1200', 20_000_000, 0),
    journalLine('ACC-1000', 0, 20_000_000),
  ]),
  journal('JRN-004', 'JU-2026-004', '2026-12-18', 'TRANSACTION', 'Penjualan barang dagangan', [
    journalLine('ACC-1000', 25_000_000, 0),
    journalLine('ACC-4000', 0, 25_000_000),
  ]),
  journal('JRN-005', 'JU-2026-005', '2026-12-31', 'ADJUSTMENT', 'Pencatatan HPP barang terjual', [
    journalLine('ACC-5000', 21_000_000, 0),
    journalLine('ACC-1200', 0, 21_000_000),
  ]),
  journal('JRN-006', 'JU-2026-006', '2026-07-10', 'TRANSACTION', 'Pencairan pokok pinjaman anggota', [
    journalLine('ACC-1100', 6_000_000, 0),
    journalLine('ACC-1000', 0, 6_000_000),
  ]),
  journal('JRN-007', 'JU-2026-007', '2026-12-20', 'TRANSACTION', 'Penerimaan pengembalian pokok pinjaman', [
    journalLine('ACC-1000', 1_900_000, 0),
    journalLine('ACC-1100', 0, 1_900_000),
  ]),
  journal('JRN-008', 'JU-2026-008', '2026-12-20', 'TRANSACTION', 'Penerimaan fee administrasi pinjaman', [
    journalLine('ACC-1000', 270_000, 0),
    journalLine('ACC-4010', 0, 270_000),
  ]),
  journal('JRN-009', 'JU-2026-009', '2026-12-29', 'TRANSACTION', 'Pendapatan bunga bank', [
    journalLine('ACC-1000', 30_000, 0),
    journalLine('ACC-4020', 0, 30_000),
  ]),
  journal('JRN-010', 'JU-2026-010', '2026-12-30', 'TRANSACTION', 'Biaya operasional tahun buku 2026', [
    journalLine('ACC-6001', 100_000, 0),
    journalLine('ACC-6002', 150_000, 0),
    journalLine('ACC-6003', 200_000, 0),
    journalLine('ACC-6004', 500_000, 0),
    journalLine('ACC-6005', 100_000, 0),
    journalLine('ACC-6006', 150_000, 0),
    journalLine('ACC-6007', 300_000, 0),
    journalLine('ACC-1000', 0, 1_500_000),
  ]),
  journal('JRN-011', 'JU-2026-011', '2026-12-31', 'DEPRECIATION', 'Penyusutan inventaris kantor tahun 2026', [
    journalLine('ACC-6008', 200_000, 0),
    journalLine('ACC-1590', 0, 200_000),
  ]),
  journal('JRN-012', 'JU-2026-012', '2026-12-31', 'TRANSACTION', 'Pembayaran pajak penghasilan (angka simulasi)', [
    journalLine('ACC-7000', 200_000, 0),
    journalLine('ACC-1000', 0, 200_000),
  ]),
]

export const DEMO_CASH_BANK_ACCOUNTS: CashBankAccount[] = [
  { id: 'CASH-MAIN', name: 'Kas & Bank Operasional', type: 'CASH', accountingAccountId: 'ACC-1000', accountOwner: 'Koperasi Berkah Bersama', isActive: true },
]

export const DEMO_FINANCE_CATEGORIES: FinanceCategory[] = [
  { id: 'CAT-SAVINGS', code: 'SIMPANAN_ANGGOTA', name: 'Simpanan Anggota (kategori gabungan lama)', direction: 'INCOME', accountingAccountId: 'ACC-3100', isActive: true },
  { id: 'CAT-BASIC-SAVINGS', code: 'SIMPANAN_POKOK', name: 'Simpanan Pokok Anggota', direction: 'INCOME', accountingAccountId: 'ACC-3100', isActive: true },
  { id: 'CAT-MANDATORY-SAVINGS', code: 'SIMPANAN_WAJIB', name: 'Simpanan Wajib Anggota', direction: 'INCOME', accountingAccountId: 'ACC-3110', isActive: true },
  { id: 'CAT-SALES', code: 'PENJUALAN', name: 'Penjualan Barang', direction: 'INCOME', accountingAccountId: 'ACC-4000', isActive: true },
  { id: 'CAT-LOAN-REPAYMENT', code: 'ANGSURAN_POKOK', name: 'Pengembalian Pokok Pinjaman', direction: 'INCOME', accountingAccountId: 'ACC-1100', isActive: true },
  { id: 'CAT-LOAN-FEE', code: 'FEE_PINJAMAN', name: 'Jasa/Administrasi Pinjaman', direction: 'INCOME', accountingAccountId: 'ACC-4010', isActive: true },
  { id: 'CAT-BANK-INTEREST', code: 'BUNGA_BANK', name: 'Pendapatan Bunga Bank', direction: 'INCOME', accountingAccountId: 'ACC-4020', isActive: true },
  { id: 'CAT-PURCHASE', code: 'PEMBELIAN_BARANG', name: 'Pembelian Barang Dagangan', direction: 'EXPENSE', accountingAccountId: 'ACC-1200', isActive: true },
  { id: 'CAT-LOAN-DISBURSEMENT', code: 'PENCAIRAN_PINJAMAN', name: 'Pencairan Pinjaman', direction: 'EXPENSE', accountingAccountId: 'ACC-1100', isActive: true },
  { id: 'CAT-OPERATIONS', code: 'BEBAN_OPERASIONAL', name: 'Beban Operasional Tunai', direction: 'EXPENSE', accountingAccountId: 'ACC-6001', isActive: true },
  { id: 'CAT-TAX', code: 'PAJAK', name: 'Pajak Penghasilan (Simulasi)', direction: 'EXPENSE', accountingAccountId: 'ACC-7000', isActive: true },
  { id: 'CAT-TRANSFER', code: 'TRANSFER_INTERNAL', name: 'Transfer Antar Kas/Bank', direction: 'TRANSFER', isActive: true },
]

function financeTransaction(
  id: string,
  referenceNumber: string,
  date: string,
  direction: FinanceTransaction['direction'],
  categoryId: string,
  amount: number,
  description: string,
  sourceModule: string,
): FinanceTransaction {
  return {
    id,
    referenceNumber,
    date,
    direction,
    categoryId,
    cashBankAccountId: 'CASH-MAIN',
    amount,
    description,
    sourceModule,
    status: 'POSTED',
    createdBy: 'Bendahara Demo',
    postedAt: `${date}T12:00:00.000Z`,
  }
}

export const DEMO_FINANCE_TRANSACTIONS: FinanceTransaction[] = [
  financeTransaction('FIN-001', 'TRX-2026-001', '2026-12-20', 'INCOME', 'CAT-SAVINGS', 4_165_000, 'Setoran simpanan pokok dan wajib', 'SIMPANAN'),
  financeTransaction('FIN-002', 'TRX-2026-002', '2026-12-18', 'INCOME', 'CAT-SALES', 25_000_000, 'Penerimaan penjualan barang dagangan', 'PERSEDIAAN'),
  financeTransaction('FIN-003', 'TRX-2026-003', '2026-12-20', 'INCOME', 'CAT-LOAN-REPAYMENT', 1_900_000, 'Pengembalian pokok pinjaman anggota', 'PINJAMAN'),
  financeTransaction('FIN-004', 'TRX-2026-004', '2026-12-20', 'INCOME', 'CAT-LOAN-FEE', 270_000, 'Pendapatan jasa/administrasi pinjaman', 'PINJAMAN'),
  financeTransaction('FIN-005', 'TRX-2026-005', '2026-12-29', 'INCOME', 'CAT-BANK-INTEREST', 30_000, 'Pendapatan bunga bank', 'KEUANGAN'),
  financeTransaction('FIN-006', 'TRX-2026-006', '2026-04-10', 'EXPENSE', 'CAT-PURCHASE', 20_000_000, 'Pembayaran pembelian barang dagangan', 'PERSEDIAAN'),
  financeTransaction('FIN-007', 'TRX-2026-007', '2026-07-10', 'EXPENSE', 'CAT-LOAN-DISBURSEMENT', 6_000_000, 'Pencairan pinjaman kepada anggota', 'PINJAMAN'),
  financeTransaction('FIN-008', 'TRX-2026-008', '2026-12-30', 'EXPENSE', 'CAT-OPERATIONS', 1_500_000, 'Pembayaran beban operasional (tunai)', 'KEUANGAN'),
  financeTransaction('FIN-009', 'TRX-2026-009', '2026-12-31', 'EXPENSE', 'CAT-TAX', 200_000, 'Pembayaran pajak penghasilan (angka simulasi)', 'KEUANGAN'),
]

export const DEMO_OPERATING_EXPENSES: OperatingExpense[] = [
  { id: 'EXP-001', referenceNumber: 'BOP-2026-001', date: '2026-12-30', categoryId: 'CAT-OPERATIONS', description: 'Biaya operasional tunai selama 2026', amount: 1_500_000, status: 'PAID', recordedBy: 'Bendahara Demo', cashBankAccountId: 'CASH-MAIN', receiptNumber: 'KW-2026-001', notes: 'Rincian PHU: admin bank, transport, ATK, honor, legalitas, rapat, dan sewa.' },
]

export const DEMO_SHU_SCHEME: ShuScheme = {
  id: 'SHU-SCHEME-2026', code: 'SHU-2026-DEMO', name: 'Skema Pembagian SHU Tahun Buku 2026 (Simulasi)',
  description: 'Skema demonstrasi yang mengikuti satu versi lembar pembagian SHU; konfirmasi dengan keputusan resmi koperasi tetap diperlukan.',
  fiscalYear: 2026, validFrom: '2026-01-01', validUntil: '2026-12-31', allocationBasis: 'SHU setelah pajak', status: 'DRAFT',
}

export const DEMO_SHU_COMPONENTS: ShuSchemeComponent[] = [
  { id: 'SHUC-MEMBER', schemeId: DEMO_SHU_SCHEME.id, code: 'ANGGOTA', name: 'SHU Anggota', hierarchyLevel: 1, percentage: 40, percentageBasis: 'TOTAL_SHU', distributionMethod: 'FIXED', recipientType: 'GROUP', calculationBasisCode: 'SHU_SETELAH_PAJAK', displayOrder: 1, isActive: true },
  { id: 'SHUC-MANAGEMENT', schemeId: DEMO_SHU_SCHEME.id, code: 'PENGURUS', name: 'Pengurus, Pengawas, dan Karyawan', hierarchyLevel: 1, percentage: 20, percentageBasis: 'TOTAL_SHU', distributionMethod: 'FIXED', recipientType: 'GROUP', calculationBasisCode: 'SHU_SETELAH_PAJAK', displayOrder: 2, isActive: true },
  { id: 'SHUC-EDUCATION', schemeId: DEMO_SHU_SCHEME.id, code: 'PENDIDIKAN', name: 'Dana Pendidikan', hierarchyLevel: 1, percentage: 5, percentageBasis: 'TOTAL_SHU', distributionMethod: 'FIXED', recipientType: 'FUND', calculationBasisCode: 'SHU_SETELAH_PAJAK', displayOrder: 3, isActive: true },
  { id: 'SHUC-SOCIAL', schemeId: DEMO_SHU_SCHEME.id, code: 'SOSIAL', name: 'Dana Sosial', hierarchyLevel: 1, percentage: 3, percentageBasis: 'TOTAL_SHU', distributionMethod: 'FIXED', recipientType: 'FUND', calculationBasisCode: 'SHU_SETELAH_PAJAK', displayOrder: 4, isActive: true },
  { id: 'SHUC-WILKER', schemeId: DEMO_SHU_SCHEME.id, code: 'WILKER', name: 'Pembangunan Wilker', hierarchyLevel: 1, percentage: 2, percentageBasis: 'TOTAL_SHU', distributionMethod: 'FIXED', recipientType: 'FUND', calculationBasisCode: 'SHU_SETELAH_PAJAK', displayOrder: 5, isActive: true },
  { id: 'SHUC-RESERVE', schemeId: DEMO_SHU_SCHEME.id, code: 'CADANGAN', name: 'Cadangan Umum', hierarchyLevel: 1, percentage: 30, percentageBasis: 'TOTAL_SHU', distributionMethod: 'FIXED', recipientType: 'FUND', calculationBasisCode: 'SHU_SETELAH_PAJAK', displayOrder: 6, isActive: true },
  { id: 'SHUC-SAVINGS', schemeId: DEMO_SHU_SCHEME.id, parentComponentId: 'SHUC-MEMBER', code: 'JASA_SIMPANAN', name: 'Jasa Simpanan', hierarchyLevel: 2, percentage: 25, percentageBasis: 'PARENT_ALLOCATION', distributionMethod: 'SAVINGS', recipientType: 'MEMBER', calculationBasisCode: 'TOTAL_SIMPANAN', displayOrder: 1, isActive: true },
  { id: 'SHUC-LOAN', schemeId: DEMO_SHU_SCHEME.id, parentComponentId: 'SHUC-MEMBER', code: 'JASA_PINJAMAN', name: 'Jasa Pinjaman', hierarchyLevel: 2, percentage: 25, percentageBasis: 'PARENT_ALLOCATION', distributionMethod: 'LOAN_SERVICE', recipientType: 'MEMBER', calculationBasisCode: 'JASA_PINJAMAN_DIBAYAR', displayOrder: 2, isActive: true },
  { id: 'SHUC-PURCHASES', schemeId: DEMO_SHU_SCHEME.id, parentComponentId: 'SHUC-MEMBER', code: 'JASA_PEMBELIAN', name: 'Jasa Pembelian', hierarchyLevel: 2, percentage: 50, percentageBasis: 'PARENT_ALLOCATION', distributionMethod: 'PURCHASES', recipientType: 'MEMBER', calculationBasisCode: 'PEMBELIAN_ANGGOTA', displayOrder: 3, isActive: true },
]

export const DEMO_SHU_PERIODS: ShuPeriod[] = [
  { id: 'SHU-PERIOD-2026', accountingPeriodId: 'FY-2026', fiscalYear: 2026, startDate: '2026-01-01', endDate: '2026-12-31', status: 'OPEN' },
]

export const DEMO_SHU_CALCULATIONS: ShuCalculation[] = [
  { id: 'SHU-CALC-2026-001', shuPeriodId: 'SHU-PERIOD-2026', schemeId: DEMO_SHU_SCHEME.id, version: 1, operatingSurplusBeforeTax: 2_600_000, taxesAndAdjustments: 200_000, distributionBasis: 2_400_000, totalAllocated: 2_400_000, allocationDifference: 0, status: 'DRAFT', calculatedBy: 'Bendahara Demo', notes: 'Angka mengikuti simulasi PHU tahun buku 2026, bukan laporan aktual.' },
]

export const DEMO_SHU_ALLOCATIONS: ShuAllocation[] = [
  { id: 'AL-MEMBER', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-MEMBER', basisAmount: 2_400_000, percentageSnapshot: 40, allocatedAmount: 960_000 },
  { id: 'AL-MANAGEMENT', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-MANAGEMENT', basisAmount: 2_400_000, percentageSnapshot: 20, allocatedAmount: 480_000 },
  { id: 'AL-EDUCATION', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-EDUCATION', basisAmount: 2_400_000, percentageSnapshot: 5, allocatedAmount: 120_000 },
  { id: 'AL-SOCIAL', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-SOCIAL', basisAmount: 2_400_000, percentageSnapshot: 3, allocatedAmount: 72_000 },
  { id: 'AL-WILKER', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-WILKER', basisAmount: 2_400_000, percentageSnapshot: 2, allocatedAmount: 48_000 },
  { id: 'AL-RESERVE', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-RESERVE', basisAmount: 2_400_000, percentageSnapshot: 30, allocatedAmount: 720_000 },
  { id: 'AL-MEMBER-SAVINGS', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-SAVINGS', basisAmount: 960_000, percentageSnapshot: 25, allocatedAmount: 240_000 },
  { id: 'AL-MEMBER-LOAN', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-LOAN', basisAmount: 960_000, percentageSnapshot: 25, allocatedAmount: 240_000 },
  { id: 'AL-MEMBER-PURCHASE', calculationId: 'SHU-CALC-2026-001', schemeComponentId: 'SHUC-PURCHASES', basisAmount: 960_000, percentageSnapshot: 50, allocatedAmount: 480_000 },
]

const scenarioRecipients = [
  { id: 'SHUR-ANDI', nameSnapshot: 'Andi', basicSavingsSnapshot: 1_000_000, mandatorySavingsSnapshot: 60_000, totalSavingsSnapshot: 1_060_000, remainingDebtSnapshot: 2_000_000, loanServiceSnapshot: 120_000, purchasesSnapshot: 3_000_000, grossShu: 407_747, totalDeductions: 40_775, netShu: 366_972 },
  { id: 'SHUR-BUDI', memberId: 'MEM-001', nameSnapshot: 'Budi Santoso', basicSavingsSnapshot: 1_000_000, mandatorySavingsSnapshot: 50_000, totalSavingsSnapshot: 1_050_000, remainingDebtSnapshot: 1_400_000, loanServiceSnapshot: 90_000, purchasesSnapshot: 1_800_000, grossShu: 284_504, totalDeductions: 28_450, netShu: 256_054 },
  { id: 'SHUR-CITRA', nameSnapshot: 'Citra', basicSavingsSnapshot: 1_000_000, mandatorySavingsSnapshot: 35_000, totalSavingsSnapshot: 1_035_000, remainingDebtSnapshot: 700_000, loanServiceSnapshot: 60_000, purchasesSnapshot: 900_000, grossShu: 184_973, totalDeductions: 18_497, netShu: 166_476 },
  { id: 'SHUR-DENI', nameSnapshot: 'Deni', basicSavingsSnapshot: 1_000_000, mandatorySavingsSnapshot: 20_000, totalSavingsSnapshot: 1_020_000, remainingDebtSnapshot: 0, loanServiceSnapshot: 0, purchasesSnapshot: 300_000, grossShu: 82_776, totalDeductions: 8_278, netShu: 74_498 },
]

export const DEMO_SHU_RECIPIENTS: ShuRecipient[] = scenarioRecipients.map((recipient) => ({
  ...recipient,
  calculationId: 'SHU-CALC-2026-001',
  recipientType: 'MEMBER',
  trainingSnapshot: 0,
  paymentStatus: recipient.id === 'SHUR-ANDI' ? 'PARTIALLY_PAID' : 'UNPAID',
}))

const recipientParts: Array<{ recipientId: string; savings: number; loan: number; purchases: number }> = [
  { recipientId: 'SHUR-ANDI', savings: 61_080, loan: 106_667, purchases: 240_000 },
  { recipientId: 'SHUR-BUDI', savings: 60_504, loan: 80_000, purchases: 144_000 },
  { recipientId: 'SHUR-CITRA', savings: 59_640, loan: 53_333, purchases: 72_000 },
  { recipientId: 'SHUR-DENI', savings: 58_776, loan: 0, purchases: 24_000 },
]

const totalMemberSavingsBasis = scenarioRecipients.reduce((sum, recipient) => sum + recipient.totalSavingsSnapshot, 0)
const totalLoanServiceBasis = scenarioRecipients.reduce((sum, recipient) => sum + recipient.loanServiceSnapshot, 0)
const totalPurchaseBasis = scenarioRecipients.reduce((sum, recipient) => sum + recipient.purchasesSnapshot, 0)

export const DEMO_SHU_RECIPIENT_COMPONENTS: ShuRecipientComponent[] = recipientParts.flatMap((part) => {
  const source = scenarioRecipients.find((recipient) => recipient.id === part.recipientId)
  const savingsBasis = source?.totalSavingsSnapshot ?? 0
  const loanBasis = source?.loanServiceSnapshot ?? 0
  const purchaseBasis = source?.purchasesSnapshot ?? 0
  return [
    { id: `${part.recipientId}-SIMP`, recipientResultId: part.recipientId, schemeComponentId: 'SHUC-SAVINGS', recipientBasisAmount: savingsBasis, collectiveBasisAmount: totalMemberSavingsBasis, percentageOfParent: savingsBasis / Math.max(1, totalMemberSavingsBasis) * 100, recipientShare: savingsBasis / Math.max(1, totalMemberSavingsBasis), componentAllocation: 240_000, shuAmount: part.savings },
    { id: `${part.recipientId}-PINJ`, recipientResultId: part.recipientId, schemeComponentId: 'SHUC-LOAN', recipientBasisAmount: loanBasis, collectiveBasisAmount: totalLoanServiceBasis, percentageOfParent: loanBasis / Math.max(1, totalLoanServiceBasis) * 100, recipientShare: loanBasis / Math.max(1, totalLoanServiceBasis), componentAllocation: 240_000, shuAmount: part.loan },
    { id: `${part.recipientId}-BELI`, recipientResultId: part.recipientId, schemeComponentId: 'SHUC-PURCHASES', recipientBasisAmount: purchaseBasis, collectiveBasisAmount: totalPurchaseBasis, percentageOfParent: purchaseBasis / Math.max(1, totalPurchaseBasis) * 100, recipientShare: purchaseBasis / Math.max(1, totalPurchaseBasis), componentAllocation: 480_000, shuAmount: part.purchases },
  ]
})

export const DEMO_SHU_DEDUCTION_RULES: ShuDeductionRule[] = [
  { id: 'SHU-TAX-10', code: 'POT-SHU-10', name: 'Potongan SHU anggota 10% (simulasi workbook)', type: 'TAX', method: 'PERCENTAGE', percentageValue: 10, basis: 'SHU bruto anggota', validFrom: '2026-01-01', isActive: true, legalBasis: 'Perlu verifikasi dasar pajak sebelum digunakan pada pembukuan aktual.', appointedBy: 'Belum ditetapkan' },
]

export const DEMO_MEMBER_SHU_ROWS: MemberShuRow[] = scenarioRecipients.map((recipient) => {
  const row = recipient as (typeof scenarioRecipients)[number]
  const components = recipientParts.find((item) => item.recipientId === row.id)
  const savings = components?.savings ?? 0
  const loan = components?.loan ?? 0
  const purchases = components?.purchases ?? 0
  return {
    memberId: 'memberId' in row && row.memberId ? row.memberId : row.id,
    memberNumber: row.id === 'SHUR-BUDI' ? 'AGT-2024-001' : `SIM-${row.id.replace('SHUR-', '')}`,
    memberName: row.nameSnapshot,
    simpananPokok: row.basicSavingsSnapshot,
    simpananWajib: row.mandatorySavingsSnapshot,
    jumlahSimpanan: row.totalSavingsSnapshot,
    shuSimpanan: savings,
    sisaHutang: row.remainingDebtSnapshot,
    jasaPinjaman: row.loanServiceSnapshot,
    shuJasaPinjaman: loan,
    shuPelatihan: purchases,
    totalShu: row.grossShu,
  }
})

export const DEMO_SHU_PAYMENTS: ShuPayment[] = [
  { id: 'SHUPAY-ANDI-001', recipientResultId: 'SHUR-ANDI', paymentDate: '2027-01-15', amount: 200_000, method: 'CASH', cashBankAccountId: 'CASH-MAIN', referenceNumber: 'BYR-SHU-2027-001', status: 'COMPLETED', processedBy: 'Bendahara Demo', notes: 'Pembayaran sebagian untuk demonstrasi sisa hak SHU.' },
]
