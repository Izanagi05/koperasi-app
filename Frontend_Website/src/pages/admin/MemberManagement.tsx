import React, { useState, useMemo, useRef } from 'react'
import * as XLSX from 'xlsx'
import { useApp } from '../../context/AppContext'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Modal } from '../../components/ui/Modal'
import { EmptyState } from '../../components/ui/EmptyState'
import {
  IconSearch,
  IconCheck,
  IconUserCheck,
  IconMembers,
  IconShield,
  IconPlus,
} from '../../components/ui/Icons'
import {
  FileSpreadsheet,
  Download,
  UploadCloud,
  AlertCircle,
  CheckCircle2,
  AlertTriangle,
  X,
  Coins,
  Wallet,
  FileText,
  RefreshCw,
  UserPlus,
  Eye,
  ChevronLeft,
  ChevronRight,
  ChevronsLeft,
  ChevronsRight,
  ChevronDown,
} from 'lucide-react'
import {
  downloadMemberExcelTemplate,
  parseMemberSpreadsheet,
  SpreadsheetParseResult,
  ParsedMemberRow,
} from '../../services/excelMemberImporter'
import { hasPermission } from '../../services/rbac'
import { Member } from '../../types'

type ViewMode = 'paginate' | 'load_more'
type PageSizeOption = 10 | 15 | 25 | 50

export const MemberManagement: React.FC = () => {
  const {
    currentUser,
    members,
    verifyMemberPhysical,
    paySimpananPokokPartial,
    paySimpananPokokFull,
    addExistingMemberManual,
    importLegacyMembersWithSavings,
    getMemberSavingsSummary,
    registerNewMember,
  } = useApp()

  const [activeTab, setActiveTab] = useState<'calon' | 'aktif'>('calon')
  const [searchQuery, setSearchQuery] = useState('')
  const [selectedMember, setSelectedMember] = useState<Member | null>(null)
  const [previewKtpMember, setPreviewKtpMember] = useState<Member | null>(null)

  // Dual-mode pagination states for Active Members list
  const [viewMode, setViewMode] = useState<ViewMode>('paginate')
  const [pageSize, setPageSize] = useState<PageSizeOption>(15)
  const [currentPage, setCurrentPage] = useState<number>(1)
  const [visibleCount, setVisibleCount] = useState<number>(15)
  const [jumpPageInput, setJumpPageInput] = useState<string>('')
  const activeTableTopRef = useRef<HTMLDivElement>(null)

  // Modal Pembayaran Simpanan Pokok (Bendahara)
  const [payModal, setPayModal] = useState<{
    member: Member
    nominal: number
    isPelunasan?: boolean
    source: 'KAS_TUNAI' | 'BANK'
  } | null>(null)

  // Modal Input Anggota Baru (Pengurus)
  const [isNewMemberModalOpen, setIsNewMemberModalOpen] = useState(false)
  const [isSubmittingNewMember, setIsSubmittingNewMember] = useState(false)
  const [newMemberForm, setNewMemberForm] = useState({
    fullName: '',
    nik: '',
    phone: '',
    email: '',
    address: '',
    occupation: 'Wiraswasta / Pekerja Migran',
    gender: 'Laki-laki' as 'Laki-laki' | 'Perempuan',
    birthDate: '1990-01-01',
    birthPlace: 'Indramayu',
    initialPassword: 'Anggota' + Math.floor(100 + Math.random() * 900) + '!',
  })

  // Modal Input & Impor Anggota Lama (Sekretaris & Ketua)
  const [isLegacyModalOpen, setIsLegacyModalOpen] = useState(false)
  const [legacyModalTab, setLegacyModalTab] = useState<'excel' | 'manual'>('excel')

  // State untuk Impor Massal Excel
  const [excelFile, setExcelFile] = useState<File | null>(null)
  const [isParsing, setIsParsing] = useState(false)
  const [parseError, setParseError] = useState<string | null>(null)
  const [parseResult, setParseResult] = useState<SpreadsheetParseResult | null>(null)
  const [isDragging, setIsDragging] = useState(false)
  const [previewFilter, setPreviewFilter] = useState<'ALL' | 'VALID' | 'WARNING' | 'ERROR'>('ALL')
  const [previewSearch, setPreviewSearch] = useState('')
  const [syncCashSetting, setSyncCashSetting] = useState(true)
  const [cashSourceSetting, setCashSourceSetting] = useState<'KAS_TUNAI' | 'BANK'>('BANK')

  // State untuk Input Manual 1 Anggota Lama
  const [legacyForm, setLegacyForm] = useState({
    fullName: '',
    nik: '',
    memberNumber: '',
    phone: '',
    email: '',
    address: '',
    occupation: '',
    gender: 'Laki-laki' as 'Laki-laki' | 'Perempuan' | 'Lainnya',
    birthDate: '1985-01-01',
    birthPlace: 'Indramayu',
    simpananPokokPaidAmount: 1_000_000,
    simpananWajibAmount: 300_000,
    simpananSukarelaAmount: 0,
    source: 'BANK' as 'KAS_TUNAI' | 'BANK',
    syncCash: true,
    registrationDate: new Date().toISOString().split('T')[0],
  })

  // Ekspor Seluruh Data Anggota ke Format Spreadsheet Excel (.xlsx)
  const handleExportSpreadsheet = () => {
    try {
      const exportRows = members.map((m, index) => {
        const sav = getMemberSavingsSummary(m.id)
        return {
          'No': index + 1,
          'Nomor Anggota': m.memberNumber || '-',
          'Nama Lengkap': m.fullName,
          'NIK': m.nik,
          'No. Telepon': m.phone || '-',
          'Email': m.email || '-',
          'Alamat': m.address || '-',
          'Pekerjaan': m.occupation || '-',
          'Jenis Kelamin': m.gender || '-',
          'Tempat Lahir': m.birthPlace || '-',
          'Tanggal Lahir': m.birthDate || '-',
          'Tanggal Bergabung': m.registrationDate || '-',
          'Status Keanggotaan': m.status === 'ACTIVE' ? 'Aktif' : 'Calon (Verifikasi)',
          'Status Simpanan Pokok':
            m.simpananPokokStatus === 'PAID_FULL'
              ? 'Lunas (1 Jt)'
              : m.simpananPokokStatus === 'PARTIAL_500K'
              ? 'Sebagian (500rb)'
              : 'Belum Bayar',
          'Total Simpanan Pokok (Rp)': sav.pokok,
          'Total Simpanan Wajib (Rp)': sav.wajib,
          'Total Simpanan Sukarela (Rp)': sav.sukarela,
          'Total Akumulasi Simpanan (Rp)': sav.total,
        }
      })

      const worksheet = XLSX.utils.json_to_sheet(exportRows)
      const workbook = XLSX.utils.book_new()
      XLSX.utils.book_append_sheet(workbook, worksheet, 'Data Anggota')
      XLSX.writeFile(
        workbook,
        `Data_Anggota_Koperasi_${new Date().toISOString().split('T')[0]}.xlsx`
      )
    } catch (err) {
      console.error('Ekspor spreadsheet gagal:', err)
      alert('Gagal mengekspor data spreadsheet.')
    }
  }

  // Sinkronisasi dengan Sidebar Kiri (Sub-Fitur AdminLayout)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'members') return
      const { subId } = custom.detail
      if (subId === 'calon') {
        setActiveTab('calon')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'aktif') {
        setActiveTab('aktif')
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'input_lama') {
        setLegacyModalTab('manual')
        setIsLegacyModalOpen(true)
      } else if (subId === 'input_baru') {
        setIsNewMemberModalOpen(true)
      } else if (subId === 'export_excel') {
        handleExportSpreadsheet()
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [members])

  // Two-way sync: Update status active sub-feature di sidebar saat tab berubah
  React.useEffect(() => {
    window.dispatchEvent(
      new CustomEvent('admin-subfeature-sync', {
        detail: { module: 'members', subId: activeTab },
      })
    )
  }, [activeTab])

  const handleFileSelect = async (file: File | null) => {
    if (!file) return
    setIsParsing(true)
    setParseError(null)
    setExcelFile(file)
    try {
      const res = await parseMemberSpreadsheet(file)
      setParseResult(res)
    } catch (err: any) {
      console.error('Spreadsheet parse failed:', err)
      setParseError(err?.message || 'Gagal membaca spreadsheet. Pastikan file valid (.xlsx / .csv).')
      setParseResult(null)
    } finally {
      setIsParsing(false)
    }
  }

  const handleDragOver = (e: React.DragEvent) => {
    e.preventDefault()
    setIsDragging(true)
  }

  const handleDragLeave = () => {
    setIsDragging(false)
  }

  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault()
    setIsDragging(false)
    const file = e.dataTransfer.files?.[0]
    if (file) {
      handleFileSelect(file)
    }
  }

  const handleExecuteExcelImport = async () => {
    if (!parseResult || parseResult.rows.length === 0) return
    const validRows = parseResult.rows.filter((r) => r.status !== 'error')
    if (validRows.length === 0) {
      alert('Tidak ada baris data valid untuk diimpor. Periksa catatan pada tabel pratinjau.')
      return
    }

    await importLegacyMembersWithSavings(validRows, {
      syncToCashBalance: syncCashSetting,
      defaultCashSource: cashSourceSetting,
    })

    setIsLegacyModalOpen(false)
    setExcelFile(null)
    setParseResult(null)
    setActiveTab('aktif')
  }

  const handleSubmitLegacy = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!legacyForm.fullName || !legacyForm.nik) return
    await addExistingMemberManual({
      ...legacyForm,
      simpananPokokPaidAmount: Number(legacyForm.simpananPokokPaidAmount),
      simpananWajibAmount: Number(legacyForm.simpananWajibAmount || 0),
      simpananSukarelaAmount: Number(legacyForm.simpananSukarelaAmount || 0),
      source: legacyForm.source,
      syncCash: legacyForm.syncCash,
    })
    setIsLegacyModalOpen(false)
    setActiveTab('aktif')
    setLegacyForm({
      fullName: '',
      nik: '',
      memberNumber: '',
      phone: '',
      email: '',
      address: '',
      occupation: '',
      gender: 'Laki-laki',
      birthDate: '1985-01-01',
      birthPlace: 'Indramayu',
      simpananPokokPaidAmount: 1_000_000,
      simpananWajibAmount: 300_000,
      simpananSukarelaAmount: 0,
      source: 'BANK',
      syncCash: true,
      registrationDate: new Date().toISOString().split('T')[0],
    })
  }

  const canVerify = hasPermission(currentUser.role, 'members.verify') || currentUser.role === 'ketua'
  const canReceiveCash = hasPermission(currentUser.role, 'savings.create') || currentUser.role === 'ketua'

  const calonList = members.filter(
    (m) => m.status === 'PENDING_VERIFICATION' || m.status === 'PAYMENT_PENDING'
  )
  const activeList = members.filter((m) => m.status === 'ACTIVE')

  const filteredActiveList = activeList.filter(
    (m) =>
      m.fullName.toLowerCase().includes(searchQuery.toLowerCase()) ||
      m.nik.includes(searchQuery) ||
      m.memberNumber.toLowerCase().includes(searchQuery.toLowerCase())
  )

  // Dual-mode pagination metrics for active members
  const totalActive = filteredActiveList.length
  const totalPages = Math.max(1, Math.ceil(totalActive / pageSize))

  // Ensure current page is valid when total pages change
  React.useEffect(() => {
    if (currentPage > totalPages) {
      setCurrentPage(totalPages)
    }
  }, [currentPage, totalPages])

  const handleSearchChange = (query: string) => {
    setSearchQuery(query)
    setCurrentPage(1)
    setVisibleCount(pageSize)
  }

  const displayedActiveList = useMemo(() => {
    if (viewMode === 'load_more') {
      return filteredActiveList.slice(0, visibleCount)
    }
    const start = (currentPage - 1) * pageSize
    return filteredActiveList.slice(start, start + pageSize)
  }, [filteredActiveList, viewMode, currentPage, pageSize, visibleCount])

  const scrollToActiveTable = () => {
    if (activeTableTopRef.current) {
      activeTableTopRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const handlePageChange = (page: number) => {
    const valid = Math.max(1, Math.min(page, totalPages))
    setCurrentPage(valid)
    scrollToActiveTable()
  }

  const handleLoadMore = () => {
    setVisibleCount((prev) => Math.min(prev + pageSize, totalActive))
  }

  const handlePageSizeChange = (newSize: PageSizeOption) => {
    setPageSize(newSize)
    setCurrentPage(1)
    setVisibleCount(newSize)
  }

  const handleJumpSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const target = parseInt(jumpPageInput, 10)
    if (!isNaN(target) && target >= 1 && target <= totalPages) {
      setCurrentPage(target)
      setJumpPageInput('')
      scrollToActiveTable()
    }
  }

  const pageNumbers = useMemo(() => {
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

  const handleConfirmPayment = () => {
    if (!payModal) return
    if (payModal.nominal === 500_000 && !payModal.isPelunasan) {
      paySimpananPokokPartial(payModal.member.id, payModal.source)
    } else {
      paySimpananPokokFull(payModal.member.id, payModal.source)
    }
    setPayModal(null)
  }

  const handleRegisterNewMember = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!newMemberForm.fullName.trim() || !newMemberForm.nik.trim()) {
      alert('Nama lengkap dan NIK wajib diisi!')
      return
    }
    if (newMemberForm.nik.trim().length !== 16) {
      alert('NIK harus 16 digit angka sesuai KTP!')
      return
    }

    try {
      setIsSubmittingNewMember(true)
      const res = await registerNewMember({
        userId: 'USR-' + newMemberForm.nik.trim(),
        username: newMemberForm.nik.trim(),
        fullName: newMemberForm.fullName.trim(),
        nik: newMemberForm.nik.trim(),
        phone: newMemberForm.phone.trim() || '081234567890',
        email: newMemberForm.email.trim() || `${newMemberForm.nik.trim()}@anggota.koperasi.id`,
        address: newMemberForm.address.trim() || 'Indramayu, Jawa Barat',
        occupation: newMemberForm.occupation,
        gender: newMemberForm.gender,
        birthDate: newMemberForm.birthDate,
        birthPlace: newMemberForm.birthPlace,
        password: newMemberForm.initialPassword,
      })

      if (res && res.success) {
        alert(res.message || 'Pendaftaran calon anggota baru berhasil!')
        setIsNewMemberModalOpen(false)
        setActiveTab('calon')
        setNewMemberForm({
          fullName: '',
          nik: '',
          phone: '',
          email: '',
          address: '',
          occupation: 'Wiraswasta / Pekerja Migran',
          gender: 'Laki-laki',
          birthDate: '1990-01-01',
          birthPlace: 'Indramayu',
          initialPassword: 'Anggota' + Math.floor(100 + Math.random() * 900) + '!',
        })
      } else {
        alert(res?.message || 'Gagal mendaftarkan anggota baru.')
      }
    } catch (err: any) {
      alert(err?.message || 'Terjadi kesalahan saat pendaftaran anggota.')
    } finally {
      setIsSubmittingNewMember(false)
    }
  }

  return (
    <div className="space-y-5 w-full">
      {/* Header (Clean Bento Header without duplicate buttons) */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 bg-white p-5 sm:p-6 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <h1 className="text-xl sm:text-2xl font-bold text-[#17211C] tracking-tight">
            {activeTab === 'calon' ? 'Verifikasi Calon Anggota' : 'Daftar Anggota Aktif'}
          </h1>
          <p className="text-xs sm:text-sm text-[#526158] mt-1">
            {activeTab === 'calon'
              ? 'Tinjau berkas pendaftaran calon anggota, validasi e-KTP fisik sekretariat, dan penerimaan setoran Simpanan Pokok awal.'
              : 'Direktori resmi anggota aktif ber-Nomor Induk Anggota (NIA) dengan hak akses simpanan dan pembiayaan.'}
          </p>
        </div>

        <div className="flex items-center gap-2 shrink-0">
          <div className="text-xs font-semibold text-stone-500">
            {activeTab === 'calon'
              ? `${calonList.length} Calon Menunggu Verifikasi`
              : `${activeList.length} Anggota Terdaftar Aktif`}
          </div>
        </div>
      </div>

      {/* Tab 1: Calon Anggota (Verifikasi Offline & Bayar Simpanan Pokok) */}
      {activeTab === 'calon' && (
        <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs space-y-4">
          <div className="border-b border-[#F0F3EF] pb-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
            <div>
              <h2 className="text-base font-black text-[#17211C]">
                Antrean Verifikasi Fisik & Aktivasi Simpanan Pokok
              </h2>
              <p className="text-xs text-[#526158] mt-1">
                Alur SOP: Validasi identitas fisik (Sekretaris), lalu terima Simpanan Pokok (Bendahara). Anggota dapat memilih minimal 500rb untuk membuka hak pinjaman.
              </p>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              <span className="text-xs px-3 py-1 bg-amber-50 text-amber-800 rounded-xl border border-amber-200 font-bold">
                ⚡ Minimal 500rb = Buka Akses Pinjaman
              </span>
            </div>
          </div>

          {calonList.length === 0 ? (
            <EmptyState
              icon={<IconUserCheck size={28} />}
              title="Tidak Ada Calon Anggota dalam Antrean"
              description="Semua berkas calon pendaftar telah berhasil diverifikasi dan diaktifkan menjadi anggota penuh."
            />
          ) : (
            <div className="overflow-x-auto rounded-xl border border-[#DCE3DE]">
              <table className="w-full text-left text-sm border-collapse">
                <thead className="bg-[#F8FAF7] text-xs font-semibold text-[#7A857F] uppercase tracking-wider border-b border-[#DCE3DE]">
                  <tr>
                    <th className="py-2.5 px-3">Calon Anggota</th>
                    <th className="py-2.5 px-3">NIK & Dokumen</th>
                    <th className="py-2.5 px-3">No. Telepon</th>
                    <th className="py-2.5 px-3">Status Berkas</th>
                    <th className="py-2.5 px-3 text-right">Aksi</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F0F3EF]">
                  {calonList.map((calon) => (
                    <tr key={calon.id} className="hover:bg-[#F8FAF7]/80 transition-colors">
                      {/* Calon Anggota (Nama & Registrasi) */}
                      <td className="py-3 px-3 whitespace-nowrap">
                        <div className="flex items-center gap-2.5">
                          <div className="w-8 h-8 rounded-full bg-[#E8F7F1] text-[#075D20] font-bold text-xs flex items-center justify-center shrink-0">
                            {calon.fullName.charAt(0)}
                          </div>
                          <div>
                            <div className="font-bold text-xs sm:text-sm text-[#17211C] whitespace-nowrap">
                              {calon.fullName}
                            </div>
                            <span className="font-mono text-[11px] text-[#075D20] font-semibold">
                              {calon.memberNumber}
                            </span>
                          </div>
                        </div>
                      </td>

                      {/* NIK & Dokumen KTP */}
                      <td className="py-3 px-3 whitespace-nowrap">
                        <div className="font-mono text-xs font-medium text-[#17211C]">{calon.nik}</div>
                        {calon.ktpImage ? (
                          <button
                            type="button"
                            onClick={() => setPreviewKtpMember(calon)}
                            className="inline-flex items-center gap-1 text-[11px] text-[#075D20] font-semibold hover:underline mt-0.5 cursor-pointer"
                          >
                            <Eye size={12} />
                            <span>Lihat KTP</span>
                          </button>
                        ) : (
                          <span className="text-[10px] text-[#7A857F]">KTP Fisik</span>
                        )}
                      </td>

                      {/* No. Telepon */}
                      <td className="py-3 px-3 whitespace-nowrap">
                        <div className="text-xs font-medium text-[#17211C]">{calon.phone || '-'}</div>
                      </td>

                      {/* Status Berkas */}
                      <td className="py-3 px-3 whitespace-nowrap">
                        <Badge
                          variant={calon.status === 'PENDING_VERIFICATION' ? 'warning' : 'info'}
                          size="sm"
                        >
                          {calon.status === 'PENDING_VERIFICATION'
                            ? 'Menunggu Berkas'
                            : 'Menunggu Setoran SP'}
                        </Badge>
                      </td>

                      {/* Aksi (Single Line Rapi) */}
                      <td className="py-3 px-3 text-right whitespace-nowrap">
                        <div className="inline-flex items-center justify-end gap-1.5">
                          {calon.status === 'PENDING_VERIFICATION' ? (
                            canVerify ? (
                              <button
                                type="button"
                                onClick={() => verifyMemberPhysical(calon.id)}
                                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-[#09A46E] hover:bg-[#078559] text-white shadow-xs transition-all cursor-pointer select-none"
                              >
                                <IconCheck size={13} />
                                <span>Verifikasi Berkas</span>
                              </button>
                            ) : (
                              <span className="text-xs text-[#7A857F] bg-[#F0F3EF] px-2.5 py-1 rounded-md">
                                Menunggu Sekretaris
                              </span>
                            )
                          ) : calon.status === 'PAYMENT_PENDING' ? (
                            canReceiveCash ? (
                              <button
                                type="button"
                                onClick={() =>
                                  setPayModal({
                                    member: calon,
                                    nominal: 500_000,
                                    source: 'KAS_TUNAI',
                                  })
                                }
                                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-[#09A46E] hover:bg-[#078559] text-white shadow-xs transition-all cursor-pointer select-none"
                              >
                                <IconCheck size={13} />
                                <span>Terima Setoran SP</span>
                              </button>
                            ) : (
                              <span className="text-xs text-[#7A857F] bg-[#F0F3EF] px-2.5 py-1 rounded-md">
                                Menunggu Bendahara
                              </span>
                            )
                          ) : null}

                          <button
                            type="button"
                            onClick={() => setSelectedMember(calon)}
                            className="inline-flex items-center gap-1 px-2.5 py-1.5 text-xs font-semibold rounded-lg border border-[#DCE3DE] bg-white text-[#526158] hover:text-[#17211C] hover:bg-[#F8FAF7] hover:border-stone-400 transition-all shadow-2xs cursor-pointer select-none"
                            title="Lihat Detail Calon Anggota"
                          >
                            <Eye size={13} className="text-[#7A857F]" />
                            <span>Detail</span>
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      )}

      {/* Tab 2: Anggota Aktif */}
      {activeTab === 'aktif' && (
        <>
          {/* Member Growth & Statistics Analytics Card */}
          <div className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 mb-4 pb-4 border-b border-[#F0F3EF]">
              <div>
                <div className="flex items-center gap-2 mb-1">
                  <span className="w-2 h-2 rounded-full bg-[#075D20]" />
                  <span className="text-[11px] font-extrabold uppercase tracking-wider text-[#075D20]">
                    Monitoring Pertumbuhan Anggota
                  </span>
                </div>
                <h2 className="text-base font-bold text-[#17211C]">
                  Tren Akumulasi & Retensi Anggota Koperasi
                </h2>
                <p className="text-xs text-[#526158] mt-0.5">
                  Visualisasi laju pendaftaran anggota aktif ber-NIA per bulan tahun 2026
                </p>
              </div>

              <div className="flex items-center gap-2">
                <span className="px-3 py-1.5 rounded-full bg-[#E8F7F1] text-[#075D20] text-xs font-bold border border-[#09A46E]/20">
                  +23.7% YoY
                </span>
                <span className="px-3 py-1.5 rounded-full bg-[#F8FAF7] text-[#526158] text-xs font-semibold border border-[#DCE3DE]">
                  Target: 60 Anggota
                </span>
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-12 gap-5 items-end">
              {/* Left Key Metrics */}
              <div className="md:col-span-5 grid grid-cols-2 gap-3">
                <div className="bg-[#F8FAF7] p-3.5 rounded-xl border border-[#E4EDE8]">
                  <div className="text-[11px] text-[#526158] font-medium">Anggota Aktif</div>
                  <div className="text-xl font-extrabold text-[#17211C] tabular-nums mt-0.5">
                    {totalActive}
                  </div>
                  <div className="text-[10px] text-[#075D20] font-semibold mt-0.5">Ber-NIA Resmi</div>
                </div>
                <div className="bg-[#F8FAF7] p-3.5 rounded-xl border border-[#E4EDE8]">
                  <div className="text-[11px] text-[#526158] font-medium">Calon Anggota</div>
                  <div className="text-xl font-extrabold text-[#17211C] tabular-nums mt-0.5">
                    {calonList.length}
                  </div>
                  <div className="text-[10px] text-amber-700 font-semibold mt-0.5">Antrean Verifikasi</div>
                </div>
                <div className="bg-[#F8FAF7] p-3.5 rounded-xl border border-[#E4EDE8]">
                  <div className="text-[11px] text-[#526158] font-medium">Tertib Simpanan</div>
                  <div className="text-xl font-extrabold text-[#075D20] tabular-nums mt-0.5">
                    100%
                  </div>
                  <div className="text-[10px] text-[#526158] font-semibold mt-0.5">SP & SW Aktif</div>
                </div>
                <div className="bg-[#F8FAF7] p-3.5 rounded-xl border border-[#E4EDE8]">
                  <div className="text-[11px] text-[#526158] font-medium">Rata-rata Usia</div>
                  <div className="text-xl font-extrabold text-[#17211C] tabular-nums mt-0.5">
                    37 Thn
                  </div>
                  <div className="text-[10px] text-[#526158] font-semibold mt-0.5">Usia Produktif</div>
                </div>
              </div>

              {/* Right Consistent Pill Bar Chart */}
              <div className="md:col-span-7 flex items-end pt-4 min-h-[140px] pl-2">
                <div className="flex-1 relative h-[120px] flex items-end justify-around gap-2 pl-1">
                  {/* Dashed lines */}
                  <div className="absolute inset-0 flex flex-col justify-between pointer-events-none">
                    {[0, 1, 2, 3].map((l) => (
                      <div key={l} className="w-full border-b border-dashed border-[#E4EDE8]" />
                    ))}
                  </div>

                  {[
                    { label: 'APR', count: 30, pct: 60 },
                    { label: 'MEI', count: 34, pct: 68 },
                    { label: 'JUN', count: 38, pct: 76 },
                    { label: 'JUL', count: 42, pct: 84 },
                    { label: 'AGU', count: 45, pct: 90 },
                    { label: 'SEP', count: totalActive, pct: 95, isPeak: true, growth: `+${totalActive}` },
                    { label: 'OKT (Est)', count: totalActive + calonList.length, pct: 100, isEst: true, growth: `+${calonList.length}` },
                  ].map((m) => (
                    <div key={m.label} className="relative z-10 flex-1 flex flex-col items-center h-full justify-end group">
                      {m.isPeak && (
                        <div className="absolute -top-6 flex flex-col items-center">
                          <span className="px-2 py-0.5 rounded-full bg-[#075D20] text-white text-[9px] font-bold shadow-2xs whitespace-nowrap">
                            {m.growth}
                          </span>
                        </div>
                      )}
                      <div
                        style={{ height: `${m.pct}%` }}
                        className={`w-full max-w-[36px] rounded-full transition-all duration-300 relative overflow-hidden ${
                          m.isPeak
                            ? 'bg-[#075D20] shadow-xs'
                            : m.isEst
                            ? 'bg-[#E8F7F1] border-2 border-dashed border-[#075D20]'
                            : 'bg-[#075D20]/40 hover:bg-[#075D20]/70'
                        }`}
                        title={`${m.label}: ${m.count} Anggota`}
                      >
                        {m.isPeak && (
                          <div className="w-2.5 h-2.5 rounded-full bg-[#075D20] border-2 border-white mx-auto mt-1" />
                        )}
                      </div>
                      <span className={`text-[10px] font-bold mt-2 whitespace-nowrap ${m.isPeak ? 'text-[#075D20]' : 'text-[#7A857F]'}`}>
                        {m.label}
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>

          <div ref={activeTableTopRef} className="bg-white rounded-2xl p-5 sm:p-6 border border-[#DCE3DE] shadow-xs space-y-4">
          <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-3">
            <div className="flex items-center gap-2.5">
              <h2 className="text-base font-black text-[#17211C]">
                Daftar Anggota Aktif Koperasi
              </h2>
              <span className="px-2.5 py-0.5 rounded-full text-xs font-bold bg-[#E8F7F1] text-[#075D20] border border-[#09A46E]/30">
                {totalActive} Anggota
              </span>
            </div>

            <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2.5 flex-wrap">
              {/* Search Box */}
              <div className="relative">
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => handleSearchChange(e.target.value)}
                  placeholder="Cari nama, NIK, nomor anggota..."
                  className="w-full sm:w-64 pl-8 pr-7 py-1.5 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-[#F8FAF7]"
                />
                <span className="absolute left-2.5 top-1/2 -translate-y-1/2 text-[#7A857F]">
                  <IconSearch size={14} />
                </span>
                {searchQuery && (
                  <button
                    onClick={() => handleSearchChange('')}
                    className="absolute right-2.5 top-1/2 -translate-y-1/2 text-stone-400 hover:text-stone-600 cursor-pointer"
                  >
                    <X size={12} />
                  </button>
                )}
              </div>

              {/* View Mode Toggle: Pagination vs Load More */}
              <div className="flex items-center bg-[#F8FAF7] p-1 rounded-xl border border-[#DCE3DE] text-xs">
                <button
                  type="button"
                  onClick={() => setViewMode('paginate')}
                  className={`px-3 py-1.5 rounded-lg font-semibold transition-all cursor-pointer ${
                    viewMode === 'paginate'
                      ? 'bg-white text-[#075D20] shadow-xs'
                      : 'text-[#526158] hover:text-[#17211C]'
                  }`}
                  title="Mode navigasi per halaman"
                >
                  Paginasi Halaman
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setViewMode('load_more')
                    setVisibleCount(pageSize)
                  }}
                  className={`px-3 py-1.5 rounded-lg font-semibold transition-all cursor-pointer ${
                    viewMode === 'load_more'
                      ? 'bg-white text-[#075D20] shadow-xs'
                      : 'text-[#526158] hover:text-[#17211C]'
                  }`}
                  title="Tampilkan bertahap dengan tombol Muat Lebih Banyak"
                >
                  Muat Bertahap
                </button>
              </div>

              {/* Page Size Selector */}
              <div className="flex items-center gap-1.5 text-xs text-[#526158]">
                <span className="text-[11px] font-medium text-[#7A857F]">Baris:</span>
                <div className="inline-flex bg-[#F0F3EF] p-0.5 rounded-lg border border-[#DCE3DE]">
                  {([10, 15, 25, 50] as PageSizeOption[]).map((limit) => (
                    <button
                      key={limit}
                      type="button"
                      onClick={() => handlePageSizeChange(limit)}
                      className={`px-2 py-1 rounded-md text-xs font-semibold cursor-pointer transition-colors ${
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

          {/* Status Subtitle Text */}
          {totalActive > 0 && (
            <div className="flex flex-wrap items-center justify-between text-xs text-[#526158] pt-1 border-t border-[#F0F3EF] gap-2">
              <span>
                Menampilkan{' '}
                <strong className="text-[#17211C]">
                  {viewMode === 'paginate'
                    ? `${Math.min((currentPage - 1) * pageSize + 1, totalActive)} – ${Math.min(
                        currentPage * pageSize,
                        totalActive
                      )}`
                    : `1 – ${Math.min(visibleCount, totalActive)}`}
                </strong>{' '}
                dari <strong className="text-[#17211C]">{totalActive}</strong> anggota aktif
              </span>
              <span className="text-[11px] text-[#7A857F]">
                Mode: {viewMode === 'paginate' ? 'Paginasi Halaman' : 'Muat Bertahap'} (@{pageSize} baris)
              </span>
            </div>
          )}

          {filteredActiveList.length === 0 ? (
            <EmptyState
              icon={<IconMembers size={28} />}
              title="Tidak Ditemukan Anggota"
              description={
                searchQuery
                  ? 'Tidak ada anggota aktif yang cocok dengan kriteria pencarian.'
                  : 'Belum ada data anggota aktif.'
              }
            />
          ) : (
            <>
              <div className="overflow-x-auto rounded-2xl border border-stone-200/80">
                <table className="w-full text-left text-sm">
                  <thead className="bg-[#F8FAF7] text-xs font-bold text-stone-500 uppercase tracking-wider border-b border-stone-200">
                    <tr>
                      <th className="px-5 py-3.5">No. Anggota</th>
                      <th className="px-5 py-3.5">Nama Lengkap</th>
                      <th className="px-5 py-3.5">NIK</th>
                      <th className="px-5 py-3.5 min-w-[190px]">Status Simpanan Pokok</th>
                      <th className="px-5 py-3.5">Total Simpanan</th>
                      <th className="px-5 py-3.5">Tgl Aktif</th>
                      <th className="px-5 py-3.5 text-right min-w-[240px]">Aksi</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#F0F3EF]">
                    {displayedActiveList.map((m) => {
                      const sav = getMemberSavingsSummary(m.id)
                      const isPartial = m.simpananPokokStatus === 'PARTIAL_500K'
                      return (
                        <tr key={m.id} className="hover:bg-[#F8FAF7] transition-colors">
                          <td className="px-5 py-4 font-mono text-xs text-[#075D20] font-bold">
                            {m.memberNumber}
                            {m.isLegacyMember && (
                              <span className="ml-1.5 text-[10px] px-1.5 py-0.5 rounded bg-gray-100 text-gray-600 font-sans font-bold">
                                Lama
                              </span>
                            )}
                          </td>
                          <td className="px-5 py-4">
                            <div className="font-bold text-[#17211C]">{m.fullName}</div>
                            <div className="text-xs text-[#526158] mt-0.5">{m.phone}</div>
                          </td>
                          <td className="px-5 py-4 font-mono text-xs text-[#526158]">{m.nik}</td>
                          <td className="px-5 py-4 min-w-[190px]">
                            {isPartial ? (
                              <div>
                                <Badge variant="warning" size="sm">
                                  Parsial: Rp500.000 / Rp1 Jt
                                </Badge>
                                <div className="text-[10px] text-emerald-700 font-bold mt-1">
                                  ✓ Fitur Pinjaman Terbuka
                                </div>
                              </div>
                            ) : (
                              <Badge variant="success" size="sm">
                                Lunas (Rp1.000.000)
                              </Badge>
                            )}
                          </td>
                          <td className="px-5 py-4 font-bold text-[#17211C] tabular-nums">
                            Rp{sav.total.toLocaleString('id-ID')}
                          </td>
                          <td className="px-5 py-4 text-xs text-[#526158]">{m.activatedAt || m.registrationDate}</td>
                          <td className="px-5 py-4 text-right min-w-[240px]">
                            <div className="flex items-center justify-end gap-2">
                              {/* Tombol Pelunasan SP jika anggota baru bayar 500rb */}
                              {isPartial && canReceiveCash && (
                                <button
                                  type="button"
                                  onClick={() =>
                                    setPayModal({
                                      member: m,
                                      nominal: 500_000,
                                      isPelunasan: true,
                                      source: 'KAS_TUNAI',
                                    })
                                  }
                                  className="px-2.5 py-1 text-xs font-bold text-amber-900 border border-amber-300 bg-amber-50 hover:bg-amber-100 rounded-lg transition-all shadow-2xs whitespace-nowrap cursor-pointer"
                                >
                                  + Terima Pelunasan SP
                                </button>
                              )}

                              <Button
                                variant="ghost"
                                size="sm"
                                onClick={() => setSelectedMember(m)}
                                className="text-xs font-bold"
                              >
                                Lihat Profil
                              </Button>
                            </div>
                          </td>
                        </tr>
                      )
                    })}
                  </tbody>
                </table>
              </div>

              {/* ─── Navigation Controls (Dual-Mode: Pagination OR Load More) ─── */}
              {totalActive > 0 && (
                <div className="pt-2 border-t border-[#F0F3EF]">
                  {/* Mode 1: Paginasi Halaman Lengkap */}
                  {viewMode === 'paginate' ? (
                    <div className="flex flex-col sm:flex-row items-center justify-between gap-4 py-3">
                      {/* Halaman info & Jump Input */}
                      <div className="flex items-center gap-3 text-xs text-[#526158]">
                        <span>
                          Halaman <strong className="text-[#17211C]">{currentPage}</strong> dari{' '}
                          <strong className="text-[#17211C]">{totalPages}</strong>
                        </span>

                        {totalPages > 5 && (
                          <form onSubmit={handleJumpSubmit} className="flex items-center gap-1.5">
                            <span className="text-stone-400">|</span>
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

                      {/* Page Navigation Buttons */}
                      <div className="flex items-center gap-1">
                        {/* First Page */}
                        <button
                          onClick={() => handlePageChange(1)}
                          disabled={currentPage === 1}
                          className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                          title="Halaman Pertama"
                        >
                          <ChevronsLeft size={16} />
                        </button>

                        {/* Previous Page */}
                        <button
                          onClick={() => handlePageChange(currentPage - 1)}
                          disabled={currentPage === 1}
                          className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                          title="Halaman Sebelumnya"
                        >
                          <ChevronLeft size={16} />
                        </button>

                        {/* Numbered Page Buttons */}
                        <div className="flex items-center gap-1 px-1">
                          {pageNumbers.map((p, idx) => {
                            if (p === '...') {
                              return (
                                <span key={`ellipsis-${idx}`} className="px-2 text-stone-400 text-xs">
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
                                    ? 'bg-[#075D20] text-white shadow-xs font-bold'
                                    : 'bg-white border border-[#DCE3DE] text-[#526158] hover:bg-[#F8FAF7] hover:text-[#17211C]'
                                }`}
                              >
                                {pageNum}
                              </button>
                            )
                          })}
                        </div>

                        {/* Next Page */}
                        <button
                          onClick={() => handlePageChange(currentPage + 1)}
                          disabled={currentPage === totalPages}
                          className="p-1.5 rounded-lg border border-[#DCE3DE] text-stone-600 hover:bg-stone-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer transition-colors"
                          title="Halaman Berikutnya"
                        >
                          <ChevronRight size={16} />
                        </button>

                        {/* Last Page */}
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
                  ) : (
                    /* Mode 2: Muat Bertahap (Load More) */
                    <div className="flex flex-col items-center justify-center gap-3 py-4 text-center">
                      {/* Visual Progress Bar */}
                      <div className="w-full max-w-md space-y-1">
                        <div className="flex items-center justify-between text-xs text-[#526158]">
                          <span>Progres Anggota Ditampilkan</span>
                          <span className="font-semibold text-[#17211C]">
                            {Math.min(visibleCount, totalActive)} / {totalActive} anggota (
                            {Math.round((Math.min(visibleCount, totalActive) / totalActive) * 100)}%)
                          </span>
                        </div>
                        <div className="w-full h-1.5 bg-stone-100 rounded-full overflow-hidden">
                          <div
                            className="h-full bg-[#075D20] rounded-full transition-all duration-300"
                            style={{
                              width: `${(Math.min(visibleCount, totalActive) / totalActive) * 100}%`,
                            }}
                          />
                        </div>
                      </div>

                      {/* Load More Button */}
                      {visibleCount < totalActive ? (
                        <div className="flex flex-wrap items-center justify-center gap-2 pt-2">
                          <Button
                            variant="primary"
                            size="sm"
                            onClick={handleLoadMore}
                            className="flex items-center gap-2 px-5 py-2.5 font-semibold text-xs shadow-sm cursor-pointer"
                          >
                            <ChevronDown size={16} />
                            <span>
                              Lihat {Math.min(pageSize, totalActive - visibleCount)} Anggota Lainnya
                            </span>
                          </Button>

                          <Button
                            variant="outline"
                            size="sm"
                            onClick={() => setVisibleCount(totalActive)}
                            className="text-xs font-semibold px-4 py-2.5 cursor-pointer"
                          >
                            Tampilkan Semua Sekaligus ({totalActive})
                          </Button>
                        </div>
                      ) : (
                        <div className="pt-2 text-xs text-[#526158] flex items-center gap-2">
                          <span className="inline-block w-2 h-2 rounded-full bg-emerald-500" />
                          <span>Seluruh {totalActive} data anggota aktif telah dimuat lengkap.</span>
                        </div>
                      )}
                    </div>
                  )}
                </div>
              )}
            </>
          )}
        </div>
        </>
      )}

      {/* Modal Konfirmasi Penerimaan Kas Simpanan Pokok (Bendahara) */}
      <Modal
        isOpen={!!payModal}
        onClose={() => setPayModal(null)}
        title={payModal?.isPelunasan ? 'Penerimaan Pelunasan Simpanan Pokok' : 'Penerimaan Setoran Simpanan Pokok'}
        subtitle={payModal ? `${payModal.member.fullName} (${payModal.member.memberNumber})` : ''}
      >
        {payModal && (
          <div className="space-y-4 text-xs">
            <div className="p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-2">
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Calon / Anggota:</span>
                <span className="font-semibold text-[#17211C]">{payModal.member.fullName}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-[#7A857F]">Nomor Identitas (NIK):</span>
                <span className="font-mono text-[#17211C]">{payModal.member.nik}</span>
              </div>
              <div className="flex justify-between border-t border-[#E8ECE9] pt-2">
                <span className="text-[#7A857F] font-medium">Nominal Setoran Diterima:</span>
                <span className="font-bold text-base text-[#075D20]">
                  Rp{payModal.nominal.toLocaleString('id-ID')}
                </span>
              </div>
            </div>

            {/* Pilihan Nominal Simpanan Pokok (Khusus Anggota Baru / Belum Lunas) */}
            {!payModal.isPelunasan && (
              <div className="space-y-1.5">
                <label className="block font-semibold text-[#17211C]">Pilihan Nominal Setoran:</label>
                <div className="grid grid-cols-2 gap-2">
                  <button
                    type="button"
                    onClick={() => setPayModal({ ...payModal, nominal: 500_000 })}
                    className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                      payModal.nominal === 500_000
                        ? 'border-amber-400 bg-amber-50 text-amber-950 font-semibold ring-1 ring-amber-400'
                        : 'border-[#DCE3DE] bg-white text-[#526158] hover:bg-[#F8FAF7]'
                    }`}
                  >
                    <div className="text-xs font-bold text-amber-900">Rp500.000 (Minimal)</div>
                    <div className="text-[10px] text-amber-800">⚡ Langsung Buka Akses Pinjaman</div>
                  </button>
                  <button
                    type="button"
                    onClick={() => setPayModal({ ...payModal, nominal: 1_000_000 })}
                    className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                      payModal.nominal === 1_000_000
                        ? 'border-[#075D20] bg-[#F0F7F4] text-[#075D20] font-semibold ring-1 ring-[#075D20]'
                        : 'border-[#DCE3DE] bg-white text-[#526158] hover:bg-[#F8FAF7]'
                    }`}
                  >
                    <div className="text-xs font-bold text-[#075D20]">Rp1.000.000 (Penuh)</div>
                    <div className="text-[10px] text-[#526158]">✓ Lunas 100% Simpanan Pokok</div>
                  </button>
                </div>
              </div>
            )}

            {/* Penjelasan Status */}
            {payModal.nominal === 500_000 && !payModal.isPelunasan ? (
              <div className="p-3 bg-amber-50 border border-amber-200 rounded-xl text-amber-900 leading-relaxed">
                <strong>⚡ Kebijakan Khusus Mitra:</strong> Dengan setoran Rp500.000 (50%), status keanggotaan langsung <strong>AKTIF</strong> dan hak pengajuan pinjaman langsung <strong>TERBUKA</strong>. Sisa Rp500.000 dapat dilunasi kemudian.
              </div>
            ) : (
              <div className="p-3 bg-emerald-50 border border-emerald-200 rounded-xl text-emerald-900 leading-relaxed">
                <strong>✓ Simpanan Pokok Penuh:</strong> Setoran ini melunasi kewajiban Simpanan Pokok 100% (Rp1.000.000). Status keanggotaan aktif penuh.
              </div>
            )}

            {/* Pilihan Sumber Kas / Bank */}
            <div className="space-y-1.5">
              <label className="block font-semibold text-[#17211C]">Metode / Sumber Penerimaan:</label>
              <div className="grid grid-cols-2 gap-2">
                <button
                  type="button"
                  onClick={() => setPayModal({ ...payModal, source: 'KAS_TUNAI' })}
                  className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                    payModal.source === 'KAS_TUNAI'
                      ? 'border-[#075D20] bg-[#F0F7F4] text-[#075D20] font-semibold ring-1 ring-[#075D20]'
                      : 'border-[#DCE3DE] bg-white text-[#526158] hover:bg-[#F8FAF7]'
                  }`}
                >
                  <div className="text-xs">💵 Kas Tunai Kantor</div>
                  <div className="text-[10px] text-[#7A857F]">Diterima langsung di sekretariat</div>
                </button>
                <button
                  type="button"
                  onClick={() => setPayModal({ ...payModal, source: 'BANK' })}
                  className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                    payModal.source === 'BANK'
                      ? 'border-[#075D20] bg-[#F0F7F4] text-[#075D20] font-semibold ring-1 ring-[#075D20]'
                      : 'border-[#DCE3DE] bg-white text-[#526158] hover:bg-[#F8FAF7]'
                  }`}
                >
                  <div className="text-xs">🏦 Rekening Bank Koperasi</div>
                  <div className="text-[10px] text-[#7A857F]">Transfer / QRIS ke rekening mitra</div>
                </button>
              </div>
            </div>

            <div className="flex justify-end gap-2 pt-3 border-t border-[#F0F3EF]">
              <Button variant="secondary" size="sm" onClick={() => setPayModal(null)}>
                Batal
              </Button>
              <Button variant="primary" size="sm" onClick={handleConfirmPayment}>
                Konfirmasi Penerimaan Kas (Rp{payModal.nominal.toLocaleString('id-ID')})
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal Preview KTP */}
      <Modal
        isOpen={!!previewKtpMember}
        onClose={() => setPreviewKtpMember(null)}
        title="Dokumen KTP Calon Anggota"
        subtitle={previewKtpMember ? `${previewKtpMember.fullName} - NIK: ${previewKtpMember.nik}` : ''}
      >
        {previewKtpMember && (
          <div className="space-y-4 text-xs">
            <div className="rounded-xl overflow-hidden border border-[#DCE3DE] bg-black/5 flex items-center justify-center p-2">
              <img
                src={previewKtpMember.ktpImage || 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=600&fit=crop'}
                alt={`KTP ${previewKtpMember.fullName}`}
                className="max-h-72 object-contain rounded-lg shadow-xs"
              />
            </div>
            <div className="grid grid-cols-2 gap-2 p-3 bg-[#F8FAF7] rounded-xl text-[11px]">
              <div>
                <span className="text-[#7A857F]">Nama Lengkap:</span>
                <div className="font-semibold">{previewKtpMember.fullName}</div>
              </div>
              <div>
                <span className="text-[#7A857F]">NIK:</span>
                <div className="font-mono">{previewKtpMember.nik}</div>
              </div>
              <div>
                <span className="text-[#7A857F]">Jenis Kelamin:</span>
                <div>{previewKtpMember.gender || 'Laki-laki'}</div>
              </div>
              <div>
                <span className="text-[#7A857F]">Alamat:</span>
                <div className="truncate">{previewKtpMember.address}</div>
              </div>
            </div>
            <div className="flex justify-end pt-2">
              <Button variant="secondary" size="sm" onClick={() => setPreviewKtpMember(null)}>
                Tutup Preview
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal Input & Impor Anggota Lama (Sekretaris & Ketua) */}
      <Modal
        isOpen={isLegacyModalOpen}
        onClose={() => {
          setIsLegacyModalOpen(false)
          setExcelFile(null)
          setParseResult(null)
          setParseError(null)
        }}
        maxWidth="full"
        title="Pencatatan & Migrasi Anggota Lama"
        subtitle="Dukungan impor massal spreadsheet Excel (.xlsx / .csv) dan input manual satu per satu lengkap dengan pembukuan simpanan historis"
      >
        <div className="space-y-4 text-xs">
          {/* Tab Selector */}
          <div className="flex items-center gap-2 border-b border-[#E5EAE7] pb-3">
            <button
              type="button"
              onClick={() => setLegacyModalTab('excel')}
              className={`flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-bold transition-all cursor-pointer ${
                legacyModalTab === 'excel'
                  ? 'bg-[#075D20] text-white shadow-xs'
                  : 'bg-[#F4F7F5] text-[#526158] hover:bg-[#E8EFEA] hover:text-[#17211C]'
              }`}
            >
              <FileSpreadsheet size={16} />
              <span>Impor Massal Excel / Spreadsheet (.xlsx, .csv)</span>
            </button>
            <button
              type="button"
              onClick={() => setLegacyModalTab('manual')}
              className={`flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-bold transition-all cursor-pointer ${
                legacyModalTab === 'manual'
                  ? 'bg-[#075D20] text-white shadow-xs'
                  : 'bg-[#F4F7F5] text-[#526158] hover:bg-[#E8EFEA] hover:text-[#17211C]'
              }`}
            >
              <IconPlus size={14} />
              <span>Input Manual 1 Anggota</span>
            </button>
          </div>

          {/* TAB 1: IMPOR MASSAL EXCEL */}
          {legacyModalTab === 'excel' && (
            <div className="space-y-4">
              {/* Guidance & Download Template Banner */}
              <div className="flex flex-col md:flex-row md:items-center justify-between gap-3 bg-[#F0F7F4] border border-[#C5DDD2] rounded-2xl p-4">
                <div>
                  <h4 className="font-bold text-[#075D20] text-sm flex items-center gap-1.5">
                    <FileSpreadsheet size={18} />
                    <span>Format Lembar Kerja Impor Anggota Lama</span>
                  </h4>
                  <p className="text-[#3A5245] text-xs mt-0.5 leading-relaxed">
                    Unduh template resmi berikut untuk memastikan format kolom Nama, NIK, No. HP, dan riwayat
                    Simpanan Pokok & Wajib sesuai standar sistem.
                  </p>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <Button
                    variant="outline"
                    size="sm"
                    onClick={() => downloadMemberExcelTemplate('xlsx')}
                    className="flex items-center gap-1.5 border-[#075D20] text-[#075D20] bg-white hover:bg-[#E5F2EB] text-xs font-bold shadow-2xs"
                  >
                    <Download size={14} />
                    <span>Template Excel (.xlsx)</span>
                  </Button>
                  <Button
                    variant="secondary"
                    size="sm"
                    onClick={() => downloadMemberExcelTemplate('csv')}
                    className="flex items-center gap-1.5 text-xs font-bold"
                  >
                    <Download size={14} />
                    <span>Template CSV (.csv)</span>
                  </Button>
                </div>
              </div>

              {/* Dropzone File Upload */}
              {!excelFile ? (
                <div
                  onDragOver={handleDragOver}
                  onDragLeave={handleDragLeave}
                  onDrop={handleDrop}
                  className={`border-2 border-dashed rounded-2xl p-7 text-center transition-all cursor-pointer ${
                    isDragging
                      ? 'border-[#075D20] bg-[#EBF6F1]'
                      : 'border-[#CBD7CF] bg-[#F8FAF7] hover:border-[#075D20] hover:bg-[#F2F7F4]'
                  }`}
                  onClick={() => {
                    const inputEl = document.getElementById('excel-file-upload-input') as HTMLInputElement
                    if (inputEl) inputEl.click()
                  }}
                >
                  <input
                    id="excel-file-upload-input"
                    type="file"
                    accept=".xlsx, .xls, .csv"
                    className="hidden"
                    onChange={(e) => {
                      const file = e.target.files?.[0] || null
                      handleFileSelect(file)
                    }}
                  />
                  <div className="w-12 h-12 rounded-2xl bg-[#E2EFE8] text-[#075D20] flex items-center justify-center mx-auto mb-3 shadow-2xs">
                    <UploadCloud size={24} />
                  </div>
                  <p className="text-sm font-bold text-[#17211C]">
                    Tarik & Lepaskan File Excel / CSV di Sini
                  </p>
                  <p className="text-xs text-[#526158] mt-1">
                    atau <span className="text-[#075D20] underline font-semibold">klik untuk memilih file</span> dari komputer Anda (.xlsx, .xls, .csv)
                  </p>
                  <p className="text-[11px] text-[#7A857F] mt-2">
                    Mendukung ribuan baris anggota historis sekaligus dengan nominal Simpanan Pokok & Wajib.
                  </p>
                </div>
              ) : (
                <div className="flex items-center justify-between p-3.5 bg-white border border-[#DCE3DE] rounded-2xl shadow-2xs">
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-xl bg-emerald-50 text-emerald-700 flex items-center justify-center">
                      <FileSpreadsheet size={20} />
                    </div>
                    <div>
                      <div className="font-bold text-[#17211C] text-xs">{excelFile.name}</div>
                      <div className="text-[11px] text-[#526158] flex items-center gap-2 mt-0.5">
                        <span>{(excelFile.size / 1024).toFixed(1)} KB</span>
                        {parseResult && (
                          <>
                            <span>•</span>
                            <span className="font-semibold text-[#075D20]">
                              {parseResult.rows.length} Baris Terbaca
                            </span>
                          </>
                        )}
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <label
                      htmlFor="excel-file-upload-replace"
                      className="px-3 py-1.5 rounded-lg border border-[#DCE3DE] hover:bg-[#F8FAF7] text-xs font-semibold cursor-pointer transition-all"
                    >
                      Ganti Berkas
                    </label>
                    <input
                      id="excel-file-upload-replace"
                      type="file"
                      accept=".xlsx, .xls, .csv"
                      className="hidden"
                      onChange={(e) => {
                        const file = e.target.files?.[0] || null
                        handleFileSelect(file)
                      }}
                    />
                    <button
                      type="button"
                      onClick={() => {
                        setExcelFile(null)
                        setParseResult(null)
                        setParseError(null)
                      }}
                      className="p-1.5 rounded-lg text-rose-600 hover:bg-rose-50 transition-all cursor-pointer"
                      title="Hapus berkas"
                    >
                      <X size={16} />
                    </button>
                  </div>
                </div>
              )}

              {/* Parsing Progress State */}
              {isParsing && (
                <div className="p-5 rounded-2xl bg-white border border-[#DCE3DE] text-center space-y-2">
                  <RefreshCw size={24} className="animate-spin text-[#075D20] mx-auto" />
                  <p className="font-semibold text-xs text-[#17211C]">Membaca & Memvalidasi Lembar Kerja...</p>
                  <p className="text-[11px] text-[#7A857F]">Memeriksa integritas kolom, NIK 16 digit, dan nominal simpanan.</p>
                </div>
              )}

              {/* Parsing Error State */}
              {parseError && (
                <div className="p-4 rounded-2xl bg-rose-50 border border-rose-200 text-rose-800 flex items-start gap-3">
                  <AlertCircle size={18} className="shrink-0 mt-0.5 text-rose-600" />
                  <div className="space-y-1">
                    <p className="font-bold text-xs">Gagal Memproses File Spreadsheet</p>
                    <p className="text-[11px] leading-relaxed">{parseError}</p>
                    <p className="text-[11px] text-rose-700 font-medium">
                      Silakan unduh Template Excel (.xlsx) di atas untuk memastikan kesesuaian format kolom.
                    </p>
                  </div>
                </div>
              )}

              {/* Parsing Success & Live Preview */}
              {parseResult && (
                <div className="space-y-4">
                  {/* Summary Metric Cards */}
                  <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
                    <div className="p-3.5 bg-white border border-[#DCE3DE] rounded-2xl">
                      <div className="text-[11px] text-[#7A857F] flex items-center justify-between">
                        <span>Total Anggota</span>
                        <IconMembers size={14} className="text-[#075D20]" />
                      </div>
                      <div className="text-lg font-black text-[#17211C] mt-1">
                        {parseResult.rows.length} <span className="text-xs font-normal text-[#526158]">Orang</span>
                      </div>
                      <div className="flex items-center gap-1.5 mt-1 text-[10px]">
                        <span className="text-emerald-700 font-semibold">{parseResult.validCount} valid</span>
                        {parseResult.warningCount > 0 && (
                          <span className="text-amber-700 font-semibold">• {parseResult.warningCount} catatan</span>
                        )}
                        {parseResult.errorCount > 0 && (
                          <span className="text-rose-700 font-semibold">• {parseResult.errorCount} galat</span>
                        )}
                      </div>
                    </div>

                    <div className="p-3.5 bg-white border border-[#DCE3DE] rounded-2xl">
                      <div className="text-[11px] text-[#7A857F] flex items-center justify-between">
                        <span>Simpanan Pokok</span>
                        <Coins size={14} className="text-[#075D20]" />
                      </div>
                      <div className="text-lg font-black text-[#17211C] mt-1">
                        Rp {parseResult.totalSimpananPokok.toLocaleString('id-ID')}
                      </div>
                      <div className="text-[10px] text-emerald-700 font-medium mt-1">
                        Akses pinjaman otomatis aktif
                      </div>
                    </div>

                    <div className="p-3.5 bg-white border border-[#DCE3DE] rounded-2xl">
                      <div className="text-[11px] text-[#7A857F] flex items-center justify-between">
                        <span>Simpanan Wajib</span>
                        <Wallet size={14} className="text-[#075D20]" />
                      </div>
                      <div className="text-lg font-black text-[#17211C] mt-1">
                        Rp {parseResult.totalSimpananWajib.toLocaleString('id-ID')}
                      </div>
                      <div className="text-[10px] text-[#526158] font-medium mt-1">
                        Akumulasi iuran historis
                      </div>
                    </div>

                    <div className="p-3.5 bg-[#F0F7F4] border border-[#C5DDD2] rounded-2xl">
                      <div className="text-[11px] text-[#075D20] font-bold flex items-center justify-between">
                        <span>Total Seluruh Simpanan</span>
                        <Coins size={14} className="text-[#075D20]" />
                      </div>
                      <div className="text-lg font-black text-[#075D20] mt-1">
                        Rp {parseResult.totalAllSavings.toLocaleString('id-ID')}
                      </div>
                      <div className="text-[10px] text-[#3A5245] font-medium mt-1">
                        Masuk buku besar simpanan
                      </div>
                    </div>
                  </div>

                  {/* Filter & Search Toolbar */}
                  <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2.5 pt-1">
                    <div className="flex items-center gap-1.5 overflow-x-auto text-xs">
                      <button
                        type="button"
                        onClick={() => setPreviewFilter('ALL')}
                        className={`px-3 py-1.5 rounded-lg font-semibold transition-all cursor-pointer ${
                          previewFilter === 'ALL'
                            ? 'bg-[#17211C] text-white'
                            : 'bg-[#F4F7F5] text-[#526158] hover:bg-[#E8EFEA]'
                        }`}
                      >
                        Semua ({parseResult.rows.length})
                      </button>
                      <button
                        type="button"
                        onClick={() => setPreviewFilter('VALID')}
                        className={`px-3 py-1.5 rounded-lg font-semibold transition-all cursor-pointer ${
                          previewFilter === 'VALID'
                            ? 'bg-emerald-700 text-white'
                            : 'bg-emerald-50 text-emerald-800 hover:bg-emerald-100'
                        }`}
                      >
                        Valid ({parseResult.validCount})
                      </button>
                      {parseResult.warningCount > 0 && (
                        <button
                          type="button"
                          onClick={() => setPreviewFilter('WARNING')}
                          className={`px-3 py-1.5 rounded-lg font-semibold transition-all cursor-pointer ${
                            previewFilter === 'WARNING'
                              ? 'bg-amber-600 text-white'
                              : 'bg-amber-50 text-amber-800 hover:bg-amber-100'
                          }`}
                        >
                          Catatan ({parseResult.warningCount})
                        </button>
                      )}
                      {parseResult.errorCount > 0 && (
                        <button
                          type="button"
                          onClick={() => setPreviewFilter('ERROR')}
                          className={`px-3 py-1.5 rounded-lg font-semibold transition-all cursor-pointer ${
                            previewFilter === 'ERROR'
                              ? 'bg-rose-700 text-white'
                              : 'bg-rose-50 text-rose-800 hover:bg-rose-100'
                          }`}
                        >
                          Galat ({parseResult.errorCount})
                        </button>
                      )}
                    </div>

                    <div className="relative w-full sm:w-64">
                      <IconSearch size={14} className="absolute left-3 top-1/2 -translate-y-1/2 text-[#7A857F]" />
                      <input
                        type="text"
                        placeholder="Cari nama, NIK, atau no. HP..."
                        value={previewSearch}
                        onChange={(e) => setPreviewSearch(e.target.value)}
                        className="w-full pl-8 pr-3 py-1.5 rounded-xl border border-[#DCE3DE] text-xs focus:border-[#075D20] focus:outline-none bg-white"
                      />
                    </div>
                  </div>

                  {/* Live Preview Table */}
                  <div className="border border-[#DCE3DE] rounded-2xl overflow-hidden bg-white shadow-2xs">
                    <div className="max-h-64 overflow-y-auto">
                      <table className="w-full text-left border-collapse text-xs">
                        <thead className="bg-[#F8FAF7] border-b border-[#DCE3DE] text-[#526158] font-bold sticky top-0 z-10">
                          <tr>
                            <th className="py-2.5 px-3 w-10">No</th>
                            <th className="py-2.5 px-3">Status</th>
                            <th className="py-2.5 px-3">No. Anggota</th>
                            <th className="py-2.5 px-3">Nama Lengkap</th>
                            <th className="py-2.5 px-3">NIK</th>
                            <th className="py-2.5 px-3">No. HP</th>
                            <th className="py-2.5 px-3 text-right">Simp. Pokok</th>
                            <th className="py-2.5 px-3 text-right">Simp. Wajib</th>
                            <th className="py-2.5 px-3 text-right">Sukarela</th>
                            <th className="py-2.5 px-3">Metode</th>
                          </tr>
                        </thead>
                        <tbody className="divide-y divide-[#F0F3EF]">
                          {parseResult.rows
                            .filter((row) => {
                              if (previewFilter === 'VALID' && row.status !== 'valid') return false
                              if (previewFilter === 'WARNING' && row.status !== 'warning') return false
                              if (previewFilter === 'ERROR' && row.status !== 'error') return false
                              if (previewSearch.trim()) {
                                const q = previewSearch.toLowerCase()
                                return (
                                  row.namaLengkap.toLowerCase().includes(q) ||
                                  row.nik.includes(q) ||
                                  (row.noHp && row.noHp.includes(q)) ||
                                  (row.nomorAnggota && row.nomorAnggota.toLowerCase().includes(q))
                                )
                              }
                              return true
                            })
                            .map((row, idx) => (
                              <tr key={idx} className="hover:bg-[#F8FAF7] transition-colors">
                                <td className="py-2 px-3 text-[#7A857F] font-mono text-[11px]">{row.rowNumber}</td>
                                <td className="py-2 px-3 whitespace-nowrap">
                                  {row.status === 'valid' && (
                                    <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-100 text-emerald-800">
                                      <CheckCircle2 size={11} />
                                      <span>Siap</span>
                                    </span>
                                  )}
                                  {row.status === 'warning' && (
                                    <span
                                      className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-100 text-amber-800"
                                      title={row.validationNotes.join(', ')}
                                    >
                                      <AlertTriangle size={11} />
                                      <span>Catatan</span>
                                    </span>
                                  )}
                                  {row.status === 'error' && (
                                    <span
                                      className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-bold bg-rose-100 text-rose-800"
                                      title={row.validationNotes.join(', ')}
                                    >
                                      <AlertCircle size={11} />
                                      <span>Galat</span>
                                    </span>
                                  )}
                                </td>
                                <td className="py-2 px-3 font-mono text-[11px] text-[#526158]">
                                  {row.nomorAnggota || <span className="text-[#A3ADA6] italic">Otomatis</span>}
                                </td>
                                <td className="py-2 px-3 font-semibold text-[#17211C]">
                                  {row.namaLengkap || <span className="text-rose-500 italic">Nama kosong</span>}
                                  {row.validationNotes.length > 0 && row.status !== 'valid' && (
                                    <div className="text-[10px] text-amber-700 font-normal">
                                      {row.validationNotes.join(' • ')}
                                    </div>
                                  )}
                                </td>
                                <td className="py-2 px-3 font-mono text-[11px] text-[#17211C]">
                                  {row.nik || <span className="text-rose-500">NIK kosong</span>}
                                </td>
                                <td className="py-2 px-3 text-[#526158] text-[11px]">{row.noHp || '-'}</td>
                                <td className="py-2 px-3 text-right font-mono font-medium text-[#17211C]">
                                  Rp {row.simpananPokok.toLocaleString('id-ID')}
                                </td>
                                <td className="py-2 px-3 text-right font-mono font-medium text-[#17211C]">
                                  Rp {row.simpananWajib.toLocaleString('id-ID')}
                                </td>
                                <td className="py-2 px-3 text-right font-mono text-[#526158]">
                                  {row.simpananSukarela > 0 ? `Rp ${row.simpananSukarela.toLocaleString('id-ID')}` : '-'}
                                </td>
                                <td className="py-2 px-3 whitespace-nowrap">
                                  <span className="px-2 py-0.5 rounded bg-[#F0F3EF] text-[#526158] font-mono text-[10px] font-semibold">
                                    {row.metodePenyetoran === 'BANK' ? 'BANK' : 'TUNAI'}
                                  </span>
                                </td>
                              </tr>
                            ))}
                        </tbody>
                      </table>
                    </div>
                  </div>

                  {/* Cash Balance Sync Setting */}
                  <div className="p-3.5 bg-[#F8FAF7] border border-[#DCE3DE] rounded-2xl flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                    <label className="flex items-center gap-2.5 cursor-pointer">
                      <input
                        type="checkbox"
                        checked={syncCashSetting}
                        onChange={(e) => setSyncCashSetting(e.target.checked)}
                        className="w-4 h-4 rounded text-[#075D20] focus:ring-[#075D20] border-[#CBD7CF]"
                      />
                      <div>
                        <span className="font-bold text-xs text-[#17211C] block">
                          Sinkronisasikan Mutasi ke Buku Kas & Bank Koperasi
                        </span>
                        <span className="text-[11px] text-[#526158]">
                          Otomatis menambahkan penerimaan saldo simpanan ke Arus Kas & Neraca Keuangan
                        </span>
                      </div>
                    </label>

                    {syncCashSetting && (
                      <div className="flex items-center gap-2 shrink-0">
                        <span className="text-[11px] text-[#526158]">Sumber Penempatan:</span>
                        <select
                          value={cashSourceSetting}
                          onChange={(e) => setCashSourceSetting(e.target.value as any)}
                          className="px-3 py-1.5 rounded-xl border border-[#DCE3DE] bg-white text-xs font-semibold focus:border-[#075D20] focus:outline-none"
                        >
                          <option value="BANK">Rekening Bank Operasional (Transfer)</option>
                          <option value="KAS_TUNAI">Kas Fisik Tunai Brankas Kantor</option>
                        </select>
                      </div>
                    )}
                  </div>
                </div>
              )}

              {/* Action Buttons for Tab 1 */}
              <div className="flex justify-end gap-2 pt-3 border-t border-[#F0F3EF]">
                <Button
                  variant="secondary"
                  size="sm"
                  type="button"
                  onClick={() => {
                    setIsLegacyModalOpen(false)
                    setExcelFile(null)
                    setParseResult(null)
                  }}
                >
                  Batal
                </Button>
                <Button
                  variant="primary"
                  size="sm"
                  disabled={!parseResult || parseResult.rows.filter((r) => r.status !== 'error').length === 0}
                  onClick={handleExecuteExcelImport}
                  className="flex items-center gap-1.5"
                >
                  <IconCheck size={14} />
                  <span>
                    {parseResult
                      ? `Proses & Simpan ${parseResult.rows.filter((r) => r.status !== 'error').length} Data Anggota & Simpanan`
                      : 'Proses Impor Data'}
                  </span>
                </Button>
              </div>
            </div>
          )}

          {/* TAB 2: INPUT MANUAL 1 ANGGOTA */}
          {legacyModalTab === 'manual' && (
            <form onSubmit={handleSubmitLegacy} className="space-y-3.5">
              <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-3">
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Nama Lengkap *</label>
                  <input
                    type="text"
                    required
                    value={legacyForm.fullName}
                    onChange={(e) => setLegacyForm({ ...legacyForm, fullName: e.target.value })}
                    placeholder="Contoh: H. Ahmad Subardjo"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">NIK (16 Digit) *</label>
                  <input
                    type="text"
                    required
                    maxLength={16}
                    value={legacyForm.nik}
                    onChange={(e) => setLegacyForm({ ...legacyForm, nik: e.target.value.replace(/\D/g, '') })}
                    placeholder="321201xxxxxxxxxx"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none font-mono text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Nomor Anggota Lama (Opsional)</label>
                  <input
                    type="text"
                    value={legacyForm.memberNumber}
                    onChange={(e) => setLegacyForm({ ...legacyForm, memberNumber: e.target.value })}
                    placeholder="Contoh: AGT-HIST-089"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none font-mono text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Nomor HP / WhatsApp</label>
                  <input
                    type="text"
                    value={legacyForm.phone}
                    onChange={(e) => setLegacyForm({ ...legacyForm, phone: e.target.value })}
                    placeholder="0812xxxxxxxx"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Alamat Email (Opsional)</label>
                  <input
                    type="email"
                    value={legacyForm.email}
                    onChange={(e) => setLegacyForm({ ...legacyForm, email: e.target.value })}
                    placeholder="nama@email.com"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Jenis Kelamin</label>
                  <select
                    value={legacyForm.gender}
                    onChange={(e) => setLegacyForm({ ...legacyForm, gender: e.target.value as any })}
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-white text-xs"
                  >
                    <option value="Laki-laki">Laki-laki</option>
                    <option value="Perempuan">Perempuan</option>
                    <option value="Lainnya">Lainnya</option>
                  </select>
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Pekerjaan</label>
                  <input
                    type="text"
                    value={legacyForm.occupation}
                    onChange={(e) => setLegacyForm({ ...legacyForm, occupation: e.target.value })}
                    placeholder="Contoh: Pedagang / Petani / PMI Purna"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Tempat Lahir</label>
                  <input
                    type="text"
                    value={legacyForm.birthPlace}
                    onChange={(e) => setLegacyForm({ ...legacyForm, birthPlace: e.target.value })}
                    placeholder="Contoh: Indramayu"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
                <div>
                  <label className="block font-semibold text-[#17211C] mb-1">Tanggal Lahir</label>
                  <input
                    type="date"
                    value={legacyForm.birthDate}
                    onChange={(e) => setLegacyForm({ ...legacyForm, birthDate: e.target.value })}
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
                <div className="sm:col-span-2 md:col-span-3">
                  <label className="block font-semibold text-[#17211C] mb-1">Alamat Domisili</label>
                  <input
                    type="text"
                    value={legacyForm.address}
                    onChange={(e) => setLegacyForm({ ...legacyForm, address: e.target.value })}
                    placeholder="Alamat lengkap tempat tinggal (Desa, RT/RW, Kecamatan)"
                    className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                  />
                </div>
              </div>

              {/* Data Simpanan Anggota Lama */}
              <div className="p-4 bg-[#F8FAF7] border border-[#DCE3DE] rounded-2xl space-y-3">
                <h4 className="font-bold text-[#17211C] text-xs flex items-center gap-1.5">
                  <Coins size={14} className="text-[#075D20]" />
                  <span>Pencatatan Simpanan Awal Anggota</span>
                </h4>

                <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                  <div>
                    <label className="block font-semibold text-[#17211C] mb-1">Status Simpanan Pokok</label>
                    <select
                      value={legacyForm.simpananPokokPaidAmount}
                      onChange={(e) =>
                        setLegacyForm({ ...legacyForm, simpananPokokPaidAmount: Number(e.target.value) })
                      }
                      className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-white text-xs"
                    >
                      <option value={1000000}>Lunas Penuh (Rp 1.000.000)</option>
                      <option value={500000}>Parsial 50% (Rp 500.000) - Hak Pinjaman Aktif</option>
                    </select>
                  </div>
                  <div>
                    <label className="block font-semibold text-[#17211C] mb-1">Akumulasi Simpanan Wajib (Rp)</label>
                    <input
                      type="number"
                      step={50000}
                      min={0}
                      value={legacyForm.simpananWajibAmount}
                      onChange={(e) =>
                        setLegacyForm({ ...legacyForm, simpananWajibAmount: Number(e.target.value) })
                      }
                      placeholder="Contoh: 300000 (6 bulan)"
                      className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none font-mono text-xs"
                    />
                    <span className="text-[10px] text-[#7A857F] mt-0.5 block">Kelipatan Rp 50.000/bulan</span>
                  </div>
                  <div>
                    <label className="block font-semibold text-[#17211C] mb-1">Simpanan Sukarela (Opsional)</label>
                    <input
                      type="number"
                      min={0}
                      value={legacyForm.simpananSukarelaAmount}
                      onChange={(e) =>
                        setLegacyForm({ ...legacyForm, simpananSukarelaAmount: Number(e.target.value) })
                      }
                      placeholder="0"
                      className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none font-mono text-xs"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 pt-1 border-t border-[#E5EAE7]">
                  <div>
                    <label className="block font-semibold text-[#17211C] mb-1">Metode / Sumber Dana</label>
                    <select
                      value={legacyForm.source}
                      onChange={(e) => setLegacyForm({ ...legacyForm, source: e.target.value as any })}
                      className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none bg-white text-xs"
                    >
                      <option value="BANK">Transfer Rekening Bank Koperasi</option>
                      <option value="KAS_TUNAI">Penyetoran Kas Fisik Kantor (Tunai)</option>
                    </select>
                  </div>
                  <div>
                    <label className="block font-semibold text-[#17211C] mb-1">Tanggal Tercatat / Bergabung</label>
                    <input
                      type="date"
                      value={legacyForm.registrationDate}
                      onChange={(e) => setLegacyForm({ ...legacyForm, registrationDate: e.target.value })}
                      className="w-full px-3 py-2 rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none text-xs"
                    />
                  </div>
                </div>

                <div className="pt-2">
                  <label className="flex items-center gap-2 cursor-pointer">
                    <input
                      type="checkbox"
                      checked={legacyForm.syncCash}
                      onChange={(e) => setLegacyForm({ ...legacyForm, syncCash: e.target.checked })}
                      className="w-4 h-4 rounded text-[#075D20] focus:ring-[#075D20] border-[#CBD7CF]"
                    />
                    <span className="text-xs text-[#17211C] font-semibold">
                      Otomatis bukukan setoran simpanan ke Arus Kas Koperasi (Total: Rp{' '}
                      {(
                        Number(legacyForm.simpananPokokPaidAmount || 0) +
                        Number(legacyForm.simpananWajibAmount || 0) +
                        Number(legacyForm.simpananSukarelaAmount || 0)
                      ).toLocaleString('id-ID')}
                      )
                    </span>
                  </label>
                </div>
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-[#F0F3EF]">
                <Button
                  variant="secondary"
                  size="sm"
                  type="button"
                  onClick={() => setIsLegacyModalOpen(false)}
                >
                  Batal
                </Button>
                <Button variant="primary" size="sm" type="submit" className="flex items-center gap-1.5">
                  <IconCheck size={14} />
                  <span>Simpan Data Anggota Lama</span>
                </Button>
              </div>
            </form>
          )}
        </div>
      </Modal>

      {/* Modal Detail Profil Anggota */}
      <Modal
        isOpen={!!selectedMember}
        onClose={() => setSelectedMember(null)}
        title="Profil Keanggotaan"
        subtitle={selectedMember ? `${selectedMember.fullName} (${selectedMember.memberNumber})` : ''}
      >
        {selectedMember && (
          <div className="space-y-4 text-xs">
            <div className="grid grid-cols-2 gap-3 p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE]">
              <div>
                <span className="text-[#7A857F] block">Nama Lengkap</span>
                <span className="font-semibold text-sm text-[#17211C]">{selectedMember.fullName}</span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Nomor NIK</span>
                <span className="font-mono text-xs text-[#17211C]">{selectedMember.nik}</span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Jenis Kelamin</span>
                <span className="text-[#17211C]">{selectedMember.gender || 'Laki-laki'}</span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Pekerjaan</span>
                <span className="text-[#17211C]">{selectedMember.occupation}</span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Nomor Telepon</span>
                <span className="text-[#17211C]">{selectedMember.phone}</span>
              </div>
              <div>
                <span className="text-[#7A857F] block">Email</span>
                <span className="text-[#17211C]">{selectedMember.email}</span>
              </div>
              <div className="col-span-2">
                <span className="text-[#7A857F] block">Alamat Domisili</span>
                <span className="text-[#17211C]">{selectedMember.address}</span>
              </div>
            </div>

            {/* Arsip KTP jika ada */}
            {selectedMember.ktpImage && (
              <div className="p-3 bg-gray-50 border border-gray-200 rounded-xl">
                <div className="font-semibold text-[#17211C] mb-2 flex items-center justify-between">
                  <span>Lampiran Foto KTP:</span>
                  <button
                    type="button"
                    onClick={() => setPreviewKtpMember(selectedMember)}
                    className="text-xs text-[#075D20] underline hover:text-[#08523C] cursor-pointer"
                  >
                    Perbesar KTP
                  </button>
                </div>
                <img
                  src={selectedMember.ktpImage}
                  alt={`KTP ${selectedMember.fullName}`}
                  className="h-28 object-cover rounded-lg border border-[#DCE3DE]"
                />
              </div>
            )}

            <div className="p-4 rounded-xl border border-emerald-200 bg-emerald-50/50 space-y-1.5">
              <div className="font-bold text-emerald-900 flex items-center gap-1.5">
                <IconShield size={16} />
                Rekam Jejak Keanggotaan:
              </div>
              <div>Tanggal Pendaftaran: <strong>{selectedMember.registrationDate}</strong></div>
              <div>Diverifikasi Oleh: <strong>{selectedMember.verifiedBy || '-'}</strong> ({selectedMember.verifiedAt || '-'})</div>
              <div>Nomor Kuitansi SP: <strong className="font-mono">{selectedMember.simpananPokokReceiptNumber || '-'}</strong></div>
              <div>
                Status Simpanan Pokok:{' '}
                {selectedMember.simpananPokokStatus === 'PARTIAL_500K' ? (
                  <Badge variant="warning" size="sm">
                    Parsial (Rp500.000 / Rp1 Juta) - Hak Pinjaman Aktif
                  </Badge>
                ) : (
                  <Badge variant="success" size="sm">
                    Lunas Penuh (Rp1.000.000)
                  </Badge>
                )}
              </div>
              <div>Status Keanggotaan: <Badge variant="success" size="sm">AKTIF RESMI</Badge></div>
            </div>

            <div className="flex justify-end pt-2">
              <Button variant="secondary" size="sm" onClick={() => setSelectedMember(null)}>
                Tutup
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal Input Anggota Baru (Pengurus) */}
      <Modal
        isOpen={isNewMemberModalOpen}
        onClose={() => setIsNewMemberModalOpen(false)}
        maxWidth="2xl"
        title="Input Pendaftaran Calon Anggota Baru"
        subtitle="Form registrasi mandiri calon anggota oleh Sekretariat / Pengurus Koperasi"
      >
        <form onSubmit={handleRegisterNewMember} className="space-y-4 text-xs">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block font-bold text-stone-800 mb-1">Nama Lengkap Sesuai KTP: *</label>
              <input
                type="text"
                required
                value={newMemberForm.fullName}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, fullName: e.target.value })}
                placeholder="Contoh: Budi Santoso"
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none"
              />
            </div>
            <div>
              <label className="block font-bold text-stone-800 mb-1">Nomor Induk Kependudukan (NIK 16 Digit): *</label>
              <input
                type="text"
                required
                maxLength={16}
                value={newMemberForm.nik}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, nik: e.target.value.replace(/\D/g, '') })}
                placeholder="3212xxxxxxxxxxxx"
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none font-mono"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block font-bold text-stone-800 mb-1">Nomor WhatsApp / Telepon: *</label>
              <input
                type="text"
                required
                value={newMemberForm.phone}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, phone: e.target.value })}
                placeholder="08123456789"
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none font-mono"
              />
            </div>
            <div>
              <label className="block font-bold text-stone-800 mb-1">Email Akun (Opsional):</label>
              <input
                type="email"
                value={newMemberForm.email}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, email: e.target.value })}
                placeholder="anggota@email.com"
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div>
              <label className="block font-bold text-stone-800 mb-1">Jenis Kelamin:</label>
              <select
                value={newMemberForm.gender}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, gender: e.target.value as any })}
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none bg-white"
              >
                <option value="Laki-laki">Laki-laki</option>
                <option value="Perempuan">Perempuan</option>
              </select>
            </div>
            <div>
              <label className="block font-bold text-stone-800 mb-1">Tempat Lahir:</label>
              <input
                type="text"
                value={newMemberForm.birthPlace}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, birthPlace: e.target.value })}
                placeholder="Indramayu"
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none"
              />
            </div>
            <div>
              <label className="block font-bold text-stone-800 mb-1">Tanggal Lahir:</label>
              <input
                type="date"
                value={newMemberForm.birthDate}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, birthDate: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block font-bold text-stone-800 mb-1">Pekerjaan / Bidang Usaha:</label>
              <input
                type="text"
                value={newMemberForm.occupation}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, occupation: e.target.value })}
                placeholder="Pekerja Migran / Wiraswasta"
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none"
              />
            </div>
            <div>
              <label className="block font-bold text-stone-800 mb-1">Kata Sandi Awal Akun:</label>
              <input
                type="text"
                value={newMemberForm.initialPassword}
                onChange={(e) => setNewMemberForm({ ...newMemberForm, initialPassword: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none font-mono"
              />
            </div>
          </div>

          <div>
            <label className="block font-bold text-stone-800 mb-1">Alamat Domisili:</label>
            <textarea
              rows={2}
              value={newMemberForm.address}
              onChange={(e) => setNewMemberForm({ ...newMemberForm, address: e.target.value })}
              placeholder="Desa, Kecamatan, Kabupaten Indramayu"
              className="w-full px-3 py-2 rounded-xl border border-stone-200 focus:border-[#09A46E] focus:outline-none"
            />
          </div>

          <div className="p-3 bg-amber-50 rounded-xl border border-amber-200 text-amber-800 text-[11px] leading-relaxed">
            ℹ️ Calon anggota yang baru didaftarkan akan masuk ke <strong>Antrean Verifikasi</strong>. Sekretaris dapat memvalidasi berkas dan Bendahara menerima setoran Simpanan Pokok awal.
          </div>

          <div className="flex justify-end gap-2.5 pt-3 border-t border-stone-200">
            <button
              type="button"
              onClick={() => setIsNewMemberModalOpen(false)}
              className="px-4 py-2 rounded-xl bg-stone-100 hover:bg-stone-200 text-stone-700 font-bold transition-all cursor-pointer"
            >
              Batal
            </button>
            <button
              type="submit"
              disabled={isSubmittingNewMember}
              className="px-5 py-2 rounded-xl bg-[#09A46E] hover:bg-[#078559] text-white font-bold transition-all shadow-sm cursor-pointer disabled:opacity-50"
            >
              {isSubmittingNewMember ? 'Mendaftarkan...' : 'Daftarkan Anggota'}
            </button>
          </div>
        </form>
      </Modal>
    </div>
  )
}
