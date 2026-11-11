import React, { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Modal } from '../../components/ui/Modal'
import { EmptyState } from '../../components/ui/EmptyState'
import {
  IconSearch,
  IconShield,
  IconPlus,
  IconKey,
  IconCopy,
  IconCheck,
  IconUserPlus,
  IconEdit,
  IconTrash,
  IconUserCheck,
  IconMembers,
  IconEye,
} from '../../components/ui/Icons'
import {
  ChevronLeft,
  ChevronRight,
  ChevronsLeft,
  ChevronsRight,
  X,
  Filter,
} from 'lucide-react'
import { Officer, OfficerStatus, UserRole } from '../../types'

export const OfficerManagement: React.FC = () => {
  const {
    currentUser,
    officers,
    members,
    addOfficer,
    updateOfficer,
    resetOfficerPassword,
    toggleOfficerStatus,
    deleteOfficer,
  } = useApp()

  const [searchQuery, setSearchQuery] = useState('')
  const [roleFilter, setRoleFilter] = useState<'ALL' | UserRole>('ALL')
  const [statusFilter, setStatusFilter] = useState<'ALL' | OfficerStatus>('ALL')

  // Pagination states
  const [currentPage, setCurrentPage] = useState<number>(1)
  const [pageSize, setPageSize] = useState<number>(10)
  const [jumpPageInput, setJumpPageInput] = useState<string>('')
  const tableTopRef = React.useRef<HTMLDivElement>(null)

  // Modals state
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false)
  const [isPromoteModalOpen, setIsPromoteModalOpen] = useState(false)
  const [resetModalOfficer, setResetModalOfficer] = useState<Officer | null>(null)
  const [credentialSlipOfficer, setCredentialSlipOfficer] = useState<Officer | null>(null)

  const [editModalOfficer, setEditModalOfficer] = useState<Officer | null>(null)
  const [copiedSlip, setCopiedSlip] = useState(false)
  const [showSlipPassword, setShowSlipPassword] = useState(false)

  // Form states for Create New Officer
  const [createForm, setCreateForm] = useState({
    fullName: '',
    username: '',
    email: '',
    phone: '',
    role: 'sekretaris' as 'ketua' | 'sekretaris' | 'bendahara' | 'pengawas',
    positionTitle: '',
    skNumber: 'SK-05/KOP-PMI/X/2026',
    termStartYear: 2023,
    termEndYear: 2028,
    initialPassword: 'PengurusAwal' + Math.floor(100 + Math.random() * 900) + '!',
    mustChangePassword: true,
    notes: '',
  })

  // Form states for Promote Member
  const [promoteForm, setPromoteForm] = useState({
    selectedMemberId: '',
    role: 'bendahara' as 'ketua' | 'sekretaris' | 'bendahara' | 'pengawas',
    positionTitle: 'Wakil Bendahara Operasional',
    skNumber: 'SK-06/KOP-PMI/X/2026',
    termStartYear: 2023,
    termEndYear: 2028,
    username: '',
    initialPassword: 'Pengurus' + Math.floor(1000 + Math.random() * 9000) + '#',
    mustChangePassword: true,
    notes: '',
  })

  // Form state for Reset Password
  const [newResetPassword, setNewResetPassword] = useState('')

  // Quick Random Password Generator
  const generateRandomPassword = () => {
    const prefixes = ['Amanah', 'Koperasi', 'Peduli', 'Migran', 'Berkah']
    const randomPrefix = prefixes[Math.floor(Math.random() * prefixes.length)]
    const randomDigits = Math.floor(100 + Math.random() * 900)
    return `${randomPrefix}${randomDigits}!#`
  }

  // Sinkronisasi dengan Sidebar Kiri (Sub-Fitur AdminLayout)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'officers') return
      const { subId } = custom.detail
      if (['ALL', 'ketua', 'sekretaris', 'bendahara', 'pengawas'].includes(subId)) {
        setRoleFilter(subId as any)
      } else if (subId === 'create_officer') {
        setIsCreateModalOpen(true)
      } else if (subId === 'promote_member') {
        setPromoteForm((prev) => ({
          ...prev,
          initialPassword: generateRandomPassword(),
        }))
        setIsPromoteModalOpen(true)
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [])

  // Two-way sync: Update status active sub-feature di sidebar saat filter jabatan berubah
  React.useEffect(() => {
    window.dispatchEvent(
      new CustomEvent('admin-subfeature-sync', {
        detail: { module: 'officers', subId: roleFilter },
      })
    )
  }, [roleFilter])

  // KPI Calculations
  const totalOfficers = officers.length
  const activeOfficers = officers.filter((o) => o.status === 'ACTIVE').length
  const bendaharaCount = officers.filter((o) => o.role === 'bendahara' && o.status === 'ACTIVE').length
  const pengawasCount = officers.filter((o) => o.role === 'pengawas' && o.status === 'ACTIVE').length

  // Filtered officers
  const filteredOfficers = officers.filter((officer) => {
    const matchesSearch =
      officer.fullName.toLowerCase().includes(searchQuery.toLowerCase()) ||
      officer.username.toLowerCase().includes(searchQuery.toLowerCase()) ||
      officer.email.toLowerCase().includes(searchQuery.toLowerCase()) ||
      officer.positionTitle.toLowerCase().includes(searchQuery.toLowerCase()) ||
      officer.skNumber.toLowerCase().includes(searchQuery.toLowerCase())

    const matchesRole = roleFilter === 'ALL' || officer.role === roleFilter

    return matchesSearch && matchesRole
  })

  // Reset pagination on search or roleFilter change
  React.useEffect(() => {
    setCurrentPage(1)
  }, [roleFilter, searchQuery])

  const totalItems = filteredOfficers.length
  const totalPages = Math.max(1, Math.ceil(totalItems / pageSize))
  const paginatedOfficers = filteredOfficers.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  )

  const pageNumbers = React.useMemo(() => {
    if (totalPages <= 7) {
      return Array.from({ length: totalPages }, (_, i) => i + 1)
    }
    if (currentPage <= 4) {
      return [1, 2, 3, 4, 5, '...', totalPages]
    }
    if (currentPage >= totalPages - 3) {
      return [1, '...', totalPages - 4, totalPages - 3, totalPages - 2, totalPages - 1, totalPages]
    }
    return [1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalPages]
  }, [currentPage, totalPages])

  const handlePageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalPages))
    setCurrentPage(valid)
    if (tableTopRef.current) {
      tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handleJumpSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const target = parseInt(jumpPageInput, 10)
    if (!isNaN(target) && target >= 1 && target <= totalPages) {
      setCurrentPage(target)
      setJumpPageInput('')
      if (tableTopRef.current) {
        tableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
      }
    }
  }

  // Active members eligible for promotion (not already an officer)
  const eligibleMembers = members.filter(
    (m) => m.status === 'ACTIVE' && !officers.some((o) => o.memberId === m.id)
  )

  // Handler: Submit Create New Officer
  const handleCreateSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!createForm.fullName.trim() || !createForm.username.trim()) return

    const newOfficerData: Omit<Officer, 'id' | 'appointedAt'> = {
      userId: `USR-OFF-${Date.now()}`,
      fullName: createForm.fullName.trim(),
      username: createForm.username.trim().toLowerCase(),
      email: createForm.email.trim() || `${createForm.username.trim().toLowerCase()}@koperasi.id`,
      phone: createForm.phone.trim() || `0812${Date.now().toString().slice(-8)}`,
      role: createForm.role,
      positionTitle: createForm.positionTitle.trim() || `Pengurus Bidang ${createForm.role.toUpperCase()}`,
      skNumber: createForm.skNumber.trim(),
      termStartYear: Number(createForm.termStartYear),
      termEndYear: Number(createForm.termEndYear),
      status: 'ACTIVE',
      initialPassword: createForm.initialPassword,
      mustChangePassword: createForm.mustChangePassword,
      appointedBy: currentUser.name,
      notes: createForm.notes.trim(),
    }

    addOfficer(newOfficerData)
    setIsCreateModalOpen(false)

    // Open Credential Slip for Immediate Handover
    const createdMock: Officer = {
      ...newOfficerData,
      id: `OFF-NEW`,
      appointedAt: new Date().toISOString().split('T')[0],
    }
    setCredentialSlipOfficer(createdMock)

    // Reset Form
    setCreateForm({
      fullName: '',
      username: '',
      email: '',
      phone: '',
      role: 'sekretaris',
      positionTitle: '',
      skNumber: 'SK-05/KOP-PMI/X/2026',
      termStartYear: 2023,
      termEndYear: 2028,
      initialPassword: generateRandomPassword(),
      mustChangePassword: true,
      notes: '',
    })
  }

  // Handler: Submit Promote Member
  const handlePromoteSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const targetMember = members.find((m) => m.id === promoteForm.selectedMemberId)
    if (!targetMember) return

    const username =
      promoteForm.username.trim() ||
      targetMember.fullName.toLowerCase().replace(/[^a-z0-9]/g, '') + '.kop'

    const newOfficerData: Omit<Officer, 'id' | 'appointedAt'> = {
      userId: targetMember.userId || `USR-PROM-${Date.now()}`,
      memberId: targetMember.id,
      fullName: targetMember.fullName,
      username: username.toLowerCase(),
      email: targetMember.email,
      phone: targetMember.phone,
      role: promoteForm.role,
      positionTitle: promoteForm.positionTitle.trim() || `Pengurus ${promoteForm.role}`,
      skNumber: promoteForm.skNumber.trim(),
      termStartYear: Number(promoteForm.termStartYear),
      termEndYear: Number(promoteForm.termEndYear),
      status: 'ACTIVE',
      initialPassword: promoteForm.initialPassword,
      mustChangePassword: promoteForm.mustChangePassword,
      appointedBy: currentUser.name,
      notes: promoteForm.notes.trim() || `Diangkat dari Anggota Aktif (${targetMember.memberNumber})`,
    }

    addOfficer(newOfficerData)
    setIsPromoteModalOpen(false)

    // Open Credential Slip
    const createdMock: Officer = {
      ...newOfficerData,
      id: `OFF-PROM`,
      appointedAt: new Date().toISOString().split('T')[0],
    }
    setCredentialSlipOfficer(createdMock)

    // Reset Form
    setPromoteForm({
      selectedMemberId: '',
      role: 'bendahara',
      positionTitle: 'Wakil Bendahara Operasional',
      skNumber: 'SK-06/KOP-PMI/X/2026',
      termStartYear: 2023,
      termEndYear: 2028,
      username: '',
      initialPassword: generateRandomPassword(),
      mustChangePassword: true,
      notes: '',
    })
  }

  // Handler: Submit Reset Password
  const handleResetPasswordSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!resetModalOfficer || !newResetPassword.trim()) return

    resetOfficerPassword(resetModalOfficer.id, newResetPassword.trim())
    const updatedOfficer: Officer = {
      ...resetModalOfficer,
      initialPassword: newResetPassword.trim(),
      mustChangePassword: true,
    }
    setResetModalOfficer(null)
    setCredentialSlipOfficer(updatedOfficer)
    setNewResetPassword('')
  }

  // Copy Slip to Clipboard
  const handleCopySlip = (officer: Officer) => {
    const textToCopy = `KOPERASI KONSUMEN DESA PEDULI BURUH MIGRAN INDRAMAYU
--------------------------------------------------------
SURAT PEMBERITAHUAN KREDENSIAL AKUN PENGURUS
--------------------------------------------------------
Nama Lengkap    : ${officer.fullName}
Nomenklatur     : ${officer.positionTitle}
Hak Akses (Role): ${officer.role.toUpperCase()}
Nomor SK        : ${officer.skNumber}
Masa Bakti      : Periode ${officer.termStartYear} - ${officer.termEndYear}

INFORMASI LOGIN:
Username        : ${officer.username}
Password Awal   : ${officer.initialPassword || '(Telah diganti mandiri)'}
Alamat Portal   : http://localhost:8443/login

PERHATIAN:
1. Akun ini memiliki kewenangan administratif resmi koperasi.
2. Wajib mengganti password saat login pertama kali.
3. Dilarang membagikan kredensial login kepada pihak lain.
--------------------------------------------------------
Diterbitkan oleh: ${currentUser.name} (Ketua Pengurus)`

    navigator.clipboard.writeText(textToCopy)
    setCopiedSlip(true)
    setTimeout(() => setCopiedSlip(false), 2500)
  }

  // Helper for role styling (minimalist dot + label without heavy box)
  const getRoleBadge = (role: Officer['role']) => {
    switch (role) {
      case 'ketua':
        return (
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-stone-500">
            <span className="w-1.5 h-1.5 rounded-full bg-[#075D20] shrink-0" />
            <span>Ketua Pengurus</span>
          </span>
        )
      case 'bendahara':
        return (
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-stone-500">
            <span className="w-1.5 h-1.5 rounded-full bg-amber-500 shrink-0" />
            <span>Bendahara Keuangan</span>
          </span>
        )
      case 'sekretaris':
        return (
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-stone-500">
            <span className="w-1.5 h-1.5 rounded-full bg-blue-500 shrink-0" />
            <span>Sekretaris Umum</span>
          </span>
        )
      case 'pengawas':
        return (
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-stone-500">
            <span className="w-1.5 h-1.5 rounded-full bg-purple-500 shrink-0" />
            <span>Badan Pengawas</span>
          </span>
        )
      default:
        return (
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-stone-500">
            <span className="w-1.5 h-1.5 rounded-full bg-stone-400 shrink-0" />
            <span>{role}</span>
          </span>
        )
    }
  }

  return (
    <div className="space-y-5 w-full">
      {/* ─── Top Header Banner ─── */}
      <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs flex flex-col lg:flex-row lg:items-center lg:justify-between gap-4">
        <div>
          <h1 className="text-xl sm:text-2xl font-bold text-stone-900 tracking-tight">
            Manajemen Pengurus & Kredensial
          </h1>
          <p className="text-stone-500 text-xs sm:text-sm mt-1 max-w-2xl leading-relaxed">
            Kelola pengangkatan pengurus resmi Koperasi Konsumen Desa Peduli Buruh Migran Indramayu, penetapan nomor SK legal, penerbitan akun, serta kata sandi awal pengurus.
          </p>
        </div>

        <div className="text-right hidden sm:block shrink-0">
          <div className="text-xs text-stone-400 font-medium">Periode Kepengurusan</div>
          <div className="text-xs font-bold text-stone-800">2023 – 2028</div>
        </div>
      </div>

      {/* ─── KPI Executive Cards ─── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-5">
        <div className="bg-white p-5 rounded-2xl border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
          <div className="flex items-center justify-between text-stone-500 mb-2">
            <span className="text-xs font-bold uppercase tracking-wider">Total Pengurus</span>
            <div className="w-8 h-8 rounded-xl bg-[#E8F7F1] text-[#075D20] flex items-center justify-center">
              <IconMembers size={17} />
            </div>
          </div>
          <div>
            <div className="text-2xl font-extrabold text-stone-900 tracking-tight tabular-nums">{totalOfficers}</div>
            <div className="text-xs text-stone-500 mt-0.5 font-medium">
              {activeOfficers} pengurus berstatus aktif
            </div>
          </div>
        </div>

        <div className="bg-white p-5 rounded-2xl border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
          <div className="flex items-center justify-between text-stone-500 mb-2">
            <span className="text-xs font-bold uppercase tracking-wider">Pimpinan & Sekretariat</span>
            <div className="w-8 h-8 rounded-xl bg-blue-50 text-blue-700 flex items-center justify-center">
              <IconShield size={17} />
            </div>
          </div>
          <div>
            <div className="text-2xl font-extrabold text-stone-900 tracking-tight tabular-nums">
              {officers.filter((o) => (o.role === 'ketua' || o.role === 'sekretaris') && o.status === 'ACTIVE').length}
            </div>
            <div className="text-xs text-stone-500 mt-0.5 font-medium">Ketua & Sekretaris Umum</div>
          </div>
        </div>

        <div className="bg-white p-5 rounded-2xl border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
          <div className="flex items-center justify-between text-stone-500 mb-2">
            <span className="text-xs font-bold uppercase tracking-wider">Pengelola Keuangan</span>
            <div className="w-8 h-8 rounded-xl bg-amber-50 text-amber-700 flex items-center justify-center">
              <IconKey size={17} />
            </div>
          </div>
          <div>
            <div className="text-2xl font-extrabold text-stone-900 tracking-tight tabular-nums">{bendaharaCount}</div>
            <div className="text-xs text-stone-500 mt-0.5 font-medium">Bendahara Kas & Perbankan</div>
          </div>
        </div>

        <div className="bg-white p-5 rounded-2xl border border-[#DCE3DE] shadow-xs flex flex-col justify-between">
          <div className="flex items-center justify-between text-stone-500 mb-2">
            <span className="text-xs font-bold uppercase tracking-wider">Badan Pengawas</span>
            <div className="w-8 h-8 rounded-xl bg-purple-50 text-purple-700 flex items-center justify-center">
              <IconShield size={17} />
            </div>
          </div>
          <div>
            <div className="text-2xl font-extrabold text-stone-900 tracking-tight tabular-nums">{pengawasCount}</div>
            <div className="text-xs text-stone-500 mt-0.5 font-medium">Pengawas Tata Kelola Koperasi</div>
          </div>
        </div>
      </div>

      {/* ─── Unified Officers Table & Controls Card ─── */}
      <div ref={tableTopRef} className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs space-y-4">
        {/* Baris 1: Judul, Search Bar, & Page Size */}
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div className="flex items-center gap-2">
            <h2 className="font-bold text-base text-stone-900">
              Daftar Akun Pengurus Resmi
            </h2>
            <span className="text-xs text-stone-400 font-medium">
              ({totalItems})
            </span>
          </div>

          <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-3">
            {/* Search Bar */}
            <div className="relative min-w-[240px]">
              <IconSearch size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-stone-400" />
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => {
                  setSearchQuery(e.target.value)
                  setCurrentPage(1)
                }}
                placeholder="Cari nama, username, atau SK..."
                className="w-full pl-9 pr-8 py-2 rounded-xl border border-[#DCE3DE] text-xs focus:outline-none focus:border-[#075D20] transition-all placeholder:text-stone-400 bg-[#F8FAF7]"
              />
              {searchQuery && (
                <button
                  onClick={() => setSearchQuery('')}
                  className="absolute right-2.5 top-1/2 -translate-y-1/2 text-stone-400 hover:text-stone-600 cursor-pointer"
                >
                  <X size={12} />
                </button>
              )}
            </div>

            {/* Page size limit */}
            <div className="flex items-center gap-1.5 text-xs text-[#526158] shrink-0">
              <span>Baris:</span>
              <div className="inline-flex bg-[#F0F3EF] p-0.5 rounded-lg border border-[#DCE3DE]">
                {[10, 20, 50].map((limit) => (
                  <button
                    key={limit}
                    type="button"
                    onClick={() => {
                      setPageSize(limit)
                      setCurrentPage(1)
                    }}
                    className={`px-2.5 py-1 rounded-md text-xs font-semibold cursor-pointer transition-colors ${
                      pageSize === limit
                        ? 'bg-white text-[#075D20] shadow-2xs font-bold'
                        : 'text-[#7A857F] hover:text-[#17211C]'
                    }`}
                  >
                    {limit}
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>

        {/* Baris 2: Filter Per Jabatan Chips Tabs */}
        <div className="flex items-center gap-1.5 overflow-x-auto pb-1 no-scrollbar text-xs border-t border-[#F0F3EF] pt-3">
          {[
            { key: 'ALL', label: 'Semua Jabatan', count: officers.length },
            { key: 'ketua', label: 'Ketua Pengurus', count: officers.filter((o) => o.role === 'ketua').length },
            { key: 'sekretaris', label: 'Sekretariat', count: officers.filter((o) => o.role === 'sekretaris').length },
            { key: 'bendahara', label: 'Kebendaharaan', count: officers.filter((o) => o.role === 'bendahara').length },
            { key: 'pengawas', label: 'Badan Pengawas', count: officers.filter((o) => o.role === 'pengawas').length },
          ].map(({ key, label, count }) => {
            const isActive = roleFilter === key
            return (
              <button
                key={key}
                type="button"
                onClick={() => {
                  setRoleFilter(key as any)
                  setCurrentPage(1)
                }}
                className={`px-3.5 py-1.5 rounded-xl font-semibold transition-all cursor-pointer whitespace-nowrap flex items-center gap-1.5 text-xs ${
                  isActive
                    ? 'bg-[#09A46E] text-white shadow-xs font-bold'
                    : 'bg-[#F8FAF7] text-[#526158] hover:bg-[#EEF2ED] hover:text-[#17211C] border border-[#DCE3DE]'
                }`}
              >
                <span>{label}</span>
                <span
                  className={`px-1.5 py-0.5 rounded-full text-[10px] font-mono font-bold ${
                    isActive ? 'bg-white/20 text-white' : 'bg-stone-200/70 text-stone-700'
                  }`}
                >
                  {count}
                </span>
              </button>
            )
          })}
        </div>

        {totalItems === 0 ? (
          <div className="py-8 text-center">
            <EmptyState
              title="Tidak ada data pengurus ditemukan"
              description={
                searchQuery || roleFilter !== 'ALL'
                  ? 'Tidak ditemukan akun pengurus yang cocok dengan kriteria filter dan kata kunci pencarian.'
                  : 'Belum ada data pengurus yang tercatat.'
              }
            />
          </div>
        ) : (
          <>
            <div className="overflow-x-auto rounded-xl border border-stone-200">
              <table className="w-full text-left text-sm text-stone-700 min-w-[980px] border-collapse">
                <thead className="bg-stone-50/90 text-xs font-bold text-stone-600 uppercase tracking-wider border-b border-stone-200/80">
                  <tr>
                    <th className="px-5 py-3.5 w-[27%] whitespace-nowrap">Pengurus & Akun</th>
                    <th className="px-5 py-3.5 w-[20%] whitespace-nowrap">Nomenklatur & Peran</th>
                    <th className="px-5 py-3.5 w-[17%] whitespace-nowrap">Legalitas SK & Periode</th>
                    <th className="px-5 py-3.5 w-[14%] whitespace-nowrap">Kredensial Awal</th>
                    <th className="px-5 py-3.5 w-[8%] whitespace-nowrap">Status</th>
                    <th className="px-5 py-3.5 w-[14%] text-right whitespace-nowrap">Aksi Manajemen</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-100">
                  {paginatedOfficers.map((officer) => (
                    <tr key={officer.id} className="hover:bg-stone-50/70 transition-colors">
                      {/* Column: Officer Info */}
                      <td className="px-6 py-3.5 align-middle">
                        <div className="flex items-center gap-3">
                          <div className="w-9 h-9 rounded-full bg-stone-100 text-stone-700 font-bold flex items-center justify-center shrink-0 text-xs">
                            {officer.fullName
                              .split(' ')
                              .map((n) => n[0])
                              .slice(0, 2)
                              .join('')}
                          </div>
                          <div className="min-w-0 flex-1">
                            <div className="font-semibold text-stone-900 text-sm truncate">
                              {officer.fullName}
                            </div>
                            <div className="text-xs text-stone-400 mt-0.5 flex items-center gap-1.5 truncate max-w-[250px]">
                              <span className="font-mono text-stone-500">@{officer.username}</span>
                              {(officer.email || officer.phone) && (
                                <>
                                  <span className="text-stone-300">•</span>
                                  <span className="truncate">{officer.email || officer.phone}</span>
                                </>
                              )}
                            </div>
                          </div>
                        </div>
                      </td>

                      {/* Column: Position Title & Role */}
                      <td className="px-6 py-3.5 align-middle">
                        <div className="font-semibold text-stone-800 text-xs sm:text-sm leading-snug">
                          {officer.positionTitle}
                        </div>
                        <div className="mt-0.5">{getRoleBadge(officer.role)}</div>
                      </td>

                      {/* Column: Legal SK & Term */}
                      <td className="px-6 py-3.5 align-middle">
                        <div className="text-xs font-mono font-semibold text-stone-700 whitespace-nowrap">
                          {officer.skNumber}
                        </div>
                        <div className="text-[11px] text-stone-400 mt-0.5 whitespace-nowrap">
                          Periode {officer.termStartYear}–{officer.termEndYear}
                        </div>
                      </td>

                      {/* Column: Credentials */}
                      <td className="px-6 py-3.5 align-middle">
                        {officer.mustChangePassword ? (
                          <div className="inline-flex items-center gap-1.5">
                            <span className="font-mono text-xs text-stone-700 bg-stone-100 px-2 py-0.5 rounded font-medium whitespace-nowrap">
                              {officer.initialPassword || '******'}
                            </span>
                            <button
                              type="button"
                              onClick={() => handleCopySlip(officer)}
                              className="p-1 rounded text-stone-400 hover:text-stone-700 hover:bg-stone-100 cursor-pointer transition-colors"
                              title="Salin slip kredensial"
                            >
                              <IconCopy size={13} />
                            </button>
                          </div>
                        ) : (
                          <span className="text-xs text-stone-400 font-medium whitespace-nowrap">
                            Sudah diubah
                          </span>
                        )}
                      </td>

                      {/* Column: Status */}
                      <td className="px-6 py-3.5 align-middle whitespace-nowrap">
                        <span className="inline-flex items-center gap-1.5 text-xs font-medium text-stone-700">
                          <span
                            className={`w-1.5 h-1.5 rounded-full ${
                              officer.status === 'ACTIVE'
                                ? 'bg-[#075D20]'
                                : officer.status === 'DEMISIONER'
                                ? 'bg-amber-500'
                                : 'bg-stone-300'
                            }`}
                          />
                          {officer.status === 'ACTIVE'
                            ? 'Aktif'
                            : officer.status === 'DEMISIONER'
                            ? 'Demisioner'
                            : 'Nonaktif'}
                        </span>
                      </td>

                      {/* Column: Actions */}
                      <td className="px-6 py-3.5 text-right align-middle whitespace-nowrap">
                        <div className="inline-flex items-center justify-end gap-1">
                          {/* Reset Password Button */}
                          <button
                            type="button"
                            onClick={() => {
                              setResetModalOfficer(officer)
                              setNewResetPassword(generateRandomPassword())
                            }}
                            className="h-7 px-2.5 rounded-lg border border-stone-200 bg-white text-stone-600 hover:bg-stone-50 hover:text-stone-900 text-xs font-medium transition-colors flex items-center gap-1 cursor-pointer whitespace-nowrap"
                            title="Reset Password Awal Pengurus"
                          >
                            <IconKey size={12} className="text-stone-400" />
                            <span>Reset PW</span>
                          </button>

                          {/* Edit Button */}
                          <button
                            type="button"
                            onClick={() => setEditModalOfficer(officer)}
                            className="h-7 px-2.5 rounded-lg border border-stone-200 bg-white text-stone-600 hover:bg-stone-50 hover:text-stone-900 text-xs font-medium transition-colors cursor-pointer flex items-center gap-1 whitespace-nowrap"
                            title="Edit Data SK & Jabatan"
                          >
                            <IconEdit size={12} className="text-stone-400" />
                            <span>Edit</span>
                          </button>

                          {/* Toggle Active / Inactive Status */}
                          <button
                            type="button"
                            onClick={() => toggleOfficerStatus(officer.id)}
                            className={`h-7 px-2.5 rounded-lg border text-xs font-medium transition-colors cursor-pointer flex items-center gap-1 whitespace-nowrap ${
                              officer.status === 'ACTIVE'
                                ? 'border-stone-200 bg-white text-stone-500 hover:border-rose-200 hover:bg-rose-50 hover:text-rose-600'
                                : 'border-[#075D20]/30 bg-[#E8F7F1] text-[#075D20] hover:bg-[#D4EFE4]'
                            }`}
                            title={officer.status === 'ACTIVE' ? 'Nonaktifkan Pengurus' : 'Aktifkan Kembali Pengurus'}
                          >
                            <span>{officer.status === 'ACTIVE' ? 'Nonaktifkan' : 'Aktifkan'}</span>
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            {/* Pagination Controls */}
            <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-3 border-t border-[#DCE3DE]">
              <div className="flex items-center gap-3 text-xs text-[#526158]">
                <span>
                  Menampilkan <strong>{paginatedOfficers.length > 0 ? (currentPage - 1) * pageSize + 1 : 0}</strong> -{' '}
                  <strong>{Math.min(currentPage * pageSize, totalItems)}</strong> dari{' '}
                  <strong className="text-[#17211C]">{totalItems}</strong> pengurus
                </span>

                {totalPages > 5 && (
                  <form onSubmit={handleJumpSubmit} className="flex items-center gap-1.5 ml-2">
                    <span className="text-stone-300">|</span>
                    <span className="text-[11px] text-[#7A857F]">Lompat:</span>
                    <input
                      type="number"
                      min={1}
                      max={totalPages}
                      value={jumpPageInput}
                      onChange={(e) => setJumpPageInput(e.target.value)}
                      placeholder={String(currentPage)}
                      className="w-12 px-1.5 py-0.5 text-xs text-center rounded border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-[#F8FAF7]"
                    />
                    <button
                      type="submit"
                      className="px-2 py-0.5 rounded bg-stone-100 hover:bg-stone-200 text-[#17211C] text-[11px] font-semibold cursor-pointer"
                    >
                      Go
                    </button>
                  </form>
                )}
              </div>

              <div className="flex items-center gap-1">
                <button
                  onClick={() => handlePageChange(1)}
                  disabled={currentPage === 1}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Pertama"
                >
                  <ChevronsLeft size={16} />
                </button>
                <button
                  onClick={() => handlePageChange(currentPage - 1)}
                  disabled={currentPage === 1}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Sebelumnya"
                >
                  <ChevronLeft size={16} />
                </button>

                <div className="flex items-center gap-1 px-1">
                  {pageNumbers.map((p, idx) => {
                    if (p === '...') {
                      return (
                        <span key={`officer-ellipsis-${idx}`} className="px-2 text-stone-400 text-xs">
                          ...
                        </span>
                      )
                    }
                    const pageNum = Number(p)
                    const isCurrent = pageNum === currentPage
                    return (
                      <button
                        key={pageNum}
                        onClick={() => handlePageChange(pageNum)}
                        className={`min-w-8 h-8 px-2 text-xs font-semibold rounded-lg transition-colors cursor-pointer ${
                          isCurrent
                            ? 'bg-[#09A46E] text-white shadow-xs font-bold'
                            : 'bg-white border border-[#DCE3DE] text-[#526158] hover:bg-[#F8FAF7] hover:text-[#17211C]'
                        }`}
                      >
                        {pageNum}
                      </button>
                    )
                  })}
                </div>

                <button
                  onClick={() => handlePageChange(currentPage + 1)}
                  disabled={currentPage === totalPages}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Berikutnya"
                >
                  <ChevronRight size={16} />
                </button>
                <button
                  onClick={() => handlePageChange(totalPages)}
                  disabled={currentPage === totalPages}
                  className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  title="Halaman Terakhir"
                >
                  <ChevronsRight size={16} />
                </button>
              </div>
            </div>
          </>
        )}
      </div>

      {/* ─── MODAL 1: Tambah Pengurus Baru ─── */}
      {isCreateModalOpen && (
        <Modal
          isOpen={isCreateModalOpen}
          onClose={() => setIsCreateModalOpen(false)}
          title="Tambah Akun Pengurus Baru (Kredensial Awal)"
        >
          <form onSubmit={handleCreateSubmit} className="space-y-4">
            <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nama Lengkap & Gelar *
                </label>
                <input
                  id="input-officer-fullname"
                  type="text"
                  required
                  value={createForm.fullName}
                  onChange={(e) => {
                    const name = e.target.value
                    setCreateForm((prev) => ({
                      ...prev,
                      fullName: name,
                      username: prev.username || name.toLowerCase().replace(/[^a-z0-9]/g, '').slice(0, 14) + '.kop',
                    }))
                  }}
                  placeholder="Contoh: Drs. H. Bambang Soedirman, M.M."
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Username Akun Login *
                </label>
                <input
                  id="input-officer-username"
                  type="text"
                  required
                  value={createForm.username}
                  onChange={(e) => setCreateForm({ ...createForm, username: e.target.value })}
                  placeholder="Contoh: bambang.ketua"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-mono focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Email Resmi / Pribadi
                </label>
                <input
                  id="input-officer-email"
                  type="email"
                  value={createForm.email}
                  onChange={(e) => setCreateForm({ ...createForm, email: e.target.value })}
                  placeholder="pengurus@koperasi-berkah.id"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  No. HP / WhatsApp
                </label>
                <input
                  id="input-officer-phone"
                  type="tel"
                  value={createForm.phone}
                  onChange={(e) => setCreateForm({ ...createForm, phone: e.target.value })}
                  placeholder="081234567890"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Hak Akses Sistem (Peran) *
                </label>
                <select
                  id="select-officer-role"
                  value={createForm.role}
                  onChange={(e) =>
                    setCreateForm({
                      ...createForm,
                      role: e.target.value as any,
                      positionTitle:
                        e.target.value === 'bendahara'
                          ? 'Bendahara Kas & Perbankan'
                          : e.target.value === 'sekretaris'
                          ? 'Sekretaris Umum'
                          : e.target.value === 'pengawas'
                          ? 'Ketua Badan Pengawas'
                          : 'Ketua Pengurus',
                    })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-semibold focus:ring-2 focus:ring-emerald-500 focus:outline-none bg-white"
                >
                  <option value="sekretaris">Sekretaris (Verifikasi Berkas Fisik & KTP)</option>
                  <option value="bendahara">Bendahara (Kas, Simpanan, & Pencairan Pinjaman)</option>
                  <option value="pengawas">Pengawas (Audit Trail & Laporan RAT)</option>
                  <option value="ketua">Ketua (Superadmin & Persetujuan Pinjaman)</option>
                </select>
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nomenklatur Jabatan Resmi *
                </label>
                <input
                  type="text"
                  required
                  value={createForm.positionTitle}
                  onChange={(e) => setCreateForm({ ...createForm, positionTitle: e.target.value })}
                  placeholder="Contoh: Bendahara Kas & Bank"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-3 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nomor SK / Berita Acara *
                </label>
                <input
                  type="text"
                  required
                  value={createForm.skNumber}
                  onChange={(e) => setCreateForm({ ...createForm, skNumber: e.target.value })}
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs font-mono focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Mulai Periode (Tahun) *
                </label>
                <input
                  type="number"
                  required
                  value={createForm.termStartYear}
                  onChange={(e) => setCreateForm({ ...createForm, termStartYear: Number(e.target.value) })}
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Akhir Periode (Tahun) *
                </label>
                <input
                  type="number"
                  required
                  value={createForm.termEndYear}
                  onChange={(e) => setCreateForm({ ...createForm, termEndYear: Number(e.target.value) })}
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            {/* Kredensial Awal Section */}
            <div className="p-4 rounded-xl bg-stone-50 border border-stone-200 space-y-3">
              <div className="flex items-center justify-between">
                <label className="text-xs font-bold text-stone-800 flex items-center gap-1.5">
                  <IconKey size={14} className="text-amber-600" />
                  Password Awal Sementara (Untuk Serah Terima)
                </label>
                <button
                  type="button"
                  onClick={() =>
                    setCreateForm((prev) => ({
                      ...prev,
                      initialPassword: generateRandomPassword(),
                    }))
                  }
                  className="text-xs text-[#075D20] font-bold hover:underline"
                >
                  Acak Password
                </button>
              </div>

              <input
                id="input-officer-password"
                type="text"
                required
                value={createForm.initialPassword}
                onChange={(e) => setCreateForm({ ...createForm, initialPassword: e.target.value })}
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-mono bg-white focus:ring-2 focus:ring-[#075D20]/20 focus:border-[#075D20] focus:outline-none font-bold text-[#17211C]"
              />

              <label className="flex items-center gap-2 cursor-pointer text-xs text-stone-700 font-medium">
                <input
                  type="checkbox"
                  checked={createForm.mustChangePassword}
                  onChange={(e) => setCreateForm({ ...createForm, mustChangePassword: e.target.checked })}
                  className="w-4 h-4 rounded text-[#075D20] focus:ring-[#075D20] border-stone-300"
                />
                Wajibkan pengurus mengganti password ini saat login pertama kali
              </label>
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Catatan Tugas / Pembagian Kerja
              </label>
              <textarea
                rows={2}
                value={createForm.notes}
                onChange={(e) => setCreateForm({ ...createForm, notes: e.target.value })}
                placeholder="Penanggung jawab urusan operasional, legalitas, atau keuangan..."
                className="w-full p-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-[#075D20]/20 focus:border-[#075D20] focus:outline-none"
              />
            </div>

            <div className="flex justify-end gap-2 pt-3 border-t border-stone-100">
              <Button
                variant="outline"
                type="button"
                onClick={() => setIsCreateModalOpen(false)}
                className="h-10 px-4 active:scale-[0.98]"
              >
                Batal
              </Button>
              <Button
                id="btn-submit-officer"
                variant="primary"
                type="submit"
                className="bg-[#09A46E] hover:bg-[#078559] text-white font-bold h-10 px-5 active:scale-[0.98] shadow-xs cursor-pointer"
              >
                Simpan & Terbitkan Kredensial
              </Button>
            </div>
          </form>
        </Modal>
      )}

      {/* ─── MODAL 2: Angkat dari Anggota Aktif ─── */}
      {isPromoteModalOpen && (
        <Modal
          isOpen={isPromoteModalOpen}
          onClose={() => setIsPromoteModalOpen(false)}
          title="Promosikan Anggota Aktif Menjadi Pengurus"
        >
          <form onSubmit={handlePromoteSubmit} className="space-y-4">
            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Pilih Anggota Aktif *
              </label>
              <select
                required
                value={promoteForm.selectedMemberId}
                onChange={(e) => {
                  const mId = e.target.value
                  const m = members.find((x) => x.id === mId)
                  setPromoteForm((prev) => ({
                    ...prev,
                    selectedMemberId: mId,
                    username: m
                      ? m.fullName.toLowerCase().replace(/[^a-z0-9]/g, '').slice(0, 12) + '.kop'
                      : '',
                  }))
                }}
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-medium focus:ring-2 focus:ring-emerald-500 focus:outline-none bg-white"
              >
                <option value="">-- Pilih Anggota Aktif Koperasi --</option>
                {eligibleMembers.map((m) => (
                  <option key={m.id} value={m.id}>
                    {m.fullName} ({m.memberNumber}) • NIK: {m.nik}
                  </option>
                ))}
              </select>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Jabatan Kepengurusan *
                </label>
                <select
                  value={promoteForm.role}
                  onChange={(e) =>
                    setPromoteForm({
                      ...promoteForm,
                      role: e.target.value as any,
                      positionTitle:
                        e.target.value === 'bendahara'
                          ? 'Bendahara Operasional'
                          : e.target.value === 'sekretaris'
                          ? 'Sekretaris II'
                          : e.target.value === 'pengawas'
                          ? 'Anggota Badan Pengawas'
                          : 'Wakil Ketua',
                    })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-semibold focus:ring-2 focus:ring-emerald-500 focus:outline-none bg-white"
                >
                  <option value="bendahara">Bendahara (Keuangan & Pencairan)</option>
                  <option value="sekretaris">Sekretaris (Administrasi Anggota)</option>
                  <option value="pengawas">Pengawas (Kepatuhan & Pengawasan)</option>
                  <option value="ketua">Ketua Pengurus</option>
                </select>
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nomenklatur Jabatan *
                </label>
                <input
                  type="text"
                  required
                  value={promoteForm.positionTitle}
                  onChange={(e) => setPromoteForm({ ...promoteForm, positionTitle: e.target.value })}
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Username Login Baru *
                </label>
                <input
                  type="text"
                  required
                  value={promoteForm.username}
                  onChange={(e) => setPromoteForm({ ...promoteForm, username: e.target.value })}
                  placeholder="username.pengurus"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-mono focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nomor SK Pengangkatan *
                </label>
                <input
                  type="text"
                  required
                  value={promoteForm.skNumber}
                  onChange={(e) => setPromoteForm({ ...promoteForm, skNumber: e.target.value })}
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs font-mono focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div className="p-4 rounded-xl bg-stone-50 border border-stone-200 space-y-3">
              <div className="flex items-center justify-between">
                <label className="text-xs font-bold text-stone-800 flex items-center gap-1.5">
                  <IconKey size={14} className="text-amber-600" />
                  Password Awal Pengurus
                </label>
                <button
                  type="button"
                  onClick={() =>
                    setPromoteForm((prev) => ({
                      ...prev,
                      initialPassword: generateRandomPassword(),
                    }))
                  }
                  className="text-xs text-[#075D20] font-bold hover:underline"
                >
                  Acak Password
                </button>
              </div>

              <input
                type="text"
                required
                value={promoteForm.initialPassword}
                onChange={(e) => setPromoteForm({ ...promoteForm, initialPassword: e.target.value })}
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-mono bg-white font-bold text-[#17211C] focus:ring-2 focus:ring-[#075D20]/20 focus:border-[#075D20] focus:outline-none"
              />

              <label className="flex items-center gap-2 cursor-pointer text-xs text-stone-700 font-medium">
                <input
                  type="checkbox"
                  checked={promoteForm.mustChangePassword}
                  onChange={(e) => setPromoteForm({ ...promoteForm, mustChangePassword: e.target.checked })}
                  className="w-4 h-4 rounded text-[#075D20] focus:ring-[#075D20] border-stone-300"
                />
                Wajibkan anggota mengganti password ini saat login panel pengurus
              </label>
            </div>

            <div className="flex justify-end gap-2 pt-3 border-t border-stone-100">
              <Button
                variant="outline"
                type="button"
                onClick={() => setIsPromoteModalOpen(false)}
                className="h-10 px-4 active:scale-[0.98]"
              >
                Batal
              </Button>
              <Button
                variant="primary"
                type="submit"
                disabled={!promoteForm.selectedMemberId}
                className="bg-[#09A46E] hover:bg-[#078559] text-white font-bold h-10 px-5 active:scale-[0.98] shadow-xs cursor-pointer disabled:opacity-50"
              >
                Angkat & Buat Akun Pengurus
              </Button>
            </div>
          </form>
        </Modal>
      )}

      {/* ─── MODAL 3: Reset Password Awal Pengurus ─── */}
      {resetModalOfficer && (
        <Modal
          isOpen={!!resetModalOfficer}
          onClose={() => setResetModalOfficer(null)}
          title="Reset Password Awal Pengurus"
        >
          <form onSubmit={handleResetPasswordSubmit} className="space-y-4">
            <div className="p-3.5 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] text-xs space-y-1">
              <div className="text-stone-500">Pengurus: <strong className="text-stone-900">{resetModalOfficer.fullName}</strong> (@{resetModalOfficer.username})</div>
              <div className="text-stone-500">Jabatan: <span className="font-semibold text-stone-800">{resetModalOfficer.positionTitle}</span></div>
            </div>

            <div>
              <div className="flex items-center justify-between mb-1">
                <label className="text-xs font-bold text-stone-700">
                  Password Awal Baru *
                </label>
                <button
                  type="button"
                  onClick={() => setNewResetPassword(generateRandomPassword())}
                  className="text-xs text-[#075D20] font-bold hover:underline"
                >
                  Acak Password
                </button>
              </div>
              <input
                type="text"
                required
                value={newResetPassword}
                onChange={(e) => setNewResetPassword(e.target.value)}
                placeholder="Masukkan kata sandi baru"
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-mono font-bold text-stone-900 focus:ring-2 focus:ring-[#075D20]/20 focus:border-[#075D20] focus:outline-none"
              />
            </div>

            <div className="flex justify-end gap-2 pt-3 border-t border-stone-100">
              <Button
                variant="outline"
                type="button"
                onClick={() => setResetModalOfficer(null)}
                className="h-10 px-4 active:scale-[0.98]"
              >
                Batal
              </Button>
              <Button
                variant="primary"
                type="submit"
                className="bg-[#09A46E] hover:bg-[#078559] text-white font-bold h-10 px-5 active:scale-[0.98] shadow-xs cursor-pointer"
              >
                Reset & Tampilkan Slip
              </Button>
            </div>
          </form>
        </Modal>
      )}

      {/* ─── MODAL 4: Slip Serah Terima Kredensial Pengurus ─── */}
      {credentialSlipOfficer && (
        <Modal
          isOpen={!!credentialSlipOfficer}
          onClose={() => {
            setCredentialSlipOfficer(null)
            setShowSlipPassword(false)
          }}
          title="Slip Serah Terima Kredensial Pengurus"
        >
          <div className="space-y-4">
            {/* Certificate Style Box */}
            <div className="p-5 rounded-2xl bg-gradient-to-b from-stone-900 to-[#091510] text-stone-100 border border-emerald-900/60 shadow-lg relative overflow-hidden">
              <div className="absolute top-0 right-0 w-32 h-32 bg-emerald-500/10 rounded-full blur-2xl" />

              <div className="flex items-center gap-3 border-b border-white/10 pb-3 mb-4">
                <img
                  src="/assets/logo.png"
                  alt="Logo"
                  className="w-9 h-9 object-contain bg-white rounded-lg p-0.5"
                />
                <div>
                  <div className="font-extrabold text-xs text-white uppercase tracking-wider">
                    Koperasi Buruh Migran Indramayu
                  </div>
                  <div className="text-[10px] text-emerald-400 font-mono">
                    SURAT KREDENSIAL RESMI • AKUN PENGURUS
                  </div>
                </div>
              </div>

              <div className="space-y-2.5 text-xs">
                <div className="flex justify-between py-1 border-b border-white/5">
                  <span className="text-stone-400">Nama Pengurus:</span>
                  <span className="font-bold text-white text-right">{credentialSlipOfficer.fullName}</span>
                </div>
                <div className="flex justify-between py-1 border-b border-white/5">
                  <span className="text-stone-400">Jabatan:</span>
                  <span className="font-semibold text-emerald-300 text-right">{credentialSlipOfficer.positionTitle}</span>
                </div>
                <div className="flex justify-between py-1 border-b border-white/5">
                  <span className="text-stone-400">Nomor SK:</span>
                  <span className="font-mono text-stone-200">{credentialSlipOfficer.skNumber}</span>
                </div>
                <div className="flex justify-between py-1 border-b border-white/5">
                  <span className="text-stone-400">Periode Jabatan:</span>
                  <span className="font-medium text-stone-200">
                    {credentialSlipOfficer.termStartYear} – {credentialSlipOfficer.termEndYear}
                  </span>
                </div>

                <div className="pt-2">
                  <div className="p-3 rounded-xl bg-white/5 border border-white/10 space-y-2">
                    <div className="flex justify-between items-center">
                      <span className="text-stone-400">Username Login:</span>
                      <span className="font-mono font-bold text-white bg-black/40 px-2 py-0.5 rounded">
                        {credentialSlipOfficer.username}
                      </span>
                    </div>

                    <div className="flex justify-between items-center">
                      <span className="text-stone-400">Password Awal:</span>
                      <div className="flex items-center gap-2">
                        <span className="font-mono font-bold text-emerald-400 bg-black/40 px-2 py-0.5 rounded">
                          {showSlipPassword
                            ? credentialSlipOfficer.initialPassword || '(Telah Diperbarui)'
                            : '••••••••••••'}
                        </span>
                        <button
                          type="button"
                          onClick={() => setShowSlipPassword(!showSlipPassword)}
                          className="text-stone-400 hover:text-white"
                          title="Lihat / Sembunyikan Password"
                        >
                          <IconEye size={14} />
                        </button>
                      </div>
                    </div>

                    <div className="flex justify-between items-center text-[10px] text-stone-400">
                      <span>URL Portal:</span>
                      <span className="font-mono text-emerald-300">http://localhost:8443/login</span>
                    </div>
                  </div>
                </div>

                <div className="text-[10px] text-amber-300/90 pt-1 leading-relaxed">
                  * Catatan: Pengurus diwajibkan segera mengganti password awal pada saat pertama kali login.
                </div>
              </div>
            </div>

            {/* Action Buttons */}
            <div className="flex items-center justify-between gap-3 pt-2">
              <Button
                variant="outline"
                onClick={() => {
                  setCredentialSlipOfficer(null)
                  setShowSlipPassword(false)
                }}
                className="h-10 px-4 active:scale-[0.98]"
              >
                Tutup
              </Button>

              <Button
                variant="primary"
                onClick={() => handleCopySlip(credentialSlipOfficer)}
                className="bg-[#09A46E] hover:bg-[#078559] text-white font-bold h-10 px-5 active:scale-[0.98] shadow-xs cursor-pointer"
              >
                {copiedSlip ? (
                  <>
                    <IconCheck size={16} className="mr-1.5" />
                    Tersalin ke Clipboard!
                  </>
                ) : (
                  <>
                    <IconCopy size={16} className="mr-1.5" />
                    Salin Teks Kredensial
                  </>
                )}
              </Button>
            </div>
          </div>
        </Modal>
      )}

      {/* ─── MODAL 5: Edit Data Jabatan & SK ─── */}
      {editModalOfficer && (
        <Modal
          isOpen={!!editModalOfficer}
          onClose={() => setEditModalOfficer(null)}
          title="Edit Data Jabatan & Legalitas SK"
        >
          <form
            onSubmit={(e) => {
              e.preventDefault()
              updateOfficer(editModalOfficer.id, {
                fullName: editModalOfficer.fullName,
                positionTitle: editModalOfficer.positionTitle,
                skNumber: editModalOfficer.skNumber,
                termStartYear: editModalOfficer.termStartYear,
                termEndYear: editModalOfficer.termEndYear,
                status: editModalOfficer.status,
                notes: editModalOfficer.notes,
              })
              setEditModalOfficer(null)
            }}
            className="space-y-4"
          >
            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Nama Lengkap & Gelar
              </label>
              <input
                type="text"
                required
                value={editModalOfficer.fullName}
                onChange={(e) =>
                  setEditModalOfficer({ ...editModalOfficer, fullName: e.target.value })
                }
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Nomenklatur Jabatan Resmi
              </label>
              <input
                type="text"
                required
                value={editModalOfficer.positionTitle}
                onChange={(e) =>
                  setEditModalOfficer({ ...editModalOfficer, positionTitle: e.target.value })
                }
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
              />
            </div>

            <div className="grid grid-cols-1 md:grid-cols-3 gap-3.5">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nomor SK
                </label>
                <input
                  type="text"
                  required
                  value={editModalOfficer.skNumber}
                  onChange={(e) =>
                    setEditModalOfficer({ ...editModalOfficer, skNumber: e.target.value })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs font-mono focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Mulai Periode
                </label>
                <input
                  type="number"
                  required
                  value={editModalOfficer.termStartYear}
                  onChange={(e) =>
                    setEditModalOfficer({
                      ...editModalOfficer,
                      termStartYear: Number(e.target.value),
                    })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Akhir Periode
                </label>
                <input
                  type="number"
                  required
                  value={editModalOfficer.termEndYear}
                  onChange={(e) =>
                    setEditModalOfficer({
                      ...editModalOfficer,
                      termEndYear: Number(e.target.value),
                    })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Status Kepengurusan
              </label>
              <select
                value={editModalOfficer.status}
                onChange={(e) =>
                  setEditModalOfficer({
                    ...editModalOfficer,
                    status: e.target.value as OfficerStatus,
                  })
                }
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-sm font-semibold focus:ring-2 focus:ring-emerald-500 focus:outline-none bg-white"
              >
                <option value="ACTIVE">ACTIVE (Aktif Bertugas)</option>
                <option value="INACTIVE">INACTIVE (Nonaktif Sementara)</option>
                <option value="DEMISIONER">DEMISIONER (Telah Selesai Masa Bakti)</option>
              </select>
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Catatan Penugasan
              </label>
              <textarea
                rows={2}
                value={editModalOfficer.notes || ''}
                onChange={(e) =>
                  setEditModalOfficer({ ...editModalOfficer, notes: e.target.value })
                }
                className="w-full p-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none"
              />
            </div>

            <div className="flex justify-end gap-2 pt-3 border-t border-stone-100">
              <Button
                variant="outline"
                type="button"
                onClick={() => setEditModalOfficer(null)}
                className="h-10 px-4 active:scale-[0.98]"
              >
                Batal
              </Button>
              <Button
                variant="primary"
                type="submit"
                className="bg-[#09A46E] hover:bg-[#078559] text-white font-bold h-10 px-5 active:scale-[0.98] shadow-xs cursor-pointer"
              >
                Simpan Perubahan
              </Button>
            </div>
          </form>
        </Modal>
      )}
    </div>
  )
}
