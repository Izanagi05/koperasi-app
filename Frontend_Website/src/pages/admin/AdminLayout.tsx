import React, { useState, useEffect } from 'react'
import { useApp } from '../../context/AppContext'
import { getRoleBadgeLabel } from '../../services/rbac'
import {
  IconDashboard,
  IconMembers,
  IconSavings,
  IconLoans,
  IconCash,
  IconReports,
  IconAudit,
  IconShield,
} from '../../components/ui/Icons'
import {
  ArrowDownLeft,
  ArrowUpRight,
  BookOpen,
  Boxes,
  Briefcase,
  Building2,
  CalendarCheck,
  CheckCircle2,
  Clock,
  Coins,
  FileSpreadsheet,
  FileText,
  Globe,
  HelpCircle,
  Image,
  Images,
  Layers,
  LayoutGrid,
  LogOut,
  MapPin,
  Monitor,
  PlusCircle,
  Printer,
  QrCode,
  Receipt,
  Search,
  Settings,
  ShieldCheck,
  Sparkles,
  Target,
  TrendingUp,
  Truck,
  UserCheck,
  UserPlus,
  Users,
  Wallet,
} from 'lucide-react'
import { ProfileSettingsModal } from '../../components/profile/ProfileSettingsModal'
import { GlobalSearchModal } from '../../components/admin/GlobalSearchModal'
import {
  AdminDashboardSkeleton,
  MemberManagementSkeleton,
  SavingsManagementSkeleton,
  LoanManagementSkeleton,
  CashManagementSkeleton,
  InventoryManagementSkeleton,
  OfficerManagementSkeleton,
  FinancialReportsSkeleton,
  AuditTrailSkeleton,
  CmsManagementSkeleton,
} from '../../components/ui/Skeleton'

export type AdminModule =
  | 'dashboard'
  | 'members'
  | 'savings'
  | 'loans'
  | 'cash'
  | 'inventory'
  | 'cms'
  | 'officers'
  | 'reports'
  | 'audit'

interface AdminLayoutProps {
  currentModule: AdminModule
  onSelectModule: (module: AdminModule) => void
  onExitToPublic: () => void
  children: React.ReactNode
}

interface MenuItem {
  id: AdminModule
  label: string
  shortLabel: string
  category: 'main' | 'operations' | 'reports'
  icon: React.ReactNode
  roles: string[]
  badgeCount?: number
}

export interface SubFeatureItem {
  id: string
  label: string
  icon: React.ReactNode
  badgeCount?: number
  isAction?: boolean
}

export const AdminLayout: React.FC<AdminLayoutProps> = ({
  currentModule,
  onSelectModule,
  onExitToPublic,
  children,
}) => {
  const { currentUser, members, loans, savings, installmentPayments, cashTransactions, cmsContent, logoutUser } = useApp()
  const roleBadge = getRoleBadgeLabel(currentUser.role)
  const [sidebarOpen, setSidebarOpen] = useState(false)
  const [isProfileModalOpen, setIsProfileModalOpen] = useState(false)
  const [activeSubFeature, setActiveSubFeature] = useState<string>('default')
  const [isSearchModalOpen, setIsSearchModalOpen] = useState(false)

  // Antrean badge counts
  const pendingMembersCount = members.filter(
    (m) => m.status === 'PENDING_VERIFICATION' || m.status === 'PAYMENT_PENDING'
  ).length
  const pendingLoansCount = loans.filter(
    (l) =>
      l.status === 'SUBMITTED' ||
      l.status === 'UNDER_REVIEW' ||
      l.status === 'VERIFIED_BENDAHARA' ||
      l.status === 'APPROVED_KETUA'
  ).length
  const pendingSavingsCount = savings.filter(
    (s) => s.status === 'PENDING_VERIFIKASI'
  ).length
  const pendingQrisCount = installmentPayments.filter(
    (p) => p.status === 'PENDING_VERIFIKASI'
  ).length

  // Set default active sub-feature on module change
  useEffect(() => {
    const defaultSubMap: Record<AdminModule, string> = {
      dashboard: 'overview',
      members: 'calon',
      savings: 'verified',
      loans: 'active',
      cash: 'buku_kas',
      inventory: 'ALL',
      cms: 'branding',
      officers: 'ALL',
      reports: 'NERACA',
      audit: 'ALL',
    }
    setActiveSubFeature(defaultSubMap[currentModule] || 'overview')
  }, [currentModule])

  // Listen for active sub-tab synchronization from children pages (two-way sync)
  useEffect(() => {
    const handleSyncFromPage = (e: Event) => {
      const custom = e as CustomEvent<{ module: AdminModule; subId: string }>
      if (custom.detail && custom.detail.module === currentModule) {
        setActiveSubFeature(custom.detail.subId)
      }
    }
    window.addEventListener('admin-subfeature-sync', handleSyncFromPage)
    return () => window.removeEventListener('admin-subfeature-sync', handleSyncFromPage)
  }, [currentModule])

  // Menu Utama pada Top Pill Navbar
  const menuItems: MenuItem[] = [
    {
      id: 'dashboard',
      label: 'Dashboard Eksekutif',
      shortLabel: 'Dashboard',
      category: 'main',
      icon: <LayoutGrid size={16} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
    {
      id: 'members',
      label: 'Manajemen Anggota',
      shortLabel: 'Anggota',
      category: 'operations',
      icon: <IconMembers size={16} />,
      roles: ['ketua', 'sekretaris', 'bendahara', 'pengawas'],
      badgeCount: pendingMembersCount > 0 ? pendingMembersCount : undefined,
    },
    {
      id: 'savings',
      label: 'Simpanan Pokok & Wajib',
      shortLabel: 'Simpanan',
      category: 'operations',
      icon: <IconSavings size={16} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
      badgeCount: pendingSavingsCount > 0 ? pendingSavingsCount : undefined,
    },
    {
      id: 'loans',
      label: 'Pinjaman & Angsuran',
      shortLabel: 'Pinjaman',
      category: 'operations',
      icon: <IconLoans size={16} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
      badgeCount: pendingLoansCount > 0 ? pendingLoansCount : undefined,
    },
    {
      id: 'cash',
      label: 'Buku Kas & Jurnal',
      shortLabel: 'Buku Kas',
      category: 'operations',
      icon: <IconCash size={16} />,
      roles: ['ketua', 'bendahara', 'pengawas'],
      badgeCount: pendingQrisCount > 0 ? pendingQrisCount : undefined,
    },
    {
      id: 'inventory',
      label: 'Inventaris Koperasi',
      shortLabel: 'Inventaris',
      category: 'operations',
      icon: <Boxes size={16} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
    {
      id: 'cms',
      label: 'Manajemen CMS Web',
      shortLabel: 'CMS Web',
      category: 'operations',
      icon: <Globe size={16} />,
      roles: ['ketua', 'sekretaris'],
    },
    {
      id: 'officers',
      label: 'Manajemen Pengurus',
      shortLabel: 'Pengurus',
      category: 'operations',
      icon: <IconShield size={16} />,
      roles: ['ketua'],
    },
    {
      id: 'reports',
      label: 'Laporan Keuangan RAT',
      shortLabel: 'Laporan',
      category: 'reports',
      icon: <IconReports size={16} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
    {
      id: 'audit',
      label: 'Audit Trail Transparansi',
      shortLabel: 'Audit',
      category: 'reports',
      icon: <IconAudit size={16} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
  ]

  const visibleMenuItems = menuItems.filter((item) =>
    item.roles.includes(currentUser.role)
  )

  // Sub-fitur dinamis pada Sidebar Kiri sesuai Menu Utama yang sedang aktif
  const subFeaturesMap: Record<AdminModule, SubFeatureItem[]> = {
    dashboard: [
      { id: 'overview', label: 'Ringkasan KPI & Kas', icon: <LayoutGrid size={17} /> },
      { id: 'analytics', label: 'Grafik Arus Kas', icon: <TrendingUp size={17} /> },
      { id: 'queues', label: 'Antrean Verifikasi', icon: <Users size={17} /> },
      { id: 'history', label: 'Riwayat Transaksi', icon: <BookOpen size={17} /> },
    ],
    members: [
      {
        id: 'calon',
        label: 'Verifikasi Anggota',
        icon: <UserCheck size={17} />,
        badgeCount: pendingMembersCount > 0 ? pendingMembersCount : undefined,
      },
      { id: 'aktif', label: 'Daftar Anggota Aktif', icon: <Users size={17} /> },
      {
        id: 'input_lama',
        label: 'Input Anggota Lama',
        icon: <UserPlus size={17} />,
        isAction: true,
      },
      {
        id: 'input_baru',
        label: 'Input Anggota Baru',
        icon: <PlusCircle size={17} />,
        isAction: true,
      },
      {
        id: 'export_excel',
        label: 'Ekspor dari Spreadsheet',
        icon: <FileSpreadsheet size={17} />,
        isAction: true,
      },
    ],
    savings: [
      { id: 'verified', label: 'Mutasi Simpanan Sah', icon: <Wallet size={17} /> },
      {
        id: 'pending',
        label: 'Verifikasi Bukti Transfer',
        icon: <Clock size={17} />,
        badgeCount: pendingSavingsCount > 0 ? pendingSavingsCount : undefined,
      },
      { id: 'POKOK', label: 'Filter Simpanan Pokok', icon: <ShieldCheck size={17} /> },
      { id: 'WAJIB', label: 'Filter Simpanan Wajib', icon: <CalendarCheck size={17} /> },
      { id: 'SUKARELA', label: 'Filter Simpanan Sukarela', icon: <Coins size={17} /> },
      {
        id: 'add_deposit',
        label: 'Catat Setoran Manual',
        icon: <PlusCircle size={17} />,
        isAction: true,
      },
    ],
    loans: [
      { id: 'active', label: 'Portofolio Pinjaman Aktif', icon: <Briefcase size={17} /> },
      {
        id: 'pending',
        label: 'Antrean Pengajuan Pinjaman',
        icon: <Clock size={17} />,
        badgeCount: pendingLoansCount > 0 ? pendingLoansCount : undefined,
      },
      { id: 'completed', label: 'Riwayat Pinjaman Lunas', icon: <CheckCircle2 size={17} /> },
    ],
    cash: [
      { id: 'buku_kas', label: 'Buku Kas Mutasi', icon: <BookOpen size={17} /> },
      {
        id: 'verifikasi_qris',
        label: 'Verifikasi QRIS & Bank',
        icon: <QrCode size={17} />,
        badgeCount: pendingQrisCount > 0 ? pendingQrisCount : undefined,
      },
      { id: 'INCOME', label: 'Filter Kas Masuk (+)', icon: <ArrowDownLeft size={17} /> },
      { id: 'EXPENSE', label: 'Filter Kas Keluar (-)', icon: <ArrowUpRight size={17} /> },
      {
        id: 'add_expense',
        label: 'Catat Beban Operasional',
        icon: <Receipt size={17} />,
        isAction: true,
      },
    ],
    inventory: [
      { id: 'ALL', label: 'Semua Kategori Aset', icon: <Boxes size={17} /> },
      { id: 'ELEKTRONIK', label: 'Aset Elektronik', icon: <Monitor size={17} /> },
      { id: 'FURNITURE', label: 'Furniture & Mebel', icon: <Layers size={17} /> },
      { id: 'KENDARAAN', label: 'Kendaraan Operasional', icon: <Truck size={17} /> },
      { id: 'DOKUMEN_ARSIP', label: 'Dokumen & Arsip', icon: <FileText size={17} /> },
      {
        id: 'add_item',
        label: 'Tambah Aset Fisik',
        icon: <PlusCircle size={17} />,
        isAction: true,
      },
    ],
    cms: [
      { id: 'branding', label: 'Logo & Navbar', icon: <Image size={17} /> },
      { id: 'hero', label: 'Hero & Foto Banner', icon: <Sparkles size={17} /> },
      { id: 'about', label: 'Tentang & Visi Misi', icon: <Target size={17} /> },
      { id: 'officers', label: 'Struktur Pengurus Web', icon: <Users size={17} /> },
      { id: 'services', label: 'Section Layanan', icon: <Briefcase size={17} /> },
      { id: 'gallery', label: 'Galeri Aktivitas', icon: <Images size={17} /> },
      { id: 'contact', label: 'Informasi Kontak', icon: <MapPin size={17} /> },
      { id: 'faqs', label: 'Tanya Jawab (FAQ)', icon: <HelpCircle size={17} /> },
    ],
    officers: [
      { id: 'ALL', label: 'Semua Jabatan Pengurus', icon: <Users size={17} /> },
      {
        id: 'promote_member',
        label: 'Angkat dari Anggota',
        icon: <UserCheck size={17} />,
        isAction: true,
      },
      {
        id: 'create_officer',
        label: 'Tambah Pengurus Baru',
        icon: <UserPlus size={17} />,
        isAction: true,
      },
    ],
    reports: [
      { id: 'NERACA', label: 'Neraca Posisi Keuangan', icon: <Building2 size={17} /> },
      { id: 'PHU', label: 'Laporan PHU (Hasil Usaha)', icon: <TrendingUp size={17} /> },
      { id: 'SIMPANAN', label: 'Rekap Simpanan Anggota', icon: <FileSpreadsheet size={17} /> },
      { id: 'PINJAMAN', label: 'Rekap Pinjaman & Piutang', icon: <Wallet size={17} /> },
      {
        id: 'print_pdf',
        label: 'Cetak Dokumen Laporan (Print)',
        icon: <Printer size={17} />,
        isAction: true,
      },
    ],
    audit: [
      { id: 'ALL', label: 'Semua Modul Audit', icon: <LayoutGrid size={17} /> },
      { id: 'PINJAMAN', label: 'Log Modul Pinjaman', icon: <Briefcase size={17} /> },
      { id: 'SIMPANAN', label: 'Log Modul Simpanan', icon: <Wallet size={17} /> },
      { id: 'KAS', label: 'Log Modul Buku Kas', icon: <BookOpen size={17} /> },
      { id: 'ANGGOTA', label: 'Log Modul Keanggotaan', icon: <Users size={17} /> },
      { id: 'PENGURUS', label: 'Log Modul Pengurus', icon: <ShieldCheck size={17} /> },
      { id: 'CMS', label: 'Log Modul CMS Web', icon: <Globe size={17} /> },
    ],
  }

  const currentSubFeatures = subFeaturesMap[currentModule] || []
  const currentMainMenuLabel =
    menuItems.find((m) => m.id === currentModule)?.shortLabel || 'Dashboard'

  useEffect(() => {
    if (
      visibleMenuItems.length > 0 &&
      !visibleMenuItems.some((item) => item.id === currentModule)
    ) {
      onSelectModule('dashboard')
    }
  }, [currentModule, currentUser.role])

  // Reset scroll instantly ke paling atas saat pindah modul agar tidak ada lonjakan layout
  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'instant' })
  }, [currentModule])

  const handleNavigate = (id: AdminModule) => {
    onSelectModule(id)
    window.location.hash = `#/admin/${id}`
    setSidebarOpen(false)
    window.scrollTo({ top: 0, behavior: 'instant' })
  }

  const handleSelectSubFeature = (sub: SubFeatureItem) => {
    if (!sub.isAction) {
      setActiveSubFeature(sub.id)
    }
    window.dispatchEvent(
      new CustomEvent('admin-subfeature', {
        detail: { module: currentModule, subId: sub.id },
      })
    )
    setSidebarOpen(false)
  }

  // Shortcut Ctrl+K / Cmd+K & Escape untuk Global Search Modal
  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault()
        setIsSearchModalOpen((prev) => !prev)
      } else if (e.key === 'Escape' && isSearchModalOpen) {
        setIsSearchModalOpen(false)
      }
    }
    window.addEventListener('keydown', handleKeyDown)
    return () => window.removeEventListener('keydown', handleKeyDown)
  }, [isSearchModalOpen])

  return (
    <div className="min-h-screen bg-[#F2F6F4] text-[#111827] flex flex-col font-sans antialiased selection:bg-[#09A46E]/15 selection:text-[#09A46E] overflow-x-hidden w-full max-w-[100vw]">
      {/* ─── Mobile Backdrop Overlay ─── */}
      {sidebarOpen && (
        <div
          className="fixed inset-0 z-50 bg-stone-950/50 backdrop-blur-xs lg:hidden transition-opacity duration-300 print:hidden"
          onClick={() => setSidebarOpen(false)}
        />
      )}

      {/* ─── Mobile Slide-In Drawer ─── */}
      <aside
        className={`fixed top-0 bottom-0 left-0 z-50 w-72 bg-white text-[#111827] flex flex-col border-r border-[#E4EDE8] shadow-2xl transition-transform duration-300 ease-in-out lg:hidden print:hidden ${
          sidebarOpen ? 'translate-x-0' : '-translate-x-full'
        }`}
      >
        <div className="p-5 border-b border-[#E4EDE8] flex items-center justify-between">
          <button
            onClick={() => {
              handleNavigate('dashboard')
              setSidebarOpen(false)
            }}
            className="flex items-center text-left cursor-pointer group"
            title="Dashboard Eksekutif"
          >
            <img
              src={cmsContent?.logoUrl || '/assets/logo.png'}
              alt="Logo Koperasi"
              className="h-10 sm:h-11 w-auto max-w-[200px] object-contain group-hover:opacity-90 transition-opacity"
            />
          </button>
          <button
            onClick={() => setSidebarOpen(false)}
            className="p-1.5 rounded-full text-stone-400 hover:text-stone-700 hover:bg-stone-100"
          >
            ✕
          </button>
        </div>

        <nav className="flex-1 p-4 space-y-4 overflow-y-auto">
          <div>
            <div className="text-[10px] font-extrabold uppercase tracking-wider text-[#6B7280] px-3 mb-2">
              Menu Utama
            </div>
            <div className="space-y-1">
              {visibleMenuItems.map((item) => {
                const isActive = currentModule === item.id
                return (
                  <button
                    key={item.id}
                    onClick={() => handleNavigate(item.id)}
                    className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all cursor-pointer ${
                      isActive
                        ? 'bg-[#09A46E] text-white shadow-sm shadow-[#09A46E]/25'
                        : 'text-stone-600 hover:bg-[#E8F7F1] hover:text-[#09A46E]'
                    }`}
                  >
                    <div className="flex items-center gap-3">
                      <span>{item.icon}</span>
                      <span>{item.label}</span>
                    </div>
                    {item.badgeCount ? (
                      <span
                        className={`text-[10px] font-bold px-2 py-0.5 rounded-full ${
                          isActive
                            ? 'bg-white text-[#09A46E]'
                            : 'bg-[#E8F7F1] text-[#09A46E]'
                        }`}
                      >
                        {item.badgeCount}
                      </span>
                    ) : null}
                  </button>
                )
              })}
            </div>
          </div>

          <div className="pt-3 border-t border-[#E4EDE8]">
            <div className="text-[10px] font-extrabold uppercase tracking-wider text-[#09A46E] px-3 mb-2">
              Sub-Fitur {currentMainMenuLabel}
            </div>
            <div className="space-y-1">
              {currentSubFeatures.map((sub) => {
                const isSubActive = activeSubFeature === sub.id && !sub.isAction
                return (
                  <button
                    key={sub.id}
                    onClick={() => handleSelectSubFeature(sub)}
                    className={`w-full flex items-center justify-between px-3.5 py-2 rounded-xl text-xs font-semibold transition-all cursor-pointer ${
                      isSubActive
                        ? 'bg-[#E8F7F1] text-[#09A46E] font-bold'
                        : 'text-stone-600 hover:bg-stone-100'
                    }`}
                  >
                    <div className="flex items-center gap-2.5">
                      <span>{sub.icon}</span>
                      <span>{sub.label}</span>
                    </div>
                    {sub.badgeCount ? (
                      <span className="text-[10px] font-bold px-1.5 py-0.5 rounded-full bg-[#09A46E] text-white">
                        {sub.badgeCount}
                      </span>
                    ) : null}
                  </button>
                )
              })}
            </div>
          </div>
        </nav>

        <div className="p-4 border-t border-[#E4EDE8] space-y-2">
          <button
            onClick={async () => {
              setSidebarOpen(false)
              await logoutUser()
              onExitToPublic()
            }}
            className="w-full py-2.5 px-3 rounded-2xl text-xs font-bold text-red-600 bg-red-50 hover:bg-red-100 transition-all flex items-center justify-center gap-2 cursor-pointer"
          >
            <LogOut size={14} />
            <span>Keluar Sesi</span>
          </button>
        </div>
      </aside>

      {/* ─── TOP HEADER BAR: MENU UTAMA (Quixotic Clean Floating Pill Style) ─── */}
      <header className="sticky top-0 z-30 bg-[#F2F6F4]/90 backdrop-blur-md px-4 sm:px-6 lg:px-8 pt-3.5 pb-3 print:hidden">
        <div className="max-w-[1440px] mx-auto flex items-center justify-between gap-2.5 xl:gap-4">
          {/* Left: Brand Mark */}
          <div className="flex items-center gap-2 shrink-0">
            <button
              onClick={() => setSidebarOpen(true)}
              className="lg:hidden p-2.5 rounded-full bg-white text-stone-700 border border-[#E4EDE8] shadow-2xs cursor-pointer"
              aria-label="Menu"
            >
              <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 6h16M4 12h16M4 18h16" />
              </svg>
            </button>

            <button
              onClick={() => handleNavigate('dashboard')}
              className="flex items-center cursor-pointer group focus:outline-none"
              title="Dashboard Eksekutif"
            >
              <img
                src={cmsContent?.logoUrl || '/assets/logo.png'}
                alt="Logo Koperasi"
                className="h-9 sm:h-10 xl:h-11 w-auto max-w-[145px] sm:max-w-[180px] xl:max-w-[220px] object-contain group-hover:scale-105 transition-transform"
              />
            </button>
          </div>

          {/* Center: Floating White Pill Navigation Tabs (MENU UTAMA) */}
          <nav
            aria-label="Menu Utama Pengurus"
            className="hidden lg:flex items-center gap-0.5 xl:gap-1 bg-white rounded-full p-1 xl:p-1.5 shadow-[0_2px_16px_rgba(9,164,110,0.05)] border border-[#E4EDE8] overflow-x-auto max-w-full no-scrollbar"
          >
            {visibleMenuItems.map((tab) => {
              const isActive = currentModule === tab.id
              return (
                <button
                  key={tab.id}
                  id={`sidebar-item-${tab.id}`}
                  onClick={() => handleNavigate(tab.id)}
                  className={`px-2.5 xl:px-3.5 py-1.5 xl:py-2 rounded-full text-[11px] xl:text-xs font-semibold transition-all duration-200 cursor-pointer flex items-center gap-1.5 whitespace-nowrap ${
                    isActive
                      ? 'bg-[#09A46E] text-white font-bold shadow-xs shadow-[#09A46E]/25'
                      : 'text-[#6B7280] hover:text-[#111827] hover:bg-[#F2F6F4]'
                  }`}
                >
                  <span>{tab.shortLabel}</span>
                  {tab.badgeCount ? (
                    <span
                      className={`w-4 h-4 rounded-full text-[9px] font-bold flex items-center justify-center ${
                        isActive
                          ? 'bg-white text-[#09A46E]'
                          : 'bg-[#09A46E] text-white'
                      }`}
                    >
                      {tab.badgeCount}
                    </span>
                  ) : null}
                </button>
              )
            })}
          </nav>

          {/* Right: Search & User Avatar */}
          <div className="flex items-center gap-2 shrink-0">
            <button
              onClick={() => setIsSearchModalOpen(true)}
              className="w-9 h-9 xl:w-10 xl:h-10 rounded-full bg-white border border-[#E4EDE8] flex items-center justify-center text-[#374151] hover:text-[#09A46E] hover:border-[#09A46E]/40 transition-all cursor-pointer shadow-2xs"
              title="Pencarian Global (Ctrl+K)"
            >
              <Search size={16} />
            </button>

            {/* User Avatar Pill */}
            <button
              onClick={() => setIsProfileModalOpen(true)}
              className="flex items-center gap-2 pl-1.5 pr-2.5 xl:pr-3 py-1 rounded-full bg-white border border-[#E4EDE8] hover:border-[#09A46E]/40 transition-all cursor-pointer shadow-2xs"
              title="Pengaturan Profil Pengurus"
            >
              {currentUser.avatarUrl ? (
                <img
                  src={currentUser.avatarUrl}
                  alt={currentUser.name}
                  className="w-7 h-7 xl:w-8 xl:h-8 rounded-full object-cover border border-[#09A46E]/30"
                />
              ) : (
                <div className="w-7 h-7 xl:w-8 xl:h-8 rounded-full bg-[#09A46E] text-white font-bold text-xs flex items-center justify-center">
                  {currentUser.name.charAt(0)}
                </div>
              )}
              <span className="hidden xl:inline text-xs font-bold text-[#111827] max-w-[96px] truncate">
                {currentUser.name.split(' ')[0]}
              </span>
              <span className="text-[10px] text-[#6B7280]">▾</span>
            </button>

            <button
              id="admin-top-btn-logout"
              onClick={async () => {
                await logoutUser()
                onExitToPublic()
              }}
              className="w-9 h-9 xl:w-10 xl:h-10 rounded-full bg-white text-[#6B7280] border border-[#E4EDE8] hover:bg-red-50 hover:text-red-600 hover:border-red-200 flex items-center justify-center cursor-pointer transition-all shadow-2xs"
              title="Keluar"
            >
              <LogOut size={15} />
            </button>
          </div>
        </div>
      </header>

      {/* ─── MAIN WORKSPACE AREA: Contextual Left Sub-Feature Dock + Content ─── */}
      <div className="flex-1 max-w-[1440px] w-full mx-auto px-4 sm:px-6 lg:px-8 pt-2 pb-10 flex items-start gap-6 relative">
        {/* Left Floating Vertical Icon Dock (Sticky, rock-solid anchor, consistent 72px width) */}
        <aside
          aria-label={`Sub-Fitur ${currentMainMenuLabel}`}
          className="hidden lg:flex flex-col justify-between items-center sticky top-[84px] w-[72px] shrink-0 h-[calc(100vh-108px)] z-20 print:hidden"
        >
          {/* Contextual Sub-Features Pill */}
          <div className="flex flex-col items-center gap-1.5">
            <div className="px-2 py-0.5 rounded-full bg-[#E8F7F1] border border-[#09A46E]/20 text-[9px] font-extrabold uppercase tracking-wider text-[#09A46E] text-center max-w-[68px] truncate">
              {currentMainMenuLabel}
            </div>

            <div className="bg-white rounded-full py-2 px-2 shadow-[0_4px_20px_rgba(9,164,110,0.05)] border border-[#E4EDE8] flex flex-col items-center gap-1.5">
              {currentSubFeatures.map((sub) => {
                const isActive = activeSubFeature === sub.id && !sub.isAction
                return (
                  <div key={sub.id} className="relative group">
                    <button
                      onClick={() => handleSelectSubFeature(sub)}
                      className={`w-10 h-10 rounded-full flex items-center justify-center transition-all duration-200 cursor-pointer relative ${
                        isActive
                          ? 'bg-[#09A46E] text-white shadow-md shadow-[#09A46E]/30 scale-105'
                          : sub.isAction
                          ? 'bg-[#F2F6F4] text-[#09A46E] hover:bg-[#09A46E] hover:text-white border border-[#09A46E]/20'
                          : 'text-[#6B7280] hover:bg-[#E8F7F1] hover:text-[#09A46E]'
                      }`}
                      aria-label={sub.label}
                    >
                      {sub.icon}
                      {sub.badgeCount ? (
                        <span
                          className={`absolute -top-0.5 -right-0.5 w-4 h-4 rounded-full text-[9px] font-bold flex items-center justify-center border-2 border-white ${
                            isActive
                              ? 'bg-amber-500 text-white'
                              : 'bg-[#09A46E] text-white'
                          }`}
                        >
                          {sub.badgeCount}
                        </span>
                      ) : null}
                    </button>

                    {/* Floating Tooltip on Hover */}
                    <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-13 top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-[#111827] text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50 flex items-center gap-2">
                      <span>{sub.label}</span>
                      {sub.isAction && (
                        <span className="text-[9px] px-1.5 py-0.5 rounded bg-[#09A46E] text-white font-bold">
                          Aksi Cepat
                        </span>
                      )}
                    </div>
                  </div>
                )
              })}
            </div>
          </div>

          {/* Bottom Controls Pill (Settings & Logout) */}
          <div className="bg-white rounded-full py-2 px-2 shadow-[0_4px_20px_rgba(9,164,110,0.05)] border border-[#E4EDE8] flex flex-col items-center gap-1.5">
            <div className="relative group">
              <button
                onClick={() => setIsProfileModalOpen(true)}
                className="w-10 h-10 rounded-full flex items-center justify-center text-[#6B7280] hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-all cursor-pointer"
                title="Pengaturan Profil"
              >
                <Settings size={17} />
              </button>
              <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-13 top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-[#111827] text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
                Pengaturan Akun
              </div>
            </div>

            <div className="relative group">
              <button
                id="admin-btn-logout"
                onClick={async () => {
                  await logoutUser()
                  onExitToPublic()
                }}
                className="w-10 h-10 rounded-full flex items-center justify-center text-[#6B7280] hover:bg-red-50 hover:text-red-600 transition-all cursor-pointer"
                title="Keluar Sesi"
              >
                <LogOut size={17} />
              </button>
              <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-13 top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-red-600 text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
                Keluar (Logout)
              </div>
            </div>
          </div>
        </aside>

        {/* Main Content Canvas (Consistent flex-1 width & stable vertical height across all modules) */}
        <main className="flex-1 min-w-0 w-full min-h-[calc(100vh-140px)] print:p-0 print:m-0 print:max-w-none">
          {/* Banner Hak Akses Pengawas */}
          {currentUser.role === 'pengawas' && (
            <div className="mb-5 p-4 rounded-2xl bg-white text-[#111827] flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-xs border border-[#09A46E]/30 shadow-xs print:hidden">
              <div className="flex items-start sm:items-center gap-2.5">
                <div className="w-8 h-8 rounded-full bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center shrink-0">
                  <IconAudit size={16} />
                </div>
                <span>
                  <strong className="text-[#09A46E]">Mode Badan Pengawas (Read-Only Audit):</strong> Anda memiliki hak akses penuh untuk meninjau data kas, saldo, portofolio pinjaman, dan log audit secara independen.
                </span>
              </div>
              <span className="font-mono bg-[#E8F7F1] text-[#09A46E] font-bold px-3 py-1 rounded-full text-[11px] self-start sm:self-center shrink-0">
                AUDIT_ACTIVE
              </span>
            </div>
          )}

          <div key={currentModule} className="w-full">
            {children}
          </div>
        </main>
      </div>

      {/* Modal Pengaturan Akun & Profil Pengurus */}
      <ProfileSettingsModal
        isOpen={isProfileModalOpen}
        onClose={() => setIsProfileModalOpen(false)}
      />

      {/* Modal Pencarian Global (Spotlight Command Palette Konsisten Emerald) */}
      <GlobalSearchModal
        isOpen={isSearchModalOpen}
        onClose={() => setIsSearchModalOpen(false)}
        menuItems={visibleMenuItems}
        currentModule={currentModule}
        onNavigate={(id) => handleNavigate(id as AdminModule)}
        onOpenProfile={() => setIsProfileModalOpen(true)}
      />
    </div>
  )
}

export default AdminLayout
