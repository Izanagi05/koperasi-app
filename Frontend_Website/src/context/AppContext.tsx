// Central Application Data Context with Realistic Mock Data & Ledger Mutations
// Strictly adheres to PRD.md, Design.md, and architecture.md

import React, { createContext, useContext, useState } from 'react'
import {
  Member,
  SavingsTransaction,
  Loan,
  CashTransaction,
  AuditLog,
  User,
  UserRole,
} from '../types'
import { COOPERATIVE_RULES } from '../constants/rules'
import {
  calculateMonthlyInstallment,
  calculateTotalAdminFees,
  generateLoanPeriods,
  generateInstallments,
  executeLoanPeriodExtension,
} from '../services/loanCalculator'

// --- INITIAL MOCK DATA ---
const INITIAL_USERS: Record<UserRole, User> = {
  ketua: {
    id: 'USR-KETUA-01',
    name: 'Drs. H. Bambang Soedirman, M.M.',
    email: 'ketua@koperasi-berkah.id',
    phone: '081234567890',
    role: 'ketua',
    avatarUrl: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=120&h=120&fit=crop&crop=face',
  },
  bendahara: {
    id: 'USR-BEND-01',
    name: 'Hj. Nurul Hidayati, S.E.',
    email: 'bendahara@koperasi-berkah.id',
    phone: '081398765432',
    role: 'bendahara',
    avatarUrl: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=120&h=120&fit=crop&crop=face',
  },
  sekretaris: {
    id: 'USR-SEKR-01',
    name: 'Ahmad Fauzi, S.Kom.',
    email: 'sekretaris@koperasi-berkah.id',
    phone: '081512344321',
    role: 'sekretaris',
    avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=120&h=120&fit=crop&crop=face',
  },
  pengawas: {
    id: 'USR-WAS-01',
    name: 'Prof. Ir. Suyanto, Ph.D.',
    email: 'pengawas@koperasi-berkah.id',
    phone: '081122334455',
    role: 'pengawas',
    avatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=120&h=120&fit=crop&crop=face',
  },
  anggota: {
    id: 'USR-AGT-01',
    name: 'Budi Santoso',
    email: 'budi.santoso@email.com',
    phone: '081288990011',
    role: 'anggota',
    memberId: 'MEM-001',
    avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=120&h=120&fit=crop&crop=face',
  },
  calon_anggota: {
    id: 'USR-CALON-01',
    name: 'Dimas Prayoga',
    email: 'dimas.prayoga@email.com',
    phone: '087811223344',
    role: 'calon_anggota',
    memberId: 'MEM-004',
    avatarUrl: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=120&h=120&fit=crop&crop=face',
  },
}

const INITIAL_MEMBERS: Member[] = [
  {
    id: 'MEM-001',
    memberNumber: 'AGT-2024-001',
    userId: 'USR-AGT-01',
    fullName: 'Budi Santoso',
    nik: '3171012304850001',
    email: 'budi.santoso@email.com',
    phone: '081288990011',
    address: 'Jl. Melati Raya No. 45, Tebet, Jakarta Selatan',
    occupation: 'Wiraswasta Kuliner',
    birthDate: '1985-04-23',
    birthPlace: 'Jakarta',
    status: 'ACTIVE',
    registrationDate: '2024-01-15',
    verifiedAt: '2024-01-18',
    verifiedBy: 'Ahmad Fauzi, S.Kom. (Sekretaris)',
    activatedAt: '2024-01-18',
    simpananPokokPaid: true,
    simpananPokokPaidAt: '2024-01-18',
    simpananPokokReceiptNumber: 'SP-2024-001',
  },
  {
    id: 'MEM-002',
    memberNumber: 'AGT-2024-002',
    userId: 'USR-AGT-02',
    fullName: 'Siti Rahmawati',
    nik: '3171025509900003',
    email: 'siti.rahma@email.com',
    phone: '081377889922',
    address: 'Jl. Kenanga Indah No. 12, Kebayoran Baru, Jakarta Selatan',
    occupation: 'Pegawai Swasta',
    birthDate: '1990-09-15',
    birthPlace: 'Bandung',
    status: 'ACTIVE',
    registrationDate: '2024-02-10',
    verifiedAt: '2024-02-12',
    verifiedBy: 'Ahmad Fauzi, S.Kom. (Sekretaris)',
    activatedAt: '2024-02-12',
    simpananPokokPaid: true,
    simpananPokokPaidAt: '2024-02-12',
    simpananPokokReceiptNumber: 'SP-2024-002',
  },
  {
    id: 'MEM-003',
    memberNumber: 'AGT-2024-003',
    userId: 'USR-AGT-03',
    fullName: 'Hendra Setiawan',
    nik: '3171031102880005',
    email: 'hendra.s@email.com',
    phone: '081266554433',
    address: 'Jl. Pahlawan Karya No. 8, Rawamangun, Jakarta Timur',
    occupation: 'Pedagang Kelontong',
    birthDate: '1988-02-11',
    birthPlace: 'Surabaya',
    status: 'ACTIVE',
    registrationDate: '2024-03-01',
    verifiedAt: '2024-03-03',
    verifiedBy: 'Ahmad Fauzi, S.Kom. (Sekretaris)',
    activatedAt: '2024-03-03',
    simpananPokokPaid: true,
    simpananPokokPaidAt: '2024-03-03',
    simpananPokokReceiptNumber: 'SP-2024-003',
  },
  {
    id: 'MEM-004',
    memberNumber: 'CALON-2026-004',
    userId: 'USR-CALON-01',
    fullName: 'Dimas Prayoga',
    nik: '3171041907950007',
    email: 'dimas.prayoga@email.com',
    phone: '087811223344',
    address: 'Jl. Cempaka Putih Tengah No. 20, Jakarta Pusat',
    occupation: 'Guru Honorer',
    birthDate: '1995-07-19',
    birthPlace: 'Semarang',
    status: 'PENDING_VERIFICATION',
    registrationDate: '2026-09-27',
    simpananPokokPaid: false,
  },
  {
    id: 'MEM-005',
    memberNumber: 'CALON-2026-005',
    userId: 'USR-CALON-02',
    fullName: 'Rina Kartika',
    nik: '3171056301930009',
    email: 'rina.kartika@email.com',
    phone: '085699887766',
    address: 'Jl. Danau Sunter Utara No. 15, Jakarta Utara',
    occupation: 'Desainer Grafis',
    birthDate: '1993-01-23',
    birthPlace: 'Jakarta',
    status: 'PAYMENT_PENDING',
    registrationDate: '2026-09-25',
    verifiedAt: '2026-09-27',
    verifiedBy: 'Ahmad Fauzi, S.Kom. (Sekretaris)',
    simpananPokokPaid: false,
  },
]

const INITIAL_SAVINGS: SavingsTransaction[] = [
  // Simpanan Pokok Rp1.000.000
  {
    id: 'SAV-001',
    referenceNumber: 'SP-2024-001',
    memberId: 'MEM-001',
    memberName: 'Budi Santoso',
    type: 'POKOK',
    amount: 1_000_000,
    transactionDate: '2024-01-18',
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: 'Setoran Simpanan Pokok saat verifikasi fisik keanggotaan',
  },
  {
    id: 'SAV-002',
    referenceNumber: 'SP-2024-002',
    memberId: 'MEM-002',
    memberName: 'Siti Rahmawati',
    type: 'POKOK',
    amount: 1_000_000,
    transactionDate: '2024-02-12',
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: 'Setoran Simpanan Pokok saat verifikasi fisik keanggotaan',
  },
  {
    id: 'SAV-003',
    referenceNumber: 'SP-2024-003',
    memberId: 'MEM-003',
    memberName: 'Hendra Setiawan',
    type: 'POKOK',
    amount: 1_000_000,
    transactionDate: '2024-03-03',
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: 'Setoran Simpanan Pokok saat verifikasi fisik keanggotaan',
  },
  // Simpanan Wajib Rp5.000 per bulan untuk Budi Santoso
  ...Array.from({ length: 12 }, (_, i) => ({
    id: `SAV-SW-BUDI-${i + 1}`,
    referenceNumber: `SW-2025-${String(i + 1).padStart(3, '0')}`,
    memberId: 'MEM-001',
    memberName: 'Budi Santoso',
    type: 'WAJIB' as const,
    amount: 5_000,
    transactionDate: `2025-${String(i + 1).padStart(2, '0')}-05`,
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: `Simpanan Wajib Bulan ke-${i + 1}`,
  })),
  // Simpanan Wajib 2026
  {
    id: 'SAV-SW-BUDI-2026-1',
    referenceNumber: 'SW-2026-001',
    memberId: 'MEM-001',
    memberName: 'Budi Santoso',
    type: 'WAJIB',
    amount: 5_000,
    transactionDate: '2026-01-05',
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: 'Simpanan Wajib Januari 2026',
  },
  {
    id: 'SAV-SW-BUDI-2026-2',
    referenceNumber: 'SW-2026-002',
    memberId: 'MEM-001',
    memberName: 'Budi Santoso',
    type: 'WAJIB',
    amount: 5_000,
    transactionDate: '2026-02-05',
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: 'Simpanan Wajib Februari 2026',
  },
  // Simpanan Wajib Siti Rahmawati
  ...Array.from({ length: 10 }, (_, i) => ({
    id: `SAV-SW-SITI-${i + 1}`,
    referenceNumber: `SW-2025-${String(i + 20).padStart(3, '0')}`,
    memberId: 'MEM-002',
    memberName: 'Siti Rahmawati',
    type: 'WAJIB' as const,
    amount: 5_000,
    transactionDate: `2025-${String(i + 1).padStart(2, '0')}-10`,
    recordedBy: 'Hj. Nurul Hidayati, S.E. (Bendahara)',
    notes: `Simpanan Wajib Bulan ke-${i + 1}`,
  })),
]

const INITIAL_LOANS: Loan[] = [
  // Pinjaman Aktif Budi Santoso (Rp6.000.000, Tenor 6 bulan, 2 Periode 3 bulanan)
  {
    id: 'LOAN-001',
    loanNumber: 'PJM-2026-001',
    memberId: 'MEM-001',
    memberName: 'Budi Santoso',
    memberNumber: 'AGT-2024-001',
    principalAmount: 6_000_000,
    tenorMonths: 6,
    purpose: 'Ekspansi Gerobak dan Alat Masak Usaha Kuliner',
    status: 'ACTIVE',
    monthlyInstallment: 1_000_000,
    totalRepayment: 6_060_000, // Rp6.000.000 + (2 x Rp30.000)
    totalAdminFees: 60_000,
    remainingBalance: 3_000_000, // Sudah bayar 3 bulan
    paidBalance: 3_000_000,
    applicationDate: '2026-01-10',
    reviewedAt: '2026-01-12',
    reviewedBy: 'Ahmad Fauzi, S.Kom.',
    approvedAt: '2026-01-13',
    approvedBy: 'Drs. H. Bambang Soedirman, M.M.',
    disbursedAt: '2026-01-15',
    disbursedBy: 'Hj. Nurul Hidayati, S.E.',
    periods: [
      {
        id: 'PER-001-1',
        periodNumber: 1,
        startDate: '2026-01-15',
        endDate: '2026-04-15',
        adminFee: 30_000,
        adminFeePaid: true,
        adminFeePaidAt: '2026-01-15',
        status: 'COMPLETED',
        notes: 'Periode 1 (Bulan 1-3). Biaya Admin Rp30.000 lunas saat pencairan.',
      },
      {
        id: 'PER-001-2',
        periodNumber: 2,
        startDate: '2026-04-15',
        endDate: '2026-07-15',
        adminFee: 30_000,
        adminFeePaid: true,
        adminFeePaidAt: '2026-04-15',
        status: 'ACTIVE',
        notes: 'Periode 2 (Bulan 4-6). Biaya Admin Rp30.000 lunas.',
      },
    ],
    installments: [
      {
        id: 'INS-001-1',
        monthNumber: 1,
        periodNumber: 1,
        dueDate: '2026-02-15',
        amount: 1_000_000,
        paidAmount: 1_000_000,
        paidAt: '2026-02-14',
        status: 'PAID',
      },
      {
        id: 'INS-001-2',
        monthNumber: 2,
        periodNumber: 1,
        dueDate: '2026-03-15',
        amount: 1_000_000,
        paidAmount: 1_000_000,
        paidAt: '2026-03-13',
        status: 'PAID',
      },
      {
        id: 'INS-001-3',
        monthNumber: 3,
        periodNumber: 1,
        dueDate: '2026-04-15',
        amount: 1_000_000,
        paidAmount: 1_000_000,
        paidAt: '2026-04-14',
        status: 'PAID',
      },
      {
        id: 'INS-001-4',
        monthNumber: 4,
        periodNumber: 2,
        dueDate: '2026-05-15',
        amount: 1_000_000,
        paidAmount: 0,
        status: 'UPCOMING',
      },
      {
        id: 'INS-001-5',
        monthNumber: 5,
        periodNumber: 2,
        dueDate: '2026-06-15',
        amount: 1_000_000,
        paidAmount: 0,
        status: 'UPCOMING',
      },
      {
        id: 'INS-001-6',
        monthNumber: 6,
        periodNumber: 2,
        dueDate: '2026-07-15',
        amount: 1_000_000,
        paidAmount: 0,
        status: 'UPCOMING',
      },
    ],
  },
  // Pinjaman Hendra Setiawan yang mengalami PERPANJANGAN PERIODE (EXTENDED)
  // Menunjukkan bukti aturan PRD: TIDAK ADA DENDA, melainkan biaya admin periode baru Rp30.000
  {
    id: 'LOAN-002',
    loanNumber: 'PJM-2025-018',
    memberId: 'MEM-003',
    memberName: 'Hendra Setiawan',
    memberNumber: 'AGT-2024-003',
    principalAmount: 3_000_000,
    tenorMonths: 3,
    purpose: 'Penambahan Stok Barang Sembako Lebaran',
    status: 'EXTENDED',
    monthlyInstallment: 1_000_000,
    totalRepayment: 3_060_000, // Rp3.000.000 + (2 x Rp30.000) karena perpanjangan
    totalAdminFees: 60_000,
    remainingBalance: 1_000_000, // Masih sisa Rp1.000.000 saat periode 1 berakhir
    paidBalance: 2_000_000,
    applicationDate: '2025-10-01',
    reviewedAt: '2025-10-03',
    reviewedBy: 'Ahmad Fauzi, S.Kom.',
    approvedAt: '2025-10-04',
    approvedBy: 'Drs. H. Bambang Soedirman, M.M.',
    disbursedAt: '2025-10-05',
    disbursedBy: 'Hj. Nurul Hidayati, S.E.',
    periods: [
      {
        id: 'PER-002-1',
        periodNumber: 1,
        startDate: '2025-10-05',
        endDate: '2026-01-05',
        adminFee: 30_000,
        adminFeePaid: true,
        adminFeePaidAt: '2025-10-05',
        status: 'EXTENDED',
        notes: 'Periode 1 selesai namun masih terdapat sisa pokok Rp1.000.000.',
      },
      {
        id: 'PER-002-2',
        periodNumber: 2,
        startDate: '2026-01-05',
        endDate: '2026-04-05',
        adminFee: 30_000,
        adminFeePaid: true,
        adminFeePaidAt: '2026-01-06',
        status: 'ACTIVE',
        notes: 'Perpanjangan Periode 2 (3 bulan). Dikenakan Biaya Administrasi Rp30.000 (NIHIL DENDA).',
      },
    ],
    installments: [
      {
        id: 'INS-002-1',
        monthNumber: 1,
        periodNumber: 1,
        dueDate: '2025-11-05',
        amount: 1_000_000,
        paidAmount: 1_000_000,
        paidAt: '2025-11-04',
        status: 'PAID',
      },
      {
        id: 'INS-002-2',
        monthNumber: 2,
        periodNumber: 1,
        dueDate: '2025-12-05',
        amount: 1_000_000,
        paidAmount: 1_000_000,
        paidAt: '2025-12-04',
        status: 'PAID',
      },
      {
        id: 'INS-002-3',
        monthNumber: 3,
        periodNumber: 1,
        dueDate: '2026-01-05',
        amount: 1_000_000,
        paidAmount: 0,
        status: 'DUE',
      },
      {
        id: 'INS-002-4',
        monthNumber: 4,
        periodNumber: 2,
        dueDate: '2026-02-05',
        amount: 1_000_000,
        paidAmount: 0,
        status: 'UPCOMING',
      },
    ],
  },
  // Pinjaman yang baru diajukan (SUBMITTED) oleh Siti Rahmawati
  {
    id: 'LOAN-003',
    loanNumber: 'PJM-2026-003',
    memberId: 'MEM-002',
    memberName: 'Siti Rahmawati',
    memberNumber: 'AGT-2024-002',
    principalAmount: 10_000_000,
    tenorMonths: 6,
    purpose: 'Renovasi Tempat Usaha Jahit & Konveksi',
    status: 'SUBMITTED',
    monthlyInstallment: 1_666_667,
    totalRepayment: 10_060_000,
    totalAdminFees: 60_000,
    remainingBalance: 10_000_000,
    paidBalance: 0,
    applicationDate: '2026-09-26',
    periods: generateLoanPeriods('2026-10-01', 6),
    installments: generateInstallments('2026-10-01', 10_000_000, 6),
  },
]

const INITIAL_CASH: CashTransaction[] = [
  {
    id: 'CASH-001',
    referenceNumber: 'CSH-IN-001',
    type: 'INCOME',
    category: 'SIMPANAN_POKOK',
    amount: 1_000_000,
    date: '2024-01-18',
    description: 'Setoran Simpanan Pokok Anggota AGT-2024-001 (Budi Santoso)',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-002',
    referenceNumber: 'CSH-IN-002',
    type: 'INCOME',
    category: 'SIMPANAN_POKOK',
    amount: 1_000_000,
    date: '2024-02-12',
    description: 'Setoran Simpanan Pokok Anggota AGT-2024-002 (Siti Rahmawati)',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-003',
    referenceNumber: 'CSH-IN-003',
    type: 'INCOME',
    category: 'SIMPANAN_POKOK',
    amount: 1_000_000,
    date: '2024-03-03',
    description: 'Setoran Simpanan Pokok Anggota AGT-2024-003 (Hendra Setiawan)',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-004',
    referenceNumber: 'CSH-IN-004',
    type: 'INCOME',
    category: 'BIAYA_ADMIN_PINJAMAN',
    amount: 30_000,
    date: '2026-01-15',
    description: 'Biaya Administrasi Periode 1 Pinjaman PJM-2026-001 (Budi Santoso)',
    relatedId: 'LOAN-001',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-005',
    referenceNumber: 'CSH-OUT-001',
    type: 'EXPENSE',
    category: 'PENCAIRAN_PINJAMAN',
    amount: 6_000_000,
    date: '2026-01-15',
    description: 'Pencairan Dana Pinjaman PJM-2026-001 kepada Budi Santoso',
    relatedId: 'LOAN-001',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-006',
    referenceNumber: 'CSH-IN-005',
    type: 'INCOME',
    category: 'PEMBAYARAN_CICILAN',
    amount: 3_000_000,
    date: '2026-04-14',
    description: 'Total Angsuran Bulan 1-3 Pinjaman PJM-2026-001 (Budi Santoso)',
    relatedId: 'LOAN-001',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-007',
    referenceNumber: 'CSH-IN-006',
    type: 'INCOME',
    category: 'BIAYA_ADMIN_PINJAMAN',
    amount: 30_000,
    date: '2026-01-06',
    description: 'Biaya Administrasi Perpanjangan Periode 2 Pinjaman PJM-2025-018 (Hendra Setiawan) - Nihil Denda',
    relatedId: 'LOAN-002',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
  {
    id: 'CASH-008',
    referenceNumber: 'CSH-IN-007',
    type: 'INCOME',
    category: 'SIMPANAN_WAJIB',
    amount: 110_000,
    date: '2026-02-10',
    description: 'Akumulasi Setoran Simpanan Wajib Bulanan Anggota Koperasi',
    recordedBy: 'Hj. Nurul Hidayati, S.E.',
  },
]

const INITIAL_AUDIT_LOGS: AuditLog[] = [
  {
    id: 'AUD-001',
    timestamp: '2026-09-27 10:15:20',
    userName: 'Ahmad Fauzi, S.Kom.',
    userRole: 'sekretaris',
    action: 'VERIFY',
    module: 'ANGGOTA',
    entityId: 'MEM-005',
    description: 'Memverifikasi berkas fisik calon anggota Rina Kartika. Status diubah ke PAYMENT_PENDING.',
  },
  {
    id: 'AUD-002',
    timestamp: '2026-09-26 14:30:11',
    userName: 'Siti Rahmawati',
    userRole: 'anggota',
    action: 'CREATE',
    module: 'PINJAMAN',
    entityId: 'LOAN-003',
    description: 'Mengajukan pinjaman baru Rp10.000.000 tenor 6 bulan untuk renovasi usaha.',
  },
  {
    id: 'AUD-003',
    timestamp: '2026-01-15 11:20:45',
    userName: 'Hj. Nurul Hidayati, S.E.',
    userRole: 'bendahara',
    action: 'DISBURSE',
    module: 'PINJAMAN',
    entityId: 'LOAN-001',
    description: 'Mencairkan dana pinjaman PJM-2026-001 sebesar Rp6.000.000 dan membukukan admin fee Rp30.000.',
  },
  {
    id: 'AUD-004',
    timestamp: '2026-01-06 09:40:02',
    userName: 'Hj. Nurul Hidayati, S.E.',
    userRole: 'bendahara',
    action: 'EXTEND',
    module: 'PINJAMAN',
    entityId: 'LOAN-002',
    description: 'Memperpanjang periode pinjaman PJM-2025-018 ke Periode 2 (3 bulan). Biaya admin Rp30.000 dibukukan tanpa denda/penalti.',
  },
]

// --- CONTEXT INTERFACE ---
interface AppContextType {
  currentUser: User
  switchRole: (role: UserRole) => void
  members: Member[]
  savings: SavingsTransaction[]
  loans: Loan[]
  cashTransactions: CashTransaction[]
  auditLogs: AuditLog[]
  // Financial Actions
  registerNewMember: (memberData: Omit<Member, 'id' | 'memberNumber' | 'status' | 'registrationDate' | 'simpananPokokPaid'>) => void
  verifyMemberPhysical: (memberId: string) => void
  paySimpananPokok: (memberId: string) => void
  depositSimpananWajib: (memberId: string, amount: number) => void
  submitLoanApplication: (loanData: { principalAmount: number; tenorMonths: number; purpose: string }) => void
  reviewLoan: (loanId: string) => void
  approveLoan: (loanId: string) => void
  disburseLoan: (loanId: string) => void
  payInstallment: (loanId: string, installmentId: string) => void
  extendLoan: (loanId: string) => void
  addCashTransaction: (data: Omit<CashTransaction, 'id' | 'referenceNumber' | 'recordedBy'>) => void
  // Aggregated calculations
  getMemberSavingsSummary: (memberId: string) => { pokok: number; wajib: number; total: number }
  getCooperativeFinancialOverview: () => {
    totalAset: number
    totalSimpanan: number
    totalPiutang: number
    saldoKas: number
    pendapatanAdmin: number
    activeMembersCount: number
    activeLoansCount: number
  }
}

const AppContext = createContext<AppContextType | undefined>(undefined)

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [currentRole, setCurrentRole] = useState<UserRole>('anggota')
  const [currentUser, setCurrentUser] = useState<User>(INITIAL_USERS['anggota'])
  const [members, setMembers] = useState<Member[]>(INITIAL_MEMBERS)
  const [savings, setSavings] = useState<SavingsTransaction[]>(INITIAL_SAVINGS)
  const [loans, setLoans] = useState<Loan[]>(INITIAL_LOANS)
  const [cashTransactions, setCashTransactions] = useState<CashTransaction[]>(INITIAL_CASH)
  const [auditLogs, setAuditLogs] = useState<AuditLog[]>(INITIAL_AUDIT_LOGS)

  const switchRole = (role: UserRole) => {
    setCurrentRole(role)
    setCurrentUser(INITIAL_USERS[role])
  }

  const logAudit = (
    action: AuditLog['action'],
    module: AuditLog['module'],
    entityId: string,
    description: string
  ) => {
    const newLog: AuditLog = {
      id: `AUD-${Date.now()}`,
      timestamp: new Date().toISOString().replace('T', ' ').substring(0, 19),
      userName: currentUser.name,
      userRole: currentRole,
      action,
      module,
      entityId,
      description,
    }
    setAuditLogs((prev) => [newLog, ...prev])
  }

  // 1. Registrasi Calon Anggota Baru (Online)
  const registerNewMember = (
    memberData: Omit<Member, 'id' | 'memberNumber' | 'status' | 'registrationDate' | 'simpananPokokPaid'>
  ) => {
    const newId = `MEM-${String(members.length + 1).padStart(3, '0')}`
    const memberNum = `CALON-2026-${String(members.length + 1).padStart(3, '0')}`
    const newMember: Member = {
      ...memberData,
      id: newId,
      memberNumber: memberNum,
      status: 'PENDING_VERIFICATION',
      registrationDate: new Date().toISOString().split('T')[0],
      simpananPokokPaid: false,
    }
    setMembers((prev) => [newMember, ...prev])
    logAudit('CREATE', 'ANGGOTA', newId, `Calon anggota baru terdaftar online: ${memberData.fullName}`)
  }

  // 2. Verifikasi Dokumen Fisik Calon Anggota (oleh Sekretaris)
  const verifyMemberPhysical = (memberId: string) => {
    setMembers((prev) =>
      prev.map((m) =>
        m.id === memberId
          ? {
              ...m,
              status: 'PAYMENT_PENDING',
              verifiedAt: new Date().toISOString().split('T')[0],
              verifiedBy: currentUser.name,
            }
          : m
      )
    )
    const m = members.find((x) => x.id === memberId)
    logAudit('VERIFY', 'ANGGOTA', memberId, `Verifikasi dokumen fisik calon anggota ${m?.fullName || memberId} berhasil. Menunggu setoran Simpanan Pokok.`)
  }

  // 3. Pembayaran Simpanan Pokok & Aktivasi Keanggotaan (oleh Bendahara)
  const paySimpananPokok = (memberId: string) => {
    const receiptNum = `SP-${Date.now().toString().slice(-6)}`
    const today = new Date().toISOString().split('T')[0]
    const target = members.find((m) => m.id === memberId)
    if (!target) return

    setMembers((prev) =>
      prev.map((m) =>
        m.id === memberId
          ? {
              ...m,
              status: 'ACTIVE',
              memberNumber: `AGT-2026-${m.id.replace('MEM-', '')}`,
              simpananPokokPaid: true,
              simpananPokokPaidAt: today,
              simpananPokokReceiptNumber: receiptNum,
              activatedAt: today,
            }
          : m
      )
    )

    // Catat mutasi simpanan
    const newSavings: SavingsTransaction = {
      id: `SAV-${Date.now()}`,
      referenceNumber: receiptNum,
      memberId,
      memberName: target.fullName,
      type: 'POKOK',
      amount: COOPERATIVE_RULES.BASIC_SAVINGS,
      transactionDate: today,
      recordedBy: currentUser.name,
      notes: 'Pembayaran Simpanan Pokok Aktivasi Anggota',
    }
    setSavings((prev) => [newSavings, ...prev])

    // Catat mutasi kas masuk
    const newCash: CashTransaction = {
      id: `CSH-${Date.now()}`,
      referenceNumber: `CSH-IN-${receiptNum}`,
      type: 'INCOME',
      category: 'SIMPANAN_POKOK',
      amount: COOPERATIVE_RULES.BASIC_SAVINGS,
      date: today,
      description: `Setoran Simpanan Pokok Anggota ${target.fullName}`,
      relatedId: memberId,
      recordedBy: currentUser.name,
    }
    setCashTransactions((prev) => [newCash, ...prev])

    logAudit('UPDATE', 'ANGGOTA', memberId, `Simpanan Pokok Rp1.000.000 dibayar. Akun ${target.fullName} resmi AKTIF.`)
  }

  // 4. Setor Simpanan Wajib (Rp5.000 kelipatan)
  const depositSimpananWajib = (memberId: string, amount: number) => {
    const target = members.find((m) => m.id === memberId)
    if (!target) return
    const today = new Date().toISOString().split('T')[0]
    const receiptNum = `SW-${Date.now().toString().slice(-6)}`

    const newSavings: SavingsTransaction = {
      id: `SAV-${Date.now()}`,
      referenceNumber: receiptNum,
      memberId,
      memberName: target.fullName,
      type: 'WAJIB',
      amount,
      transactionDate: today,
      recordedBy: currentUser.name,
      notes: `Setoran Simpanan Wajib Rp${amount.toLocaleString('id-ID')}`,
    }
    setSavings((prev) => [newSavings, ...prev])

    const newCash: CashTransaction = {
      id: `CSH-${Date.now()}`,
      referenceNumber: `CSH-IN-${receiptNum}`,
      type: 'INCOME',
      category: 'SIMPANAN_WAJIB',
      amount,
      date: today,
      description: `Setoran Simpanan Wajib ${target.fullName}`,
      relatedId: memberId,
      recordedBy: currentUser.name,
    }
    setCashTransactions((prev) => [newCash, ...prev])

    logAudit('CREATE', 'SIMPANAN', memberId, `Setoran Simpanan Wajib Rp${amount.toLocaleString('id-ID')} untuk ${target.fullName}.`)
  }

  // 5. Pengajuan Pinjaman Baru oleh Anggota
  const submitLoanApplication = (loanData: {
    principalAmount: number
    tenorMonths: number
    purpose: string
  }) => {
    const loanNum = `PJM-2026-${String(loans.length + 1).padStart(3, '0')}`
    const today = new Date().toISOString().split('T')[0]
    const monthly = calculateMonthlyInstallment(loanData.principalAmount, loanData.tenorMonths)
    const adminFees = calculateTotalAdminFees(loanData.tenorMonths)

    const newLoan: Loan = {
      id: `LOAN-${Date.now()}`,
      loanNumber: loanNum,
      memberId: currentUser.memberId || 'MEM-001',
      memberName: currentUser.name,
      memberNumber: 'AGT-2024-001',
      principalAmount: loanData.principalAmount,
      tenorMonths: loanData.tenorMonths,
      purpose: loanData.purpose,
      status: 'SUBMITTED',
      monthlyInstallment: monthly,
      totalRepayment: loanData.principalAmount + adminFees,
      totalAdminFees: adminFees,
      remainingBalance: loanData.principalAmount,
      paidBalance: 0,
      applicationDate: today,
      periods: generateLoanPeriods(today, loanData.tenorMonths),
      installments: generateInstallments(today, loanData.principalAmount, loanData.tenorMonths),
    }

    setLoans((prev) => [newLoan, ...prev])
    logAudit('CREATE', 'PINJAMAN', newLoan.id, `Pengajuan pinjaman baru ${loanNum} sebesar Rp${loanData.principalAmount.toLocaleString('id-ID')} diajukan oleh ${currentUser.name}.`)
  }

  // 6. Review Pinjaman (oleh Sekretaris)
  const reviewLoan = (loanId: string) => {
    const today = new Date().toISOString().split('T')[0]
    setLoans((prev) =>
      prev.map((l) =>
        l.id === loanId
          ? { ...l, status: 'UNDER_REVIEW', reviewedAt: today, reviewedBy: currentUser.name }
          : l
      )
    )
    logAudit('UPDATE', 'PINJAMAN', loanId, `Pemeriksaan kelayakan administrasi pinjaman ${loanId} oleh ${currentUser.name}.`)
  }

  // 7. Persetujuan Pinjaman (oleh Ketua / Sekretaris)
  const approveLoan = (loanId: string) => {
    const today = new Date().toISOString().split('T')[0]
    setLoans((prev) =>
      prev.map((l) =>
        l.id === loanId
          ? { ...l, status: 'APPROVED', approvedAt: today, approvedBy: currentUser.name }
          : l
      )
    )
    logAudit('APPROVE', 'PINJAMAN', loanId, `Pinjaman ${loanId} disetujui oleh ${currentUser.name}. Siap dicairkan oleh Bendahara.`)
  }

  // 8. Pencairan Pinjaman (oleh Bendahara)
  const disburseLoan = (loanId: string) => {
    const target = loans.find((l) => l.id === loanId)
    if (!target) return
    const today = new Date().toISOString().split('T')[0]

    setLoans((prev) =>
      prev.map((l) =>
        l.id === loanId
          ? {
              ...l,
              status: 'ACTIVE',
              disbursedAt: today,
              disbursedBy: currentUser.name,
              periods: l.periods.map((p, idx) => (idx === 0 ? { ...p, adminFeePaid: true, adminFeePaidAt: today } : p)),
            }
          : l
      )
    )

    // Kas keluar pencairan dana
    const cashOut: CashTransaction = {
      id: `CSH-${Date.now()}-1`,
      referenceNumber: `CSH-OUT-${target.loanNumber}`,
      type: 'EXPENSE',
      category: 'PENCAIRAN_PINJAMAN',
      amount: target.principalAmount,
      date: today,
      description: `Pencairan dana pinjaman ${target.loanNumber} kepada ${target.memberName}`,
      relatedId: loanId,
      recordedBy: currentUser.name,
    }

    // Kas masuk admin fee periode 1 (Rp30.000)
    const cashInAdmin: CashTransaction = {
      id: `CSH-${Date.now()}-2`,
      referenceNumber: `CSH-ADM-${target.loanNumber}-P1`,
      type: 'INCOME',
      category: 'BIAYA_ADMIN_PINJAMAN',
      amount: COOPERATIVE_RULES.LOAN_ADMIN_FEE,
      date: today,
      description: `Biaya Administrasi Periode 1 Pinjaman ${target.loanNumber} (${target.memberName})`,
      relatedId: loanId,
      recordedBy: currentUser.name,
    }

    setCashTransactions((prev) => [cashInAdmin, cashOut, ...prev])
    logAudit('DISBURSE', 'PINJAMAN', loanId, `Pencairan pinjaman ${target.loanNumber} sebesar Rp${target.principalAmount.toLocaleString('id-ID')} selesai. Kas diperbarui.`)
  }

  // 9. Pembayaran Cicilan Bulanan
  const payInstallment = (loanId: string, installmentId: string) => {
    const targetLoan = loans.find((l) => l.id === loanId)
    if (!targetLoan) return
    const today = new Date().toISOString().split('T')[0]

    let paidAmount = 0
    const updatedInstallments = targetLoan.installments.map((ins) => {
      if (ins.id === installmentId) {
        paidAmount = ins.amount
        return {
          ...ins,
          paidAmount: ins.amount,
          paidAt: today,
          status: 'PAID' as const,
        }
      }
      return ins
    })

    const newRemaining = Math.max(0, targetLoan.remainingBalance - paidAmount)
    const newPaid = targetLoan.paidBalance + paidAmount
    const isPaidOff = newRemaining === 0

    const updatedLoan: Loan = {
      ...targetLoan,
      remainingBalance: newRemaining,
      paidBalance: newPaid,
      status: isPaidOff ? 'PAID_OFF' : targetLoan.status,
      completedAt: isPaidOff ? today : undefined,
      installments: updatedInstallments,
    }

    setLoans((prev) => prev.map((l) => (l.id === loanId ? updatedLoan : l)))

    const cashIn: CashTransaction = {
      id: `CSH-${Date.now()}`,
      referenceNumber: `CSH-INS-${Date.now().toString().slice(-6)}`,
      type: 'INCOME',
      category: 'PEMBAYARAN_CICILAN',
      amount: paidAmount,
      date: today,
      description: `Pembayaran cicilan angsuran pinjaman ${targetLoan.loanNumber} (${targetLoan.memberName})`,
      relatedId: loanId,
      recordedBy: currentUser.name,
    }
    setCashTransactions((prev) => [cashIn, ...prev])

    logAudit('UPDATE', 'PINJAMAN', loanId, `Pembayaran cicilan Rp${paidAmount.toLocaleString('id-ID')} untuk pinjaman ${targetLoan.loanNumber}. Sisa saldo: Rp${newRemaining.toLocaleString('id-ID')}`)
  }

  // 10. Eksekusi Perpanjangan Periode Pinjaman (Loan Extension)
  // Aturan Kritis: Tanpa denda keterlambatan! Hanya biaya admin periode baru Rp30.000.
  const extendLoan = (loanId: string) => {
    const targetLoan = loans.find((l) => l.id === loanId)
    if (!targetLoan) return

    const { updatedLoan, newAdminFeeAmount, auditDescription } = executeLoanPeriodExtension(
      targetLoan,
      currentUser.name
    )

    setLoans((prev) => prev.map((l) => (l.id === loanId ? updatedLoan : l)))

    // Catat biaya admin Rp30.000 masuk kas koperasi
    const today = new Date().toISOString().split('T')[0]
    const cashInAdmin: CashTransaction = {
      id: `CSH-${Date.now()}`,
      referenceNumber: `CSH-EXT-${targetLoan.loanNumber}-P${updatedLoan.periods.length}`,
      type: 'INCOME',
      category: 'BIAYA_ADMIN_PINJAMAN',
      amount: newAdminFeeAmount,
      date: today,
      description: `Biaya Administrasi Perpanjangan Periode ${updatedLoan.periods.length} Pinjaman ${targetLoan.loanNumber} (Nihil Denda)`,
      relatedId: loanId,
      recordedBy: currentUser.name,
    }
    setCashTransactions((prev) => [cashInAdmin, ...prev])

    logAudit('EXTEND', 'PINJAMAN', loanId, auditDescription)
  }

  // 11. Tambah Transaksi Kas Manual
  const addCashTransaction = (
    data: Omit<CashTransaction, 'id' | 'referenceNumber' | 'recordedBy'>
  ) => {
    const ref = `CSH-${Date.now().toString().slice(-6)}`
    const newCash: CashTransaction = {
      ...data,
      id: `CSH-${Date.now()}`,
      referenceNumber: ref,
      recordedBy: currentUser.name,
    }
    setCashTransactions((prev) => [newCash, ...prev])
    logAudit('CREATE', 'KAS', newCash.id, `Pencatatan kas ${data.type}: Rp${data.amount.toLocaleString('id-ID')} (${data.description})`)
  }

  // Ringkasan Simpanan per Anggota
  const getMemberSavingsSummary = (memberId: string) => {
    const memberSavings = savings.filter((s) => s.memberId === memberId)
    const pokok = memberSavings
      .filter((s) => s.type === 'POKOK')
      .reduce((sum, s) => sum + s.amount, 0)
    const wajib = memberSavings
      .filter((s) => s.type === 'WAJIB')
      .reduce((sum, s) => sum + s.amount, 0)
    return {
      pokok,
      wajib,
      total: pokok + wajib,
    }
  }

  // Ringkasan Finansial Eksekutif Koperasi
  const getCooperativeFinancialOverview = () => {
    const totalSimpanan = savings.reduce((sum, s) => sum + s.amount, 0)
    const totalPiutang = loans
      .filter((l) => l.status === 'ACTIVE' || l.status === 'EXTENDED')
      .reduce((sum, l) => sum + l.remainingBalance, 0)

    const incomeCash = cashTransactions
      .filter((c) => c.type === 'INCOME')
      .reduce((sum, c) => sum + c.amount, 0)
    const expenseCash = cashTransactions
      .filter((c) => c.type === 'EXPENSE')
      .reduce((sum, c) => sum + c.amount, 0)
    const saldoKas = incomeCash - expenseCash

    const totalAset = saldoKas + totalPiutang

    const pendapatanAdmin = cashTransactions
      .filter((c) => c.category === 'BIAYA_ADMIN_PINJAMAN')
      .reduce((sum, c) => sum + c.amount, 0)

    const activeMembersCount = members.filter((m) => m.status === 'ACTIVE').length
    const activeLoansCount = loans.filter((l) => l.status === 'ACTIVE' || l.status === 'EXTENDED').length

    return {
      totalAset,
      totalSimpanan,
      totalPiutang,
      saldoKas,
      pendapatanAdmin,
      activeMembersCount,
      activeLoansCount,
    }
  }

  return (
    <AppContext.Provider
      value={{
        currentUser,
        switchRole,
        members,
        savings,
        loans,
        cashTransactions,
        auditLogs,
        registerNewMember,
        verifyMemberPhysical,
        paySimpananPokok,
        depositSimpananWajib,
        submitLoanApplication,
        reviewLoan,
        approveLoan,
        disburseLoan,
        payInstallment,
        extendLoan,
        addCashTransaction,
        getMemberSavingsSummary,
        getCooperativeFinancialOverview,
      }}
    >
      {children}
    </AppContext.Provider>
  )
}

export function useApp(): AppContextType {
  const context = useContext(AppContext)
  if (!context) {
    throw new Error('useApp must be used within an AppProvider')
  }
  return context
}
