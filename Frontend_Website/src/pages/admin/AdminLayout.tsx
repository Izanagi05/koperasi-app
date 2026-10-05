import React, { useState, useEffect } from 'react'
import { useApp } from '../../context/AppContext'
import { getRoleBadgeLabel } from '../../services/rbac'
import { COOPERATIVE_INFO } from '../../constants/rules'
import {
  IconDashboard,
  IconMembers,
  IconSavings,
  IconLoans,
  IconCash,
  IconReports,
  IconAudit,
  IconArrowRight,
} from '../../components/ui/Icons'

export type AdminModule =
  | 'dashboard'
  | 'members'
  | 'savings'
  | 'loans'
  | 'cash'
  | 'reports'
  | 'audit'

interface AdminLayoutProps {
  currentModule: AdminModule
  onSelectModule: (module: AdminModule) => void
  onExitToPublic: () => void
  onSwitchToMember?: () => void
  children: React.ReactNode
}

interface MenuItem {
  id: AdminModule
  label: string
  category: 'main' | 'operations' | 'reports'
  icon: React.ReactNode
  roles: string[]
  badgeCount?: number
}

export const AdminLayout: React.FC<AdminLayoutProps> = ({
  currentModule,
  onSelectModule,
  onExitToPublic,
  onSwitchToMember,
  children,
}) => {
  const { currentUser, members, loans } = useApp()
  const roleBadge = getRoleBadgeLabel(currentUser.role)
  const [sidebarOpen, setSidebarOpen] = useState(false)

  // Antrean badge counts
  const pendingMembersCount = members.filter(
    (m) => m.status === 'PENDING_VERIFICATION' || m.status === 'PAYMENT_PENDING'
  ).length
  const pendingLoansCount = loans.filter(
    (l) => l.status === 'SUBMITTED' || l.status === 'UNDER_REVIEW'
  ).length

  // Menu items grouped for sidebar
  const menuItems: MenuItem[] = [
    {
      id: 'dashboard',
      label: 'Dashboard Eksekutif',
      category: 'main',
      icon: <IconDashboard size={18} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
    {
      id: 'members',
      label: 'Manajemen Anggota',
      category: 'operations',
      icon: <IconMembers size={18} />,
      roles: ['ketua', 'sekretaris', 'bendahara', 'pengawas'],
      badgeCount: pendingMembersCount > 0 ? pendingMembersCount : undefined,
    },
    {
      id: 'savings',
      label: 'Simpanan Pokok & Wajib',
      category: 'operations',
      icon: <IconSavings size={18} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
    {
      id: 'loans',
      label: 'Pinjaman & Angsuran',
      category: 'operations',
      icon: <IconLoans size={18} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
      badgeCount: pendingLoansCount > 0 ? pendingLoansCount : undefined,
    },
    {
      id: 'cash',
      label: 'Buku Kas & Jurnal',
      category: 'operations',
      icon: <IconCash size={18} />,
      roles: ['ketua', 'bendahara', 'pengawas'],
    },
    {
      id: 'reports',
      label: 'Laporan Keuangan RAT',
      category: 'reports',
      icon: <IconReports size={18} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
    {
      id: 'audit',
      label: 'Audit Trail Transparansi',
      category: 'reports',
      icon: <IconAudit size={18} />,
      roles: ['ketua', 'bendahara', 'sekretaris', 'pengawas'],
    },
  ]

  const visibleMenuItems = menuItems.filter((item) =>
    item.roles.includes(currentUser.role)
  )

  // Auto fallback to 'dashboard' if currentModule is not accessible by current role
  useEffect(() => {
    if (visibleMenuItems.length > 0 && !visibleMenuItems.some((item) => item.id === currentModule)) {
      onSelectModule('dashboard')
    }
  }, [currentModule, currentUser.role])

  // Get current module title
  const currentTitle =
    menuItems.find((m) => m.id === currentModule)?.label || 'Dashboard Eksekutif'

  return (
    <div className="min-h-screen bg-[#F7F8F5] text-[#17211C] flex font-sans antialiased">
      {/* ─── Backdrop overlay on mobile ─── */}
      {sidebarOpen && (
        <div
          className="fixed inset-0 z-40 bg-stone-950/60 backdrop-blur-xs lg:hidden transition-opacity duration-300"
          onClick={() => setSidebarOpen(false)}
        />
      )}

      {/* ─── 1. Modern Executive Sidebar (Desktop & Mobile Slide-in) ─── */}
      <aside
        className={`fixed top-0 bottom-0 left-0 z-50 w-72 bg-[#091510] text-stone-300 flex flex-col border-r border-[#152e23] transition-transform duration-300 ease-in-out lg:translate-x-0 ${
          sidebarOpen ? 'translate-x-0' : '-translate-x-full'
        }`}
      >
        {/* Brand & Cooperative Logo */}
        <div className="p-6 border-b border-[#152e23] flex items-center justify-between">
          <button
            onClick={() => {
              onSelectModule('dashboard')
              setSidebarOpen(false)
            }}
            className="flex items-center gap-3 text-left focus:outline-none cursor-pointer group"
          >
            <div className="w-9 h-9 rounded-xl bg-emerald-500 flex items-center justify-center text-stone-950 shadow-md group-hover:scale-105 transition-transform font-black">
              <svg viewBox="0 0 24 24" className="w-5 h-5 fill-stone-950" fill="currentColor">
                <path d="M17 8C8 10 5.9 16.17 3.82 19.28C6.17 20.41 8.89 21 12 21C17.5 21 22 17.5 22 12C22 8.5 20 5.5 17 4C17.5 5.5 17.5 7 17 8Z" />
                <path d="M7 4C7 9 9 12 11.5 14.5C14 17 16 18 17 18C14 19 11 19 8 17C5.5 15 4 12 4 9C4 6.5 5 4.5 7 4Z" fillOpacity="0.6" />
              </svg>
            </div>
            <div>
              <div className="font-black text-lg tracking-tight text-white group-hover:text-emerald-400 transition-colors">
                berkahbersama<span className="text-emerald-500">.</span>
              </div>
              <div className="text-[10px] uppercase font-mono tracking-wider text-emerald-400 font-semibold">
                Panel Pengurus
              </div>
            </div>
          </button>

          {/* Close button on mobile */}
          <button
            onClick={() => setSidebarOpen(false)}
            className="lg:hidden p-1.5 rounded-lg text-stone-400 hover:text-white hover:bg-stone-800 transition-colors"
            aria-label="Tutup sidebar"
          >
            <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
            </svg>
          </button>
        </div>

        {/* Officer Cardlet */}
        <div className="p-4 mx-4 my-3 rounded-2xl bg-[#0f241c] border border-[#1b3d30]">
          <div className="flex items-center gap-3">
            {currentUser.avatarUrl ? (
              <img
                src={currentUser.avatarUrl}
                alt={currentUser.name}
                className="w-10 h-10 rounded-xl object-cover border border-emerald-500/40 shrink-0"
              />
            ) : (
              <div className="w-10 h-10 rounded-xl bg-emerald-600 text-stone-950 font-bold flex items-center justify-center shrink-0">
                {currentUser.name.charAt(0)}
              </div>
            )}
            <div className="min-w-0">
              <div className="font-bold text-xs text-white truncate">
                {currentUser.name}
              </div>
              <div className="inline-flex items-center gap-1.5 mt-0.5 px-2 py-0.5 rounded-md bg-emerald-950 text-emerald-300 border border-emerald-700/50 text-[10px] font-semibold">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 animate-pulse" />
                <span className="truncate">{roleBadge.label}</span>
              </div>
            </div>
          </div>
        </div>

        {/* Navigation Modules List */}
        <nav className="flex-1 px-4 py-2 space-y-5 overflow-y-auto scrollbar-none">
          {/* Main Group */}
          <div>
            <div className="text-[10px] font-mono uppercase tracking-wider text-stone-400 px-3 mb-2 font-semibold">
              Ikhtisar Eksekutif
            </div>
            <div className="space-y-1">
              {visibleMenuItems
                .filter((item) => item.category === 'main')
                .map((item) => {
                  const isActive = currentModule === item.id
                  return (
                    <button
                      key={item.id}
                      onClick={() => {
                        onSelectModule(item.id)
                        setSidebarOpen(false)
                      }}
                      className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all duration-200 cursor-pointer ${
                        isActive
                          ? 'bg-emerald-600 text-white shadow-md shadow-emerald-900/30'
                          : 'text-stone-300 hover:text-white hover:bg-[#12281f]'
                      }`}
                    >
                      <div className="flex items-center gap-3">
                        <span className={isActive ? 'text-white' : 'text-stone-400'}>
                          {item.icon}
                        </span>
                        <span>{item.label}</span>
                      </div>
                      {isActive && (
                        <span className="w-1.5 h-1.5 rounded-full bg-white" />
                      )}
                    </button>
                  )
                })}
            </div>
          </div>

          {/* Operations Group */}
          <div>
            <div className="text-[10px] font-mono uppercase tracking-wider text-stone-400 px-3 mb-2 font-semibold">
              Operasional Simpan Pinjam
            </div>
            <div className="space-y-1">
              {visibleMenuItems
                .filter((item) => item.category === 'operations')
                .map((item) => {
                  const isActive = currentModule === item.id
                  return (
                    <button
                      key={item.id}
                      onClick={() => {
                        onSelectModule(item.id)
                        setSidebarOpen(false)
                      }}
                      className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all duration-200 cursor-pointer ${
                        isActive
                          ? 'bg-emerald-600 text-white shadow-md shadow-emerald-900/30'
                          : 'text-stone-300 hover:text-white hover:bg-[#12281f]'
                      }`}
                    >
                      <div className="flex items-center gap-3">
                        <span className={isActive ? 'text-white' : 'text-stone-400'}>
                          {item.icon}
                        </span>
                        <span className="truncate">{item.label}</span>
                      </div>

                      {item.badgeCount ? (
                        <span className={`text-[10px] font-mono font-bold px-2 py-0.5 rounded-full ${
                          isActive
                            ? 'bg-white text-stone-900'
                            : 'bg-amber-500/20 text-amber-300 border border-amber-500/30'
                        }`}>
                          {item.badgeCount}
                        </span>
                      ) : isActive ? (
                        <span className="w-1.5 h-1.5 rounded-full bg-white" />
                      ) : null}
                    </button>
                  )
                })}
            </div>
          </div>

          {/* Accountability & Reporting Group */}
          <div>
            <div className="text-[10px] font-mono uppercase tracking-wider text-stone-400 px-3 mb-2 font-semibold">
              Transparansi & Pengawasan
            </div>
            <div className="space-y-1">
              {visibleMenuItems
                .filter((item) => item.category === 'reports')
                .map((item) => {
                  const isActive = currentModule === item.id
                  return (
                    <button
                      key={item.id}
                      onClick={() => {
                        onSelectModule(item.id)
                        setSidebarOpen(false)
                      }}
                      className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all duration-200 cursor-pointer ${
                        isActive
                          ? 'bg-emerald-600 text-white shadow-md shadow-emerald-900/30'
                          : 'text-stone-300 hover:text-white hover:bg-[#12281f]'
                      }`}
                    >
                      <div className="flex items-center gap-3">
                        <span className={isActive ? 'text-white' : 'text-stone-400'}>
                          {item.icon}
                        </span>
                        <span className="truncate">{item.label}</span>
                      </div>
                      {isActive && (
                        <span className="w-1.5 h-1.5 rounded-full bg-white" />
                      )}
                    </button>
                  )
                })}
            </div>
          </div>
        </nav>

        {/* Sidebar Footer Controls */}
        <div className="p-4 border-t border-[#152e23] space-y-2">
          {onSwitchToMember && (
            <button
              onClick={() => {
                setSidebarOpen(false)
                onSwitchToMember()
              }}
              className="w-full py-2 px-3 rounded-xl text-xs font-semibold text-emerald-300 hover:text-white bg-[#0e271e] hover:bg-[#15382b] border border-[#1e4b39] transition-colors flex items-center justify-center gap-2 cursor-pointer"
            >
              <span>Buka Portal Anggota</span>
              <IconArrowRight size={13} />
            </button>
          )}

          <button
            onClick={() => {
              setSidebarOpen(false)
              onExitToPublic()
            }}
            className="w-full py-2 px-3 rounded-xl text-xs font-medium text-stone-400 hover:text-stone-200 hover:bg-[#12281f] transition-colors flex items-center justify-center gap-1.5 cursor-pointer"
          >
            <span>Kembali ke Web Publik</span>
            <span>↗</span>
          </button>

          <div className="text-[10px] text-stone-400 text-center pt-1 font-mono">
            {COOPERATIVE_INFO.SHORT_NAME} Core v1.2 • Online
          </div>
        </div>
      </aside>

      {/* ─── 2. Main Executive View Area (Offset by sidebar width on desktop) ─── */}
      <div className="flex-1 flex flex-col min-h-screen lg:ml-72 transition-all duration-300">
        {/* Top Header Bar */}
        <header className="sticky top-0 z-30 bg-white/95 backdrop-blur-md border-b border-stone-200/80 px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between shadow-2xs">
          <div className="flex items-center gap-3">
            {/* Mobile Sidebar Hamburger Toggle */}
            <button
              onClick={() => setSidebarOpen(true)}
              className="lg:hidden p-2 rounded-xl text-stone-700 hover:bg-stone-100 transition-colors cursor-pointer"
              aria-label="Buka menu navigasi sidebar"
            >
              <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 6h16M4 12h16M4 18h16" />
              </svg>
            </button>

            {/* Breadcrumb & Active Module Header */}
            <div>
              <div className="flex items-center gap-1.5 text-[11px] font-mono text-stone-400">
                <span>Pengurus Koperasi</span>
                <span>/</span>
                <span className="text-emerald-800 font-semibold">{currentTitle}</span>
              </div>
              <h2 className="text-base sm:text-lg font-bold text-stone-900 tracking-tight leading-tight">
                {currentTitle}
              </h2>
            </div>
          </div>

          {/* Right Header Badges & Actions */}
          <div className="flex items-center gap-3">
            <div className="hidden sm:flex items-center gap-2 text-xs font-mono text-stone-500 bg-stone-100 px-3 py-1.5 rounded-full border border-stone-200/80">
              <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
              <span>{new Date().toLocaleDateString('id-ID', { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' })}</span>
            </div>

            {/* Officer Quick Badge */}
            <div className="flex items-center gap-2 pl-3 border-l border-stone-200">
              <div className="text-right hidden md:block">
                <div className="text-xs font-bold text-stone-900 leading-tight">
                  {currentUser.name.split(' ')[0]}
                </div>
                <div className="text-[10px] text-emerald-800 font-semibold">
                  {roleBadge.label}
                </div>
              </div>
              {currentUser.avatarUrl ? (
                <img
                  src={currentUser.avatarUrl}
                  alt={currentUser.name}
                  className="w-8 h-8 rounded-full object-cover border border-stone-300 shadow-xs"
                />
              ) : (
                <div className="w-8 h-8 rounded-full bg-emerald-800 text-white font-bold text-xs flex items-center justify-center">
                  {currentUser.name.charAt(0)}
                </div>
              )}
            </div>
          </div>
        </header>

        {/* ─── Main Content Canvas ─── */}
        <main className="p-4 sm:p-6 lg:p-8 flex-1 w-full max-w-7xl mx-auto">
          {/* Banner Hak Akses Pengawas */}
          {currentUser.role === 'pengawas' && (
            <div className="mb-6 p-4 rounded-2xl bg-slate-900 text-slate-100 flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-xs border border-slate-700 shadow-sm">
              <div className="flex items-start sm:items-center gap-2.5">
                <IconAudit size={18} className="text-emerald-400 shrink-0 mt-0.5 sm:mt-0" />
                <span>
                  <strong className="text-emerald-400">Mode Badan Pengawas (Read-Only Audit):</strong> Anda memiliki hak akses penuh untuk meninjau data kas, saldo, portofolio pinjaman, dan log audit. Hak eksekusi mutasi kas dinonaktifkan sesuai PRD untuk menjamin objektivitas pengawasan independen.
                </span>
              </div>
              <span className="font-mono bg-slate-800 px-2.5 py-1 rounded-full text-slate-300 text-[11px] self-start sm:self-center shrink-0 border border-slate-700">
                AUDIT_ACTIVE
              </span>
            </div>
          )}

          {children}
        </main>

        {/* Footer */}
        <footer className="bg-white border-t border-stone-200/80 py-6 text-center text-xs text-stone-500 mt-auto">
          <div className="max-w-7xl mx-auto px-4 space-y-1">
            <p className="font-semibold text-stone-700">
              © {new Date().getFullYear()} {COOPERATIVE_INFO.NAME} — Panel Eksekutif & Operasional Pengurus
            </p>
            <p className="text-stone-400">
              Sistem tata kelola keuangan berpedoman pada UU Koperasi No. 25/1992 dan AD/ART Berkah Bersama.
            </p>
          </div>
        </footer>
      </div>
    </div>
  )
}

export default AdminLayout
