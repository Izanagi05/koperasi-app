import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { COOPERATIVE_INFO } from '../../constants/rules'
import {
  IconHome,
  IconSavings,
  IconLoans,
  IconTransactions,
} from '../../components/ui/Icons'

export type MemberTab = 'dashboard' | 'savings' | 'loans' | 'transactions'

interface MemberLayoutProps {
  currentTab: MemberTab
  onSelectTab: (tab: MemberTab) => void
  onExitToPublic: () => void
  onSwitchToAdmin?: () => void
  children: React.ReactNode
}

export const MemberLayout: React.FC<MemberLayoutProps> = ({
  currentTab,
  onSelectTab,
  onExitToPublic,
  onSwitchToAdmin,
  children,
}) => {
  const { currentUser, members } = useApp()
  const memberProfile = members.find(
    (m) => m.userId === currentUser.id || m.id === currentUser.memberId
  )
  const isCalon =
    currentUser.role === 'calon_anggota' ||
    memberProfile?.status === 'PENDING_VERIFICATION' ||
    memberProfile?.status === 'PAYMENT_PENDING'
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false)

  const navItems: {
    id: MemberTab
    label: string
    icon: React.ReactNode
    disabledForCalon?: boolean
  }[] = [
    { id: 'dashboard', label: 'Beranda', icon: <IconHome size={15} /> },
    { id: 'savings', label: 'Simpanan', icon: <IconSavings size={15} />, disabledForCalon: true },
    { id: 'loans', label: 'Pinjaman', icon: <IconLoans size={15} />, disabledForCalon: true },
    { id: 'transactions', label: 'Riwayat Transaksi', icon: <IconTransactions size={15} />, disabledForCalon: true },
  ]

  return (
    <div className="min-h-screen bg-[#F7F8F5] text-[#17211C] flex flex-col font-sans">
      {/* ─── Floating Capsule Navbar (Matching Landing Page Navbar) ─── */}
      <header className="fixed top-3 sm:top-4 left-0 right-0 z-50 px-4 sm:px-6 pointer-events-none transition-all duration-300">
        <div className="max-w-[1280px] mx-auto pointer-events-auto">
          <nav className="rounded-full px-4 sm:px-6 py-2.5 sm:py-3 flex items-center justify-between transition-all duration-300 border bg-white/95 backdrop-blur-xl border-stone-300/80 shadow-md">
            
            {/* Left: Brand Logo + Member Portal Pill */}
            <div className="flex items-center gap-3">
              <button
                onClick={() => {
                  onSelectTab('dashboard')
                  window.scrollTo({ top: 0, behavior: 'smooth' })
                }}
                className="flex items-center gap-2.5 focus:outline-none cursor-pointer group text-left shrink-0"
                aria-label="Kembali ke Beranda Anggota"
              >
                <div className="w-8 h-8 rounded-full bg-emerald-800 flex items-center justify-center text-white shadow-xs group-hover:scale-105 transition-transform">
                  <svg viewBox="0 0 24 24" className="w-4 h-4 fill-white" fill="white">
                    <path d="M17 8C8 10 5.9 16.17 3.82 19.28C6.17 20.41 8.89 21 12 21C17.5 21 22 17.5 22 12C22 8.5 20 5.5 17 4C17.5 5.5 17.5 7 17 8Z" />
                    <path d="M7 4C7 9 9 12 11.5 14.5C14 17 16 18 17 18C14 19 11 19 8 17C5.5 15 4 12 4 9C4 6.5 5 4.5 7 4Z" fillOpacity="0.6" />
                  </svg>
                </div>

                <span className="font-black text-base sm:text-lg tracking-tight text-stone-950 group-hover:text-emerald-800 transition-colors font-sans">
                  berkahbersama<span className="text-emerald-700">.</span>
                </span>
              </button>

              {/* Portal Badge */}
              <div className="hidden sm:inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full bg-emerald-50 border border-emerald-200/80 text-[11px] font-semibold text-emerald-800">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-600 animate-pulse" />
                <span>{isCalon ? 'Calon Anggota' : 'Portal Anggota'}</span>
              </div>
            </div>

            {/* Center: Desktop Navigation Tabs with Animated Underline */}
            <div className="hidden lg:flex items-center gap-6 xl:gap-8">
              {navItems.map((item) => {
                const isActive = currentTab === item.id
                const isDisabled = isCalon && item.disabledForCalon

                return (
                  <button
                    key={item.id}
                    onClick={() => !isDisabled && onSelectTab(item.id)}
                    disabled={isDisabled}
                    className={`group relative py-1 text-xs font-semibold transition-all duration-200 cursor-pointer flex items-center gap-1.5 disabled:opacity-40 disabled:cursor-not-allowed ${
                      isActive
                        ? 'text-emerald-800 font-bold'
                        : 'text-stone-600 hover:text-stone-950'
                    }`}
                  >
                    <span className={isActive ? 'text-emerald-800' : 'text-stone-400 group-hover:text-stone-700'}>
                      {item.icon}
                    </span>
                    <span>{item.label}</span>

                    {isDisabled && (
                      <span className="text-[9px] font-mono bg-stone-200 text-stone-600 px-1 py-0.2 rounded font-normal">
                        Kunci
                      </span>
                    )}

                    {/* Animated Underline */}
                    <span
                      className={`absolute bottom-0 left-0 h-[2px] rounded-full transition-all duration-300 ${
                        isActive
                          ? 'w-full bg-emerald-700'
                          : 'w-0 bg-emerald-600/70 group-hover:w-full'
                      }`}
                    />
                  </button>
                )
              })}
            </div>

            {/* Right: User Profile Chip & Action Buttons */}
            <div className="flex items-center gap-2 sm:gap-3">
              {/* Member Profile Cardlet */}
              <div className="flex items-center gap-2.5 py-1 px-2 sm:px-2.5 rounded-full bg-stone-100/90 border border-stone-200/80">
                {currentUser.avatarUrl ? (
                  <img
                    src={currentUser.avatarUrl}
                    alt={currentUser.name}
                    className="w-7 h-7 rounded-full object-cover border border-white shadow-xs"
                  />
                ) : (
                  <div className="w-7 h-7 rounded-full bg-emerald-800 text-white font-bold text-xs flex items-center justify-center">
                    {currentUser.name.charAt(0)}
                  </div>
                )}
                <div className="text-left leading-tight pr-1 hidden sm:block">
                  <span className="text-xs font-bold text-stone-900 block truncate max-w-[120px]">
                    {currentUser.name.split(' ')[0]}
                  </span>
                  <span className="text-[10px] font-mono text-emerald-800 font-medium block">
                    {isCalon
                      ? 'Calon Anggota'
                      : memberProfile?.memberNumber || 'Anggota'}
                  </span>
                </div>
              </div>

              {/* Officer Portal Switcher (visible if user is officer) */}
              {onSwitchToAdmin && ['ketua', 'bendahara', 'sekretaris', 'pengawas'].includes(currentUser.role) && (
                <button
                  onClick={onSwitchToAdmin}
                  className="hidden sm:inline-flex group text-xs font-bold px-3.5 py-2 rounded-full text-emerald-900 bg-emerald-100/80 hover:bg-emerald-200 border border-emerald-300 transition-all active:scale-95 cursor-pointer items-center gap-1.5"
                  title="Masuk ke Panel Pengurus Koperasi"
                >
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-600 animate-pulse" />
                  <span>Portal Pengurus</span>
                  <span className="text-emerald-700">↗</span>
                </button>
              )}

              {/* Exit to Public Link */}
              <button
                onClick={onExitToPublic}
                className="hidden sm:inline-flex group text-xs font-bold px-3.5 py-2 rounded-full text-stone-700 hover:text-stone-950 bg-stone-100 hover:bg-stone-200 border border-stone-200/80 transition-all active:scale-95 cursor-pointer items-center gap-1.5"
                title="Kembali ke Halaman Publik Beranda"
              >
                <span>Ke Web Utama</span>
                <span className="text-stone-400 group-hover:text-stone-800 transition-colors">↗</span>
              </button>

              {/* Mobile Menu Toggle Button */}
              <button
                className="lg:hidden p-2 rounded-full hover:bg-stone-100 transition-colors cursor-pointer text-stone-700"
                onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
                aria-label="Buka menu navigasi"
              >
                {mobileMenuOpen ? (
                  <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                    <path strokeLinecap="round" strokeLinejoin="round" d="M6 18L18 6M6 6l12 12" />
                  </svg>
                ) : (
                  <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                    <path strokeLinecap="round" strokeLinejoin="round" d="M4 6h16M4 12h16M4 18h16" />
                  </svg>
                )}
              </button>
            </div>
          </nav>

          {/* ─── Mobile Dropdown Overlay ─── */}
          {mobileMenuOpen && (
            <div className="lg:hidden mt-2 p-4 rounded-3xl bg-white/95 backdrop-blur-xl border border-stone-300/90 shadow-xl space-y-4 animate-in fade-in slide-in-from-top-2 duration-200 pointer-events-auto">
              {/* Member Profile Mobile Info */}
              <div className="flex items-center gap-3 p-3 rounded-2xl bg-[#F7F8F5] border border-stone-200">
                {currentUser.avatarUrl && (
                  <img
                    src={currentUser.avatarUrl}
                    alt={currentUser.name}
                    className="w-10 h-10 rounded-full object-cover border border-white shadow-xs"
                  />
                )}
                <div>
                  <div className="text-sm font-bold text-stone-900 leading-tight">
                    {currentUser.name}
                  </div>
                  <div className="text-xs font-mono text-emerald-800 font-semibold mt-0.5">
                    {isCalon
                      ? 'Status: Calon Anggota (Tahap Verifikasi)'
                      : memberProfile?.memberNumber || 'No. Anggota: -'}
                  </div>
                </div>
              </div>

              {/* Mobile Tab Links */}
              <div className="space-y-1">
                {navItems.map((item) => {
                  const isActive = currentTab === item.id
                  const isDisabled = isCalon && item.disabledForCalon
                  return (
                    <button
                      key={item.id}
                      onClick={() => {
                        if (!isDisabled) {
                          onSelectTab(item.id)
                          setMobileMenuOpen(false)
                        }
                      }}
                      disabled={isDisabled}
                      className={`w-full text-left py-2.5 px-3 rounded-xl text-xs font-semibold flex items-center justify-between transition-colors cursor-pointer disabled:cursor-not-allowed disabled:opacity-40 ${
                        isActive
                          ? 'bg-emerald-50 text-emerald-800 font-bold border border-emerald-200'
                          : 'text-stone-700 hover:bg-stone-100'
                      }`}
                    >
                      <div className="flex items-center gap-2.5">
                        <span className={isActive ? 'text-emerald-800' : 'text-stone-400'}>
                          {item.icon}
                        </span>
                        <span>{item.label}</span>
                      </div>
                      {isDisabled && (
                        <span className="text-[10px] font-mono bg-stone-200 text-stone-600 px-1.5 py-0.5 rounded">
                          Terkunci
                        </span>
                      )}
                    </button>
                  )
                })}
              </div>

              {/* Mobile Exit & Admin Links */}
              <div className="pt-2 border-t border-stone-200 space-y-2">
                {onSwitchToAdmin && ['ketua', 'bendahara', 'sekretaris', 'pengawas'].includes(currentUser.role) && (
                  <button
                    onClick={() => {
                      setMobileMenuOpen(false)
                      onSwitchToAdmin()
                    }}
                    className="w-full py-2.5 px-3 rounded-xl text-xs font-bold text-emerald-900 bg-emerald-100 hover:bg-emerald-200 transition-colors flex items-center justify-center gap-1.5 cursor-pointer"
                  >
                    <span>Buka Portal Pengurus Koperasi</span>
                    <span>↗</span>
                  </button>
                )}
                <button
                  onClick={() => {
                    setMobileMenuOpen(false)
                    onExitToPublic()
                  }}
                  className="w-full py-2.5 px-3 rounded-xl text-xs font-bold text-stone-700 hover:text-stone-950 bg-stone-100 hover:bg-stone-200 transition-colors flex items-center justify-center gap-1.5 cursor-pointer"
                >
                  <span>Ke Halaman Web Utama</span>
                  <span>↗</span>
                </button>
              </div>
            </div>
          )}
        </div>
      </header>

      {/* ─── Main Content (Offset below floating dock) ─── */}
      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pt-24 sm:pt-28 pb-12 flex-1 w-full">
        {children}
      </main>

      {/* ─── Footer ─── */}
      <footer className="bg-white border-t border-[#DCE3DE] py-6 text-center text-xs text-[#7A857F]">
        <div className="max-w-7xl mx-auto px-4 sm:px-6">
          <p>© {new Date().getFullYear()} {COOPERATIVE_INFO.NAME}. Hak cipta dilindungi.</p>
          <p className="mt-1 text-[11px] text-[#7A857F]/80">
            Sistem Informasi Koperasi Simpan Pinjam Berbasis Prinsip Gotong Royong & UU No. 25/1992.
          </p>
        </div>
      </footer>
    </div>
  )
}

export default MemberLayout
