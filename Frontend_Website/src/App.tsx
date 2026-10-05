import { useState } from 'react'
import { AppProvider, useApp } from './context/AppContext'
import Navbar from './components/Navbar'
import Hero from './components/Hero'
import TrustPillars from './components/TrustPillars'
import About from './components/About'
import Services from './components/Services'
import LoanCalculatorSection from './components/LoanCalculatorSection'
import ContactOfficeSection from './components/ContactOfficeSection'
import HowItWorks from './components/HowItWorks'
import CTASection from './components/CTASection'
import FAQ from './components/FAQ'
import Footer from './components/Footer'
import LoginPage from './pages/LoginPage'
import RegisterPage from './pages/RegisterPage'

// Member Portal Components
import { MemberLayout, MemberTab } from './pages/member/MemberLayout'
import { MemberDashboard } from './pages/member/MemberDashboard'
import { MemberSavingsPage } from './pages/member/MemberSavingsPage'
import { MemberLoanPage } from './pages/member/MemberLoanPage'
import { MemberTransactionsPage } from './pages/member/MemberTransactionsPage'

// Admin Portal Components
import { AdminLayout, AdminModule } from './pages/admin/AdminLayout'
import { AdminDashboard } from './pages/admin/AdminDashboard'
import { MemberManagement } from './pages/admin/MemberManagement'
import { SavingsManagement } from './pages/admin/SavingsManagement'
import { LoanManagement } from './pages/admin/LoanManagement'
import { CashManagement } from './pages/admin/CashManagement'
import { FinancialReports } from './pages/admin/FinancialReports'
import { AuditTrailPage } from './pages/admin/AuditTrailPage'

export type ViewMode = 'public' | 'login' | 'register' | 'member' | 'admin'

function AppContent() {
  const { currentUser } = useApp()
  const [view, setView] = useState<ViewMode>('public')

  // Sub-tabs for Member Portal
  const [memberTab, setMemberTab] = useState<MemberTab>('dashboard')

  // Sub-modules for Admin Portal
  const [adminModule, setAdminModule] = useState<AdminModule>('dashboard')

  // Helper navigation from existing public page triggers
  const handlePublicNavigate = (page: 'home' | 'login' | 'register') => {
    if (page === 'home') setView('public')
    else if (page === 'login') setView('login')
    else if (page === 'register') setView('register')
  }

  // Determine current display based on view mode
  return (
    <div className="min-h-screen bg-[#F7F8F5] text-[#17211C]">
      {/* 1. Public Landing Page */}
      {view === 'public' && (
        <div>
          <Navbar onNavigate={handlePublicNavigate} />

          <main>
            <Hero onNavigate={handlePublicNavigate} />
            <TrustPillars />
            <About />
            <Services />
            <LoanCalculatorSection onNavigate={handlePublicNavigate} />
            <HowItWorks onNavigate={handlePublicNavigate} />
            <ContactOfficeSection />
            <CTASection onNavigate={handlePublicNavigate} />
            <FAQ />
          </main>

          <Footer onNavigate={handlePublicNavigate} />
        </div>
      )}

      {/* 2. Login Page */}
      {view === 'login' && (
        <LoginPage
          onNavigate={(p, targetRole) => {
            if (p === 'home') setView('public')
            else if (p === 'register') setView('register')
            else {
              const role = targetRole || currentUser.role
              if (role === 'anggota' || role === 'calon_anggota') {
                setView('member')
              } else {
                setView('admin')
              }
            }
          }}
        />
      )}

      {/* 3. Register Page */}
      {view === 'register' && (
        <RegisterPage
          onNavigate={(p) => {
            if (p === 'home') setView('public')
            else if (p === 'login') setView('login')
            else setView('register')
          }}
        />
      )}

      {/* 4. Member Portal */}
      {view === 'member' && (
        <MemberLayout
          currentTab={memberTab}
          onSelectTab={setMemberTab}
          onExitToPublic={() => setView('public')}
          onSwitchToAdmin={() => setView('admin')}
        >
          {memberTab === 'dashboard' && <MemberDashboard onNavigateTab={setMemberTab} />}
          {memberTab === 'savings' && <MemberSavingsPage />}
          {memberTab === 'loans' && <MemberLoanPage />}
          {memberTab === 'transactions' && <MemberTransactionsPage />}
        </MemberLayout>
      )}

      {/* 5. Admin Portal */}
      {view === 'admin' && (
        <AdminLayout
          currentModule={adminModule}
          onSelectModule={setAdminModule}
          onExitToPublic={() => setView('public')}
          onSwitchToMember={() => setView('member')}
        >
          {adminModule === 'dashboard' && <AdminDashboard onNavigateModule={setAdminModule} />}
          {adminModule === 'members' && <MemberManagement />}
          {adminModule === 'savings' && <SavingsManagement />}
          {adminModule === 'loans' && <LoanManagement />}
          {adminModule === 'cash' && <CashManagement />}
          {adminModule === 'reports' && <FinancialReports />}
          {adminModule === 'audit' && <AuditTrailPage />}
        </AdminLayout>
      )}
    </div>
  )
}

export default function App() {
  return (
    <AppProvider>
      <AppContent />
    </AppProvider>
  )
}
