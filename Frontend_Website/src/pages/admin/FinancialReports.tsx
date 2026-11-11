import React, { useState, useRef, useEffect } from 'react'
import * as XLSX from 'xlsx'
import { useApp } from '../../context/AppContext'
import { Badge } from '../../components/ui/Badge'
import {
  Download,
  ChevronDown,
  Printer,
  FileSpreadsheet,
  FileText,
  CheckCircle2,
  Calendar,
  Layers,
  Building2,
  ShieldCheck,
  TrendingUp,
  Receipt,
  Scale,
} from 'lucide-react'
import { COOPERATIVE_INFO } from '../../constants/rules'

export const FinancialReports: React.FC = () => {
  const { members, loans, savings, getCooperativeFinancialOverview, officers, showToast } = useApp()
  const [selectedReport, setSelectedReport] = useState<'NERACA' | 'PHU' | 'PINJAMAN' | 'SIMPANAN'>('NERACA')
  const [isExportOpen, setIsExportOpen] = useState(false)
  const exportDropdownRef = useRef<HTMLDivElement>(null)

  // Sinkronisasi dengan Sidebar Kiri (Sub-Fitur AdminLayout)
  React.useEffect(() => {
    const handleSubFeature = (e: Event) => {
      const custom = e as CustomEvent<{ module: string; subId: string }>
      if (custom.detail?.module !== 'reports') return
      const { subId } = custom.detail
      if (['NERACA', 'PHU', 'PINJAMAN', 'SIMPANAN'].includes(subId)) {
        setSelectedReport(subId as any)
        window.scrollTo({ top: 0, behavior: 'smooth' })
      } else if (subId === 'print_pdf') {
        window.print()
      }
    }
    window.addEventListener('admin-subfeature', handleSubFeature)
    return () => window.removeEventListener('admin-subfeature', handleSubFeature)
  }, [])

  // Two-way sync: Update status active sub-feature di sidebar saat jenis laporan berubah
  React.useEffect(() => {
    window.dispatchEvent(
      new CustomEvent('admin-subfeature-sync', {
        detail: { module: 'reports', subId: selectedReport },
      })
    )
  }, [selectedReport])

  const overview = getCooperativeFinancialOverview()
  const activeMembers = members.filter((m) => m.status === 'ACTIVE')
  const totalSimpananPokok = savings.filter(s => s.type === 'POKOK').reduce((a, b) => a + b.amount, 0)
  const totalSimpananWajib = savings.filter(s => s.type === 'WAJIB').reduce((a, b) => a + b.amount, 0)

  // Totals for loans
  const totalLoanPrincipal = loans.reduce((acc, l) => acc + (l.principalAmount || 0), 0)
  const totalLoanAdminFees = loans.reduce((acc, l) => acc + (l.totalAdminFees || 0), 0)
  const totalLoanRemaining = loans.reduce((acc, l) => acc + (l.remainingBalance || 0), 0)

  // Officers lookup with graceful fallbacks
  const ketuaOfficer = officers.find(o => o.role === 'ketua')?.fullName || 'Drs. H. Bambang Soedirman, M.M.'
  const sekretarisOfficer = officers.find(o => o.role === 'sekretaris')?.fullName || 'Ahmad Fauzi, S.Kom.'
  const bendaharaOfficer = officers.find(o => o.role === 'bendahara')?.fullName || 'Hj. Nurul Hidayati, S.E.'
  const pengawasOfficer = officers.find(o => o.role === 'pengawas')?.fullName || 'Prof. Ir. Suyanto, Ph.D.'

  // Close dropdown on outside click
  useEffect(() => {
    const handleOutsideClick = (event: MouseEvent) => {
      if (exportDropdownRef.current && !exportDropdownRef.current.contains(event.target as Node)) {
        setIsExportOpen(false)
      }
    }
    const handleEscape = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        setIsExportOpen(false)
      }
    }
    document.addEventListener('mousedown', handleOutsideClick)
    document.addEventListener('keydown', handleEscape)
    return () => {
      document.removeEventListener('mousedown', handleOutsideClick)
      document.removeEventListener('keydown', handleEscape)
    }
  }, [])

  // Print handler
  const handlePrint = () => {
    setIsExportOpen(false)
    window.print()
  }

  // Format date helper for filename
  const getFileDateSlug = () => {
    const now = new Date()
    const y = now.getFullYear()
    const m = String(now.getMonth() + 1).padStart(2, '0')
    const d = String(now.getDate()).padStart(2, '0')
    return `${y}${m}${d}`
  }

  // Excel Export Handler using SheetJS (XLSX)
  const handleExportExcel = () => {
    setIsExportOpen(false)
    try {
      const wb = XLSX.utils.book_new()
      const nowStr = new Date().toLocaleDateString('id-ID', {
        day: 'numeric',
        month: 'long',
        year: 'numeric',
      })

      if (selectedReport === 'NERACA') {
        const dataAOA: (string | number)[][] = [
          [COOPERATIVE_INFO.NAME.toUpperCase()],
          [`BADAN HUKUM: ${COOPERATIVE_INFO.LEGAL_NUMBER}`],
          [COOPERATIVE_INFO.ADDRESS],
          [''],
          ['LAPORAN POSISI KEUANGAN (NERACA)'],
          ['PER 30 SEPTEMBER 2026'],
          [`Tanggal Unduh: ${nowStr} | Standar Akuntansi: SAK ETAP Koperasi`],
          [''],
          ['ASET', '30-Sep-26 (RP)', '2025 (RP)', '', 'LIABILITAS DAN EKUITAS', '30-Sep-26 (RP)', '2025 (RP)'],
          ['ASET LANCAR', '', '', '', 'LIABILITAS JK PENDEK', '', ''],
          ['Kas', 5500000, 5500000, '', 'Simpanan Sukarela', '-', '-'],
          ['Bank', 21066000, 17255000, '', 'Dana Pendidikan', '-', '-'],
          ['Piutang Anggota', '-', '-', '', 'Dana Sosial', '-', '-'],
          ['Persediaan Barang', '-', '-', '', 'Hutang Pajak', '-', '-'],
          ['Biaya Bayar Dimuka', '-', '-', '', 'Biaya yg Masih Harus Dibayar', '-', '-'],
          ['Jumlah Aset Lancar', 26566000, 22755000, '', 'Jumlah Liabilitas', '-', '-'],
          ['', '', '', '', '', '', ''],
          ['ASET TETAP', '', '', '', 'EKUITAS', '', ''],
          ['Inventaris Kantor', '-', '-', '', 'Simpanan Pokok', 20490000, 18340000],
          ['Akm. Peny. AT', '-', '-', '', 'Simpanan Wajib', 4695000, 4415000],
          ['Jumlah Aset Tetap', '-', '-', '', 'Cadangan Umum', '-', '-'],
          ['', '', '', '', 'Donasi / Hibah', 754000, '-'],
          ['', '', '', '', 'SHU', 627000, '-'],
          ['', '', '', '', 'Jumlah Ekuitas', 26566000, 22755000],
          ['', '', '', '', '', '', ''],
          ['TOTAL ASET', 26566000, 22755000, '', 'TOTAL LIABILITAS & EKUITAS', 26566000, 22755000],
          [''],
          ['Indramayu, 30 September 2026'],
          ['PENGURUS KOPERASI KONSUMEN DESA PEDULI BURUH MIGRAN INDRAMAYU'],
          [`Ketua: ${ketuaOfficer}`, '', '', '', `Bendahara: ${bendaharaOfficer}`, '', `Sekretaris: ${sekretarisOfficer}`],
        ]

        const ws = XLSX.utils.aoa_to_sheet(dataAOA)
        ws['!cols'] = [
          { wch: 28 },
          { wch: 18 },
          { wch: 18 },
          { wch: 4 },
          { wch: 30 },
          { wch: 18 },
          { wch: 18 },
        ]
        XLSX.utils.book_append_sheet(wb, ws, 'Neraca Keuangan')
        XLSX.writeFile(wb, `Laporan_Neraca_Keuangan_${getFileDateSlug()}.xlsx`)
      } else if (selectedReport === 'PHU') {
        const dataAOA: (string | number)[][] = [
          [COOPERATIVE_INFO.NAME.toUpperCase()],
          [`BADAN HUKUM: ${COOPERATIVE_INFO.LEGAL_NUMBER}`],
          [COOPERATIVE_INFO.ADDRESS],
          [''],
          ['LAPORAN PERHITUNGAN HASIL USAHA (PHU)'],
          ['PER 30 SEPTEMBER 2026'],
          [`Tanggal Unduh: ${nowStr} | Standar Akuntansi: SAK ETAP Koperasi`],
          [''],
          ['NO', 'URAIAN / POS KEUANGAN', 'JUMLAH (RP)', 'KETERANGAN'],
          ['I', 'PARTISIPASI BRUTO ANGGOTA', '', ''],
          ['1', 'Pendapatan Unit Usaha Perdagangan', '', ''],
          ['', '  - Penjualan', '-', 'Nihil'],
          ['', '  - Persediaan Awal', '-', 'Nihil'],
          ['', '  - Pembelian', '-', 'Nihil'],
          ['', '  - Barang Siap Dijual', '-', 'Nihil'],
          ['', '  - Persediaan Akhir', '-', 'Nihil'],
          ['', '  - Harga Pokok Pembelian (HPP)', '-', 'Nihil'],
          ['', '  - Pendapatan Penjualan', '-', 'Nihil'],
          ['2', 'Pendapatan Jasa Simpan Pinjam', 735000, 'Jasa Simpan Pinjam s/d 30 September 2026'],
          ['', 'PARTISIPASI NETO ANGGOTA (A - B)', 735000, 'Total Penerimaan Bersih'],
          [''],
          ['II', 'BEBAN OPERASIONAL', '', ''],
          ['A', 'Beban Usaha', '', ''],
          ['', '  - Biaya Admin Bank', '-', 'Nihil'],
          ['', '  - Biaya Transport', '-', 'Nihil'],
          ['', '  - Biaya ATK', 58000, 'Pengadaan ATK & Formulir'],
          ['', '  - Biaya Honor Karyawan', '-', 'Nihil'],
          ['', '  - Biaya Konsumsi', 50000, 'Konsumsi Rapat Koordinasi'],
          ['', '  - Beban Rapat', '-', 'Nihil'],
          ['', '  - Biaya Sewa', '-', 'Nihil'],
          ['', '  - Beban Penyusutan Peralatan', '-', 'Nihil'],
          ['', 'Jumlah Beban Usaha', 108000, 'Total Pengeluaran Usaha'],
          ['', 'SHU Sebelum Pajak', 627000, 'Partisipasi Neto - Beban Usaha'],
          ['B', 'Pajak Penghasilan', '-', 'Nihil'],
          ['', 'SHU SETELAH PAJAK', 627000, 'Sisa Hasil Usaha Bersih Tahun Berjalan'],
          [''],
          ['Indramayu, 30 September 2026'],
          ['PENGURUS KOPERASI KONSUMEN DESA PEDULI BURUH MIGRAN INDRAMAYU'],
          [`Ketua: ${ketuaOfficer}`, `Bendahara: ${bendaharaOfficer}`, `Sekretaris: ${sekretarisOfficer}`],
        ]

        const ws = XLSX.utils.aoa_to_sheet(dataAOA)
        ws['!cols'] = [
          { wch: 6 },
          { wch: 44 },
          { wch: 20 },
          { wch: 38 },
        ]
        XLSX.utils.book_append_sheet(wb, ws, 'Laporan PHU')
        XLSX.writeFile(wb, `Laporan_PHU_Hasil_Usaha_${getFileDateSlug()}.xlsx`)
      } else if (selectedReport === 'PINJAMAN') {
        const dataAOA: (string | number)[][] = [
          [COOPERATIVE_INFO.NAME.toUpperCase()],
          [`BADAN HUKUM: ${COOPERATIVE_INFO.LEGAL_NUMBER}`],
          ['REKAPITULASI PORTOFOLIO PINJAMAN & SISA PIUTANG ANGGOTA'],
          [`Periode: Tahun Buku 2026 | Tanggal Unduh: ${nowStr}`],
          [''],
          [
            'NO',
            'NO. PINJAMAN',
            'NAMA ANGGOTA',
            'POKOK PINJAMAN (RP)',
            'TENOR (BULAN)',
            'BIAYA ADMIN (RP)',
            'SISA PIUTANG (RP)',
            'STATUS PINJAMAN',
          ],
        ]

        loans.forEach((l, idx) => {
          dataAOA.push([
            idx + 1,
            l.loanNumber,
            l.memberName,
            l.principalAmount,
            `${l.tenorMonths} Bulan`,
            l.totalAdminFees,
            l.remainingBalance,
            l.status,
          ])
        })

        // Grand Total row
        dataAOA.push([
          '',
          '',
          'TOTAL KESELURUHAN',
          totalLoanPrincipal,
          '',
          totalLoanAdminFees,
          totalLoanRemaining,
          `${loans.length} Pinjaman`,
        ])

        const ws = XLSX.utils.aoa_to_sheet(dataAOA)
        ws['!cols'] = [
          { wch: 6 },
          { wch: 18 },
          { wch: 30 },
          { wch: 22 },
          { wch: 16 },
          { wch: 18 },
          { wch: 22 },
          { wch: 18 },
        ]
        XLSX.utils.book_append_sheet(wb, ws, 'Rekap Pinjaman')
        XLSX.writeFile(wb, `Laporan_Rekap_Pinjaman_${getFileDateSlug()}.xlsx`)
      } else if (selectedReport === 'SIMPANAN') {
        const dataAOA: (string | number)[][] = [
          [COOPERATIVE_INFO.NAME.toUpperCase()],
          [`BADAN HUKUM: ${COOPERATIVE_INFO.LEGAL_NUMBER}`],
          ['REKAPITULASI TABUNGAN SIMPANAN ANGGOTA AKTIF'],
          [`Periode: Tahun Buku 2026 | Tanggal Unduh: ${nowStr}`],
          [''],
          [
            'NO',
            'NO. ANGGOTA',
            'NAMA LENGKAP ANGGOTA',
            'NOMOR INDUK KEPENDUDUKAN (NIK)',
            'SIMPANAN POKOK (RP)',
            'SIMPANAN WAJIB (RP)',
            'TOTAL TABUNGAN (RP)',
          ],
        ]

        let sumPokok = 0
        let sumWajib = 0

        activeMembers.forEach((m, idx) => {
          const memberSavings = savings.filter((s) => s.memberId === m.id)
          const pokok = memberSavings.filter((s) => s.type === 'POKOK').reduce((a, b) => a + b.amount, 0)
          const wajib = memberSavings.filter((s) => s.type === 'WAJIB').reduce((a, b) => a + b.amount, 0)
          const total = pokok + wajib
          sumPokok += pokok
          sumWajib += wajib

          dataAOA.push([
            idx + 1,
            m.memberNumber,
            m.fullName,
            `'${m.nik}`, // Escape NIK as string in Excel
            pokok,
            wajib,
            total,
          ])
        })

        // Grand Total row
        dataAOA.push([
          '',
          '',
          'TOTAL SIMPANAN ANGGOTA',
          `${activeMembers.length} Anggota Aktif`,
          sumPokok,
          sumWajib,
          sumPokok + sumWajib,
        ])

        const ws = XLSX.utils.aoa_to_sheet(dataAOA)
        ws['!cols'] = [
          { wch: 6 },
          { wch: 18 },
          { wch: 32 },
          { wch: 24 },
          { wch: 22 },
          { wch: 22 },
          { wch: 24 },
        ]
        XLSX.utils.book_append_sheet(wb, ws, 'Rekap Simpanan')
        XLSX.writeFile(wb, `Laporan_Rekap_Simpanan_${getFileDateSlug()}.xlsx`)
      }

      showToast?.('Berhasil mengekspor data laporan keuangan ke Excel (.xlsx)', 'success')
    } catch (err) {
      console.error('Gagal mengekspor data ke Excel:', err)
      alert('Terjadi kesalahan saat memproses file Excel.')
    }
  }

  // Report labels
  const reportTitles = {
    NERACA: {
      title: 'Laporan Posisi Keuangan (Neraca)',
      code: 'DOK/KEU-RAT/2026/NRC',
      badge: 'Neraca Posisi Keuangan',
    },
    PHU: {
      title: 'Laporan Perhitungan Hasil Usaha (PHU)',
      code: 'DOK/KEU-RAT/2026/PHU',
      badge: 'Perhitungan Hasil Usaha (PHU)',
    },
    PINJAMAN: {
      title: 'Rekapitulasi Portofolio Pinjaman Anggota',
      code: 'DOK/KEU-RAT/2026/PJM',
      badge: 'Portofolio Piutang Pinjaman',
    },
    SIMPANAN: {
      title: 'Rekapitulasi Tabungan Anggota Aktif',
      code: 'DOK/KEU-RAT/2026/SMP',
      badge: 'Simpanan Pokok & Wajib',
    },
  }

  const currentReportMeta = reportTitles[selectedReport]

  return (
    <div className="space-y-5 w-full">
      {/* ─── 1. Header Web Controls (Hidden in Print) ─── */}
      <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4 bg-white p-5 sm:p-6 rounded-2xl border border-[#DCE3DE] shadow-xs print:hidden">
        <div>
          <h1 className="text-xl sm:text-2xl font-bold text-[#17211C] tracking-tight">
            Laporan Keuangan & Akuntabilitas RAT
          </h1>
          <p className="text-xs sm:text-sm text-[#526158] mt-1">
            Publikasi posisi keuangan, saldo kas, piutang pinjaman, dan rekonsiliasi simpanan resmi pengurus.
          </p>
        </div>

        <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2.5">
          {/* Export Dropdown (PDF & Excel) */}
          <div className="relative" ref={exportDropdownRef}>
            <button
              type="button"
              id="btn-export-dropdown"
              onClick={() => setIsExportOpen(!isExportOpen)}
              className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-[#075D20] hover:bg-[#054919] text-white text-xs sm:text-sm font-bold shadow-xs transition-all cursor-pointer select-none active:scale-[0.98]"
              aria-expanded={isExportOpen}
              aria-haspopup="true"
            >
              <Download size={16} />
              <span>Cetak & Ekspor</span>
              <ChevronDown
                size={14}
                className={`transition-transform duration-200 ${isExportOpen ? 'rotate-180' : ''}`}
              />
            </button>

            {/* Dropdown Menu Modal/Card */}
            {isExportOpen && (
              <div className="absolute right-0 mt-2 w-72 sm:w-80 bg-white rounded-2xl shadow-xl border border-stone-200 py-2 z-50 animate-in fade-in slide-in-from-top-2 duration-150">
                <div className="px-4 py-2 border-b border-stone-100">
                  <div className="text-[11px] font-mono uppercase tracking-wider text-stone-400 font-semibold">
                    Pilih Format Dokumen
                  </div>
                  <div className="text-xs text-stone-700 font-medium">
                    {currentReportMeta.badge}
                  </div>
                </div>

                <div className="p-1.5 space-y-1">
                  {/* Option 1: PDF Print */}
                  <button
                    type="button"
                    onClick={handlePrint}
                    className="w-full flex items-start gap-3 p-2.5 rounded-xl hover:bg-stone-50 text-left transition-colors cursor-pointer group"
                  >
                    <div className="w-9 h-9 rounded-xl bg-emerald-50 text-[#075D20] flex items-center justify-center shrink-0 border border-emerald-100 group-hover:bg-[#075D20] group-hover:text-white transition-colors">
                      <Printer size={18} />
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="text-xs font-bold text-stone-900 group-hover:text-[#075D20] flex items-center justify-between">
                        <span>Cetak / Ekspor PDF</span>
                        <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-stone-100 text-stone-600">.PDF</span>
                      </div>
                      <div className="text-[11px] text-stone-500 leading-snug mt-0.5">
                        Format cetak resmi A4, kop surat resmi koperasi & lembar tanda tangan RAT.
                      </div>
                    </div>
                  </button>

                  {/* Option 2: Excel Spreadsheet */}
                  <button
                    type="button"
                    onClick={handleExportExcel}
                    className="w-full flex items-start gap-3 p-2.5 rounded-xl hover:bg-stone-50 text-left transition-colors cursor-pointer group"
                  >
                    <div className="w-9 h-9 rounded-xl bg-emerald-50 text-emerald-700 flex items-center justify-center shrink-0 border border-emerald-100 group-hover:bg-emerald-600 group-hover:text-white transition-colors">
                      <FileSpreadsheet size={18} />
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="text-xs font-bold text-stone-900 group-hover:text-emerald-700 flex items-center justify-between">
                        <span>Ekspor ke Excel (.xlsx)</span>
                        <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-emerald-50 text-emerald-700 font-semibold">.XLSX</span>
                      </div>
                      <div className="text-[11px] text-stone-500 leading-snug mt-0.5">
                        Format tabular spreadsheet lengkap dengan kalkulasi jumlah & auto-width kolom.
                      </div>
                    </div>
                  </button>
                </div>

                <div className="px-4 py-2 border-t border-stone-100 bg-stone-50/70 rounded-b-xl text-[10px] text-stone-500 flex items-center gap-1.5">
                  <ShieldCheck size={13} className="text-emerald-600 shrink-0" />
                  <span>Data terverifikasi sesuai pembukuan SAK ETAP Koperasi</span>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>

      {/* ─── 2. Report Document Sheet (Printed & Web Display) ─── */}
      <div className="print-document-sheet bg-white rounded-2xl p-6 sm:p-10 border border-[#DCE3DE] shadow-xs space-y-6 print:border-none print:p-0 print:m-0 print:shadow-none">
        
        {/* ─── KOP SURAT RESMI KOPERASI (INDONESIAN OFFICIAL LETTERHEAD) ─── */}
        <div className="border-b-[3px] border-b-black pb-3 relative">
          <div className="flex items-center gap-4 sm:gap-6">
            <img
              src="/assets/logo.png"
              alt="Logo Resmi Koperasi"
              className="w-16 h-16 sm:w-20 sm:h-20 object-contain shrink-0"
            />
            <div className="flex-1 text-center pr-4 sm:pr-8">
              <h2 className="text-sm sm:text-lg font-black text-black uppercase tracking-tight leading-tight">
                {COOPERATIVE_INFO.NAME}
              </h2>
              <div className="text-[11px] sm:text-xs font-bold text-stone-800 uppercase mt-0.5 tracking-wide">
                BADAN HUKUM: AHU-0001234.AH.01.26.TAHUN 2024 • AKTA NOTARIS NO. 29
              </div>
              <div className="text-[10px] sm:text-[11px] text-stone-700 mt-1 leading-tight">
                Kantor Pengurus: {COOPERATIVE_INFO.ADDRESS}
              </div>
              <div className="text-[9px] sm:text-[10px] text-stone-600 mt-0.5 flex items-center justify-center gap-2 sm:gap-4 flex-wrap">
                <span>Telp: {COOPERATIVE_INFO.PHONE}</span>
                <span>•</span>
                <span>Email: {COOPERATIVE_INFO.EMAIL}</span>
                <span>•</span>
                <span>Laman: koperasibm-indramayu.id</span>
              </div>
            </div>
          </div>
          {/* Garis ganda formal kop surat */}
          <div className="border-b border-black mt-1" />
        </div>

        {/* ─── DOKUMEN METADATA BAR ─── */}
        <div className="py-2.5 px-4 bg-stone-50 border border-stone-200 rounded-xl flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 text-xs print:bg-transparent print:border-black print:rounded-none">
          <div>
            <div className="font-extrabold text-sm text-stone-900 tracking-tight uppercase">
              {currentReportMeta.title}
            </div>
            <div className="text-[11px] text-stone-600 font-mono mt-0.5">
              Kode Registrasi: <strong>{currentReportMeta.code}</strong> • SAK ETAP Koperasi
            </div>
          </div>
          <div className="sm:text-right text-[11px] text-stone-600 space-y-0.5">
            <div>
              Tahun Buku: <strong className="text-stone-900">2026 (01 Jan - 31 Des 2026)</strong>
            </div>
            <div>
              Tanggal Cetak: <strong>{new Date().toLocaleDateString('id-ID', { dateStyle: 'long' })}</strong>
            </div>
          </div>
        </div>

        {/* ─── 3. LAPORAN POSISI KEUANGAN (NERACA) ─── */}
        {selectedReport === 'NERACA' && (
          <div className="space-y-6">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
              <div>
                <h3 className="font-bold text-sm sm:text-base text-[#17211C] flex items-center gap-2">
                  <FileText size={18} className="text-[#075D20] print:hidden" />
                  <span>Laporan Posisi Keuangan (Neraca) Komparatif</span>
                </h3>
                <p className="text-xs text-stone-500 mt-0.5">
                  Posisi keuangan resmi per 30 September 2026 dibandingkan dengan Tahun Buku 2025
                </p>
              </div>
              <Badge variant="success" size="sm" className="self-start sm:self-auto print:hidden">
                Neraca Seimbang: Rp26.566.000
              </Badge>
            </div>

            {/* Mobile swipe hint */}
            <div className="sm:hidden text-[11px] text-[#075D20] bg-emerald-50 border border-emerald-200 px-3 py-1.5 rounded-lg flex items-center gap-1.5 font-medium print:hidden">
              <span>👉 Geser tabel ke samping untuk melihat seluruh kolom Neraca</span>
            </div>

            {/* Tabular Comparative Neraca (Exact Match to Partner Image 2) */}
            <div className="overflow-x-auto -mx-4 sm:mx-0 rounded-xl border border-stone-300 print:border-black shadow-xs bg-white">
              <table className="w-full min-w-[760px] text-xs border-collapse">
                <thead>
                  <tr className="border-b-2 border-stone-800 bg-stone-100 text-stone-900 font-extrabold text-center uppercase tracking-tight">
                    <th className="py-2.5 px-3 border-r border-stone-300 text-left w-[26%]">ASET</th>
                    <th className="py-2.5 px-3 border-r border-stone-300 w-[12%]">30-Sep-26</th>
                    <th className="py-2.5 px-3 border-r-2 border-stone-800 w-[12%]">2025</th>
                    <th className="py-2.5 px-3 border-r border-stone-300 text-left w-[26%]">LIABILITAS DAN EKUITAS</th>
                    <th className="py-2.5 px-3 border-r border-stone-300 w-[12%]">30-Sep-26</th>
                    <th className="py-2.5 px-3 w-[12%]">2025</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-200">
                  {/* Category Header Row */}
                  <tr className="bg-stone-50 font-bold text-stone-800 text-[11px]">
                    <td className="py-1.5 px-3 border-r border-stone-300 uppercase tracking-wide">ASET LANCAR</td>
                    <td className="py-1.5 px-3 border-r border-stone-300"></td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800"></td>
                    <td className="py-1.5 px-3 border-r border-stone-300 uppercase tracking-wide">LIABILITAS JK PENDEK</td>
                    <td className="py-1.5 px-3 border-r border-stone-300"></td>
                    <td className="py-1.5 px-3"></td>
                  </tr>

                  {/* Row 1: Kas & Simpanan Sukarela */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Kas (Tunai Brankas)</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-right tabular-nums font-medium">Rp 5.500.000</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-right tabular-nums text-stone-600">Rp 5.500.000</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Simpanan Sukarela</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row 2: Bank & Dana Pendidikan */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Bank (BJB / Mandiri)</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-right tabular-nums font-medium">Rp 21.066.000</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-right tabular-nums text-stone-600">Rp 17.255.000</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Dana Pendidikan</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row 3: Piutang Anggota & Dana Sosial */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Piutang Anggota</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Dana Sosial</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row 4: Persediaan Barang & Hutang Pajak */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Persediaan Barang</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Hutang Pajak</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row 5: Biaya Bayar Dimuka & Biaya yg Masih Harus Dibayar */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Biaya Bayar Dimuka</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Biaya yg Masih Harus Dibayar</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Subtotal Aset Lancar & Subtotal Liabilitas */}
                  <tr className="bg-stone-50/80 font-bold border-y border-stone-300">
                    <td className="py-2 px-3 border-r border-stone-300">Jumlah Aset Lancar</td>
                    <td className="py-2 px-3 border-r border-stone-300 text-right tabular-nums text-[#075D20]">Rp 26.566.000</td>
                    <td className="py-2 px-3 border-r-2 border-stone-800 text-right tabular-nums text-stone-700">Rp 22.755.000</td>
                    <td className="py-2 px-3 border-r border-stone-300">Jumlah Liabilitas</td>
                    <td className="py-2 px-3 border-r border-stone-300 text-center text-stone-500">-</td>
                    <td className="py-2 px-3 text-center text-stone-500">-</td>
                  </tr>

                  {/* Category Header Row 2: Aset Tetap & Ekuitas */}
                  <tr className="bg-stone-50 font-bold text-stone-800 text-[11px]">
                    <td className="py-1.5 px-3 border-r border-stone-300 uppercase tracking-wide">ASET TETAP</td>
                    <td className="py-1.5 px-3 border-r border-stone-300"></td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800"></td>
                    <td className="py-1.5 px-3 border-r border-stone-300 uppercase tracking-wide">EKUITAS</td>
                    <td className="py-1.5 px-3 border-r border-stone-300"></td>
                    <td className="py-1.5 px-3"></td>
                  </tr>

                  {/* Row: Inventaris Kantor & Simpanan Pokok */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Inventaris Kantor</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Simpanan Pokok</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-right tabular-nums font-semibold">Rp 20.490.000</td>
                    <td className="py-1.5 px-3 text-right tabular-nums text-stone-600">Rp 18.340.000</td>
                  </tr>

                  {/* Row: Akm. Peny. AT & Simpanan Wajib */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-300">Akm. Peny. AT</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Simpanan Wajib</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-right tabular-nums font-semibold">Rp 4.695.000</td>
                    <td className="py-1.5 px-3 text-right tabular-nums text-stone-600">Rp 4.415.000</td>
                  </tr>

                  {/* Row: Jumlah Aset Tetap & Cadangan Umum */}
                  <tr>
                    <td className="py-1.5 px-3 font-semibold border-r border-stone-300">Jumlah Aset Tetap</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Cadangan Umum</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-center text-stone-400">-</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row: Empty Left & Donasi/Hibah */}
                  <tr>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-stone-400"></td>
                    <td className="py-1.5 px-3 border-r border-stone-300"></td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800"></td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Donasi / Hibah</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-right tabular-nums font-semibold">Rp 754.000</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row: Empty Left & SHU */}
                  <tr>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-stone-400"></td>
                    <td className="py-1.5 px-3 border-r border-stone-300"></td>
                    <td className="py-1.5 px-3 border-r-2 border-stone-800"></td>
                    <td className="py-1.5 px-4 border-r border-stone-300">Sisa Hasil Usaha (SHU)</td>
                    <td className="py-1.5 px-3 border-r border-stone-300 text-right tabular-nums font-semibold">Rp 627.000</td>
                    <td className="py-1.5 px-3 text-center text-stone-400">-</td>
                  </tr>

                  {/* Row: Empty Left & Jumlah Ekuitas */}
                  <tr className="bg-stone-50/80 font-bold border-t border-stone-300">
                    <td className="py-2 px-3 border-r border-stone-300"></td>
                    <td className="py-2 px-3 border-r border-stone-300"></td>
                    <td className="py-2 px-3 border-r-2 border-stone-800"></td>
                    <td className="py-2 px-3 border-r border-stone-300">Jumlah Ekuitas</td>
                    <td className="py-2 px-3 border-r border-stone-300 text-right tabular-nums text-[#075D20]">Rp 26.566.000</td>
                    <td className="py-2 px-3 text-right tabular-nums text-stone-700">Rp 22.755.000</td>
                  </tr>
                </tbody>

                {/* Grand Total Row */}
                <tfoot>
                  <tr className="border-t-2 border-stone-900 bg-stone-100 font-black text-stone-900 text-xs sm:text-sm">
                    <td className="py-3 px-3 border-r border-stone-300 uppercase tracking-tight">TOTAL ASET</td>
                    <td className="py-3 px-3 border-r border-stone-300 text-right tabular-nums text-[#075D20] border-b-4 border-double border-stone-900">
                      Rp 26.566.000
                    </td>
                    <td className="py-3 px-3 border-r-2 border-stone-800 text-right tabular-nums text-stone-800 border-b-4 border-double border-stone-900">
                      Rp 22.755.000
                    </td>
                    <td className="py-3 px-3 border-r border-stone-300 uppercase tracking-tight">TOTAL LIABILITAS & EKUITAS</td>
                    <td className="py-3 px-3 border-r border-stone-300 text-right tabular-nums text-[#075D20] border-b-4 border-double border-stone-900">
                      Rp 26.566.000
                    </td>
                    <td className="py-3 px-3 text-right tabular-nums text-stone-800 border-b-4 border-double border-stone-900">
                      Rp 22.755.000
                    </td>
                  </tr>
                </tfoot>
              </table>
            </div>

            {/* Catatan Kepatuhan */}
            <div className="p-3 bg-stone-50 border border-stone-200 rounded-xl text-xs text-stone-600 print:bg-transparent print:border-stone-400">
              <div className="font-semibold text-stone-800">Catatan Neraca Koperasi:</div>
              <p className="mt-0.5 text-[11px] text-stone-600 leading-relaxed">
                Posisi keuangan per 30 September 2026 telah diverifikasi dan seimbang antara total Aset Lancar (Kas & Bank) sebesar Rp26.566.000 dengan Total Ekuitas Modal Anggota (Simpanan Pokok Rp20.490.000, Simpanan Wajib Rp4.695.000, Donasi/Hibah Rp754.000, dan SHU Rp627.000). Sesuai standar SAK ETAP Koperasi Indonesia.
              </p>
            </div>
          </div>
        )}

        {/* ─── 3B. LAPORAN PERHITUNGAN HASIL USAHA (PHU) PER 30 SEPTEMBER 2026 ─── */}
        {selectedReport === 'PHU' && (
          <div className="space-y-6">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
              <div>
                <h3 className="font-bold text-sm sm:text-base text-[#17211C] flex items-center gap-2">
                  <TrendingUp size={18} className="text-[#075D20] print:hidden" />
                  <span>Laporan Perhitungan Hasil Usaha (PHU)</span>
                </h3>
                <p className="text-xs text-stone-500 mt-0.5">
                  Realisasi partisipasi bruto anggota, beban usaha operasional, dan perolehan SHU per 30 September 2026
                </p>
              </div>
              <Badge variant="success" size="sm" className="self-start sm:self-auto print:hidden">
                SHU Bersih: Rp 627.000
              </Badge>
            </div>

            {/* Mobile swipe hint */}
            <div className="sm:hidden text-[11px] text-[#075D20] bg-emerald-50 border border-emerald-200 px-3 py-1.5 rounded-lg flex items-center gap-1.5 font-medium print:hidden">
              <span>👉 Geser tabel ke samping untuk melihat seluruh uraian PHU</span>
            </div>

            {/* Official PHU Sheet Table (Exact Match to Partner Image 1) */}
            <div className="overflow-x-auto -mx-4 sm:mx-0 rounded-xl border border-stone-300 print:border-black shadow-xs bg-white">
              <table className="w-full min-w-[680px] text-xs border-collapse">
                <thead>
                  <tr className="border-b-2 border-stone-800 bg-stone-100 text-stone-900 font-extrabold uppercase tracking-tight">
                    <th className="py-2.5 px-4 text-left w-12 border-r border-stone-200">NO</th>
                    <th className="py-2.5 px-4 text-left border-r border-stone-200">URAIAN POS KEUANGAN</th>
                    <th className="py-2.5 px-4 text-right w-44">JUMLAH (RP)</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-200">
                  {/* I. PARTISIPASI BRUTO ANGGOTA */}
                  <tr className="bg-stone-50/70 font-bold text-stone-900">
                    <td className="py-2 px-4 border-r border-stone-200">I.</td>
                    <td colSpan={2} className="py-2 px-4 uppercase tracking-wide">
                      PARTISIPASI BRUTO ANGGOTA
                    </td>
                  </tr>

                  {/* 1. Pendapatan Unit Usaha Perdagangan */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-200 font-semibold text-stone-700">1</td>
                    <td className="py-1.5 px-4 border-r border-stone-200 font-semibold text-stone-900">
                      Pendapatan Unit Usaha Perdagangan
                    </td>
                    <td className="py-1.5 px-4 text-right tabular-nums text-stone-500 font-medium">Rp -</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Penjualan</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-12 border-r border-stone-200">Persediaan Awal</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-12 border-r border-stone-200">Pembelian</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Barang Siap Dijual</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Persediaan Akhir</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Harga Pokok Pembelian (HPP)</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Pendapatan Penjualan</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>

                  {/* 2. Pendapatan Jasa Simpan Pinjam */}
                  <tr className="bg-emerald-50/40">
                    <td className="py-2 px-4 border-r border-stone-200 font-bold text-stone-800">2</td>
                    <td className="py-2 px-4 border-r border-stone-200 font-bold text-stone-900">
                      Pendapatan Jasa Simpan Pinjam
                    </td>
                    <td className="py-2 px-4 text-right tabular-nums font-bold text-stone-900">
                      Rp 735.000
                    </td>
                  </tr>

                  {/* Partisipasi Neto Anggota */}
                  <tr className="bg-stone-100 font-extrabold text-stone-900 border-t border-b border-stone-300">
                    <td className="py-2 px-4 border-r border-stone-200"></td>
                    <td className="py-2 px-4 border-r border-stone-200 uppercase tracking-tight">
                      PARTISIPASI NETO ANGGOTA (A - B)
                    </td>
                    <td className="py-2 px-4 text-right tabular-nums text-[#075D20]">
                      Rp 735.000
                    </td>
                  </tr>

                  {/* II. BEBAN OPERASIONAL */}
                  <tr className="bg-stone-50/70 font-bold text-stone-900">
                    <td className="py-2 px-4 border-r border-stone-200">II.</td>
                    <td colSpan={2} className="py-2 px-4 uppercase tracking-wide">
                      BEBAN OPERASIONAL :
                    </td>
                  </tr>

                  {/* A. Beban Usaha */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-200 font-semibold">A.</td>
                    <td colSpan={2} className="py-1.5 px-4 font-semibold text-stone-900">
                      Beban Usaha
                    </td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Biaya Admin Bank</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Biaya Transport</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="bg-stone-50/40 text-[11px]">
                    <td className="py-1.5 px-4 border-r border-stone-200"></td>
                    <td className="py-1.5 px-8 border-r border-stone-200 font-medium text-stone-800">
                      Biaya ATK (Formulir, Buku Kas, Surat Pengurus)
                    </td>
                    <td className="py-1.5 px-4 text-right tabular-nums font-semibold text-stone-900">
                      Rp 58.000
                    </td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Biaya Honor Karyawan</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="bg-stone-50/40 text-[11px]">
                    <td className="py-1.5 px-4 border-r border-stone-200"></td>
                    <td className="py-1.5 px-8 border-r border-stone-200 font-medium text-stone-800">
                      Biaya Konsumsi (Rapat Koordinasi Pengurus)
                    </td>
                    <td className="py-1.5 px-4 text-right tabular-nums font-semibold text-stone-900">
                      Rp 50.000
                    </td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Beban Rapat</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Biaya Sewa</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                  <tr className="text-stone-600 text-[11px]">
                    <td className="py-1 px-4 border-r border-stone-200"></td>
                    <td className="py-1 px-8 border-r border-stone-200">Beban Penyusutan Peralatan</td>
                    <td className="py-1 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>

                  {/* Jumlah Beban Usaha */}
                  <tr className="font-bold text-stone-900 border-t border-stone-300">
                    <td className="py-2 px-4 border-r border-stone-200"></td>
                    <td className="py-2 px-8 border-r border-stone-200 uppercase tracking-tight">
                      Jumlah Beban Usaha
                    </td>
                    <td className="py-2 px-4 text-right tabular-nums font-bold text-rose-700">
                      Rp 108.000
                    </td>
                  </tr>

                  {/* SHU Sebelum Pajak */}
                  <tr className="bg-stone-50 font-extrabold text-stone-900">
                    <td className="py-2 px-4 border-r border-stone-200"></td>
                    <td className="py-2 px-4 border-r border-stone-200 uppercase tracking-tight">
                      SHU Sebelum Pajak
                    </td>
                    <td className="py-2 px-4 text-right tabular-nums text-[#075D20]">
                      Rp 627.000
                    </td>
                  </tr>

                  {/* B. Pajak Penghasilan */}
                  <tr>
                    <td className="py-1.5 px-4 border-r border-stone-200 font-semibold">B.</td>
                    <td className="py-1.5 px-4 border-r border-stone-200 font-semibold text-stone-900">
                      Pajak Penghasilan
                    </td>
                    <td className="py-1.5 px-4 text-right tabular-nums text-stone-400">-</td>
                  </tr>
                </tbody>

                {/* SHU Setelah Pajak Footer */}
                <tfoot>
                  <tr className="border-t-2 border-stone-900 bg-emerald-50 text-stone-900 font-black text-xs sm:text-sm">
                    <td className="py-3 px-4 border-r border-stone-200"></td>
                    <td className="py-3 px-4 border-r border-stone-200 uppercase tracking-tight text-stone-900">
                      SHU SETELAH PAJAK
                    </td>
                    <td className="py-3 px-4 text-right tabular-nums text-[#075D20] text-sm sm:text-base border-b-4 border-double border-stone-900">
                      Rp 627.000
                    </td>
                  </tr>
                </tfoot>
              </table>
            </div>

            {/* Catatan PHU */}
            <div className="p-3 bg-stone-50 border border-stone-200 rounded-xl text-xs text-stone-600 print:bg-transparent print:border-stone-400">
              <div className="font-semibold text-stone-800">Catatan Perhitungan Hasil Usaha:</div>
              <p className="mt-0.5 text-[11px] text-stone-600 leading-relaxed">
                Hasil Usaha Bersih (SHU) per 30 September 2026 sebesar Rp627.000 diperoleh dari penerimaan partisipasi jasa simpan pinjam anggota sebesar Rp735.000 dikurangi total beban operasional usaha sebesar Rp108.000 (Biaya ATK Rp58.000 dan Biaya Konsumsi Rapat Rp50.000). SHU ini akan dialokasikan pada Rapat Anggota Tahunan (RAT) sesuai AD/ART koperasi.
              </p>
            </div>
          </div>
        )}

        {/* ─── 4. REKAPITULASI PORTOFOLIO PINJAMAN ─── */}
        {selectedReport === 'PINJAMAN' && (
          <div className="space-y-4">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
              <h3 className="font-bold text-sm sm:text-base text-[#17211C] flex items-center gap-2">
                <FileText size={18} className="text-[#075D20] print:hidden" />
                <span>Buku Register Pinjaman & Piutang Anggota</span>
              </h3>
              <div className="text-xs text-stone-500 font-mono">
                Total Registrasi: <strong>{loans.length} Berkas Pinjaman</strong>
              </div>
            </div>

            {/* Mobile swipe hint */}
            <div className="sm:hidden text-[11px] text-[#075D20] bg-emerald-50 border border-emerald-200 px-3 py-1.5 rounded-lg flex items-center gap-1.5 font-medium print:hidden">
              <span>👉 Geser tabel ke samping untuk melihat seluruh kolom pinjaman</span>
            </div>

            <div className="overflow-x-auto -mx-4 sm:mx-0 rounded-xl border border-stone-300 print:border-black print:overflow-visible shadow-xs bg-white">
              <table className="w-full min-w-[700px] text-left text-xs">
                <thead>
                  <tr className="border-b-2 border-stone-300 print:border-black bg-stone-100 print:bg-stone-200/50 text-stone-900 font-bold">
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 w-10 text-center">No</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400">No. Pinjaman</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400">Nama Anggota</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 text-right">Pokok Pinjaman</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 text-center">Tenor</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 text-right">Biaya Admin</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 text-right">Sisa Piutang</th>
                    <th className="py-2.5 px-3 text-center">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-200 print:divide-stone-400">
                  {loans.map((l, index) => (
                    <tr key={l.id} className="hover:bg-stone-50/70">
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-center font-mono text-stone-500">
                        {index + 1}
                      </td>
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 font-mono font-bold text-[#075D20] print:text-black">
                        {l.loanNumber}
                      </td>
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 font-semibold text-stone-900">
                        {l.memberName}
                      </td>
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-right font-medium tabular-nums">
                        Rp{l.principalAmount.toLocaleString('id-ID')}
                      </td>
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-center text-stone-600">
                        {l.tenorMonths} Bln
                      </td>
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-right tabular-nums text-stone-600">
                        Rp{l.totalAdminFees.toLocaleString('id-ID')}
                      </td>
                      <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-right font-bold text-stone-900 tabular-nums">
                        Rp{l.remainingBalance.toLocaleString('id-ID')}
                      </td>
                      <td className="py-2 px-3 text-center">
                        <Badge
                          variant={l.status === 'ACTIVE' ? 'success' : l.status === 'EXTENDED' ? 'warning' : 'neutral'}
                          size="sm"
                          className="print:border print:border-black print:text-black print:bg-transparent"
                        >
                          {l.status}
                        </Badge>
                      </td>
                    </tr>
                  ))}
                </tbody>
                {/* Grand Total Row */}
                <tfoot>
                  <tr className="border-t-2 border-stone-900 bg-stone-100 print:bg-stone-200/50 font-bold text-stone-900">
                    <td colSpan={3} className="py-2.5 px-3 text-right uppercase tracking-wider text-[11px] border-r border-stone-300 print:border-stone-400">
                      TOTAL REKAPITULASI:
                    </td>
                    <td className="py-2.5 px-3 text-right tabular-nums border-r border-stone-300 print:border-stone-400">
                      Rp{totalLoanPrincipal.toLocaleString('id-ID')}
                    </td>
                    <td className="py-2.5 px-3 border-r border-stone-300 print:border-stone-400 text-center text-stone-500 font-normal">
                      —
                    </td>
                    <td className="py-2.5 px-3 text-right tabular-nums border-r border-stone-300 print:border-stone-400">
                      Rp{totalLoanAdminFees.toLocaleString('id-ID')}
                    </td>
                    <td className="py-2.5 px-3 text-right tabular-nums font-black text-[#075D20] print:text-black border-b-4 border-double border-stone-900 border-r border-stone-300 print:border-stone-400">
                      Rp{totalLoanRemaining.toLocaleString('id-ID')}
                    </td>
                    <td className="py-2.5 px-3 text-center font-mono text-xs">
                      {loans.length} Aktif
                    </td>
                  </tr>
                </tfoot>
              </table>
            </div>
          </div>
        )}

        {/* ─── 5. REKAPITULASI TABUNGAN SIMPANAN ANGGOTA ─── */}
        {selectedReport === 'SIMPANAN' && (
          <div className="space-y-4">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
              <h3 className="font-bold text-sm sm:text-base text-[#17211C] flex items-center gap-2">
                <FileText size={18} className="text-[#075D20] print:hidden" />
                <span>Buku Register Simpanan Pokok & Wajib per Anggota Aktif</span>
              </h3>
              <div className="text-xs text-stone-500 font-mono">
                Total: <strong>{activeMembers.length} Anggota Aktif</strong>
              </div>
            </div>

            {/* Mobile swipe hint */}
            <div className="sm:hidden text-[11px] text-[#075D20] bg-emerald-50 border border-emerald-200 px-3 py-1.5 rounded-lg flex items-center gap-1.5 font-medium print:hidden">
              <span>👉 Geser tabel ke samping untuk melihat rincian simpanan</span>
            </div>

            <div className="overflow-x-auto -mx-4 sm:mx-0 rounded-xl border border-stone-300 print:border-black print:overflow-visible shadow-xs bg-white">
              <table className="w-full min-w-[700px] text-left text-xs">
                <thead>
                  <tr className="border-b-2 border-stone-300 print:border-black bg-stone-100 print:bg-stone-200/50 text-stone-900 font-bold">
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 w-10 text-center">No</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400">No. Anggota</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400">Nama Anggota</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 font-mono">NIK</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 text-right">Simpanan Pokok</th>
                    <th className="py-2.5 px-3 border-r border-stone-200 print:border-stone-400 text-right">Simpanan Wajib</th>
                    <th className="py-2.5 px-3 text-right">Total Tabungan</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-200 print:divide-stone-400">
                  {activeMembers.map((m, index) => {
                    const memberSavings = savings.filter((s) => s.memberId === m.id)
                    const pokok = memberSavings.filter((s) => s.type === 'POKOK').reduce((a, b) => a + b.amount, 0)
                    const wajib = memberSavings.filter((s) => s.type === 'WAJIB').reduce((a, b) => a + b.amount, 0)
                    const total = pokok + wajib

                    return (
                      <tr key={m.id} className="hover:bg-stone-50/70">
                        <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-center font-mono text-stone-500">
                          {index + 1}
                        </td>
                        <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 font-mono font-bold text-[#075D20] print:text-black">
                          {m.memberNumber}
                        </td>
                        <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 font-semibold text-stone-900">
                          {m.fullName}
                        </td>
                        <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 font-mono text-stone-600">
                          {m.nik}
                        </td>
                        <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-right tabular-nums font-medium text-stone-900">
                          Rp{pokok.toLocaleString('id-ID')}
                        </td>
                        <td className="py-2 px-3 border-r border-stone-200 print:border-stone-400 text-right tabular-nums font-medium text-stone-900">
                          Rp{wajib.toLocaleString('id-ID')}
                        </td>
                        <td className="py-2 px-3 text-right font-bold text-[#075D20] print:text-black tabular-nums">
                          Rp{total.toLocaleString('id-ID')}
                        </td>
                      </tr>
                    )
                  })}
                </tbody>
                {/* Grand Total Row */}
                <tfoot>
                  <tr className="border-t-2 border-stone-900 bg-stone-100 print:bg-stone-200/50 font-bold text-stone-900">
                    <td colSpan={4} className="py-2.5 px-3 text-right uppercase tracking-wider text-[11px] border-r border-stone-300 print:border-stone-400">
                      TOTAL SIMPANAN ANGGOTA:
                    </td>
                    <td className="py-2.5 px-3 text-right tabular-nums border-r border-stone-300 print:border-stone-400">
                      Rp{totalSimpananPokok.toLocaleString('id-ID')}
                    </td>
                    <td className="py-2.5 px-3 text-right tabular-nums border-r border-stone-300 print:border-stone-400">
                      Rp{totalSimpananWajib.toLocaleString('id-ID')}
                    </td>
                    <td className="py-2.5 px-3 text-right tabular-nums font-black text-[#075D20] print:text-black border-b-4 border-double border-stone-900">
                      Rp{(totalSimpananPokok + totalSimpananWajib).toLocaleString('id-ID')}
                    </td>
                  </tr>
                </tfoot>
              </table>
            </div>
          </div>
        )}

        {/* ─── 6. LEMBAR PENGESAHAN RESMI (SIGNATURE BLOCK) ─── */}
        <div className="print-signature-section pt-8 border-t-2 border-stone-300 print:border-black mt-8">
          <div className="text-right text-xs text-stone-700 mb-2">
            Indramayu, {selectedReport === 'NERACA' || selectedReport === 'PHU' ? '30 September 2026' : new Date().toLocaleDateString('id-ID', { day: 'numeric', month: 'long', year: 'numeric' })}
          </div>
          <div className="text-center text-xs font-bold text-stone-800 uppercase tracking-wide mb-6">
            PENGURUS KOPERASI KONSUMEN DESA PEDULI BURUH MIGRAN INDRAMAYU
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 print:grid-cols-3 gap-6 text-center text-xs">
            {/* 1. Ketua */}
            <div className="flex flex-col justify-between h-36 border border-stone-200 print:border-stone-400 p-2.5 rounded-xl print:rounded-none bg-stone-50/40 print:bg-white">
              <div className="text-[11px] font-semibold text-stone-700 uppercase tracking-tight">
                Ketua,
              </div>
              <div className="h-16 flex items-center justify-center">
                {/* Ruang Tanda Tangan / Cap Stempel */}
              </div>
              <div className="font-bold text-stone-900 text-xs underline underline-offset-4 decoration-stone-500">
                {ketuaOfficer}
              </div>
            </div>

            {/* 2. Bendahara */}
            <div className="flex flex-col justify-between h-36 border border-stone-200 print:border-stone-400 p-2.5 rounded-xl print:rounded-none bg-stone-50/40 print:bg-white">
              <div className="text-[11px] font-semibold text-stone-700 uppercase tracking-tight">
                Bendahara,
              </div>
              <div className="h-16 flex items-center justify-center">
                {/* Ruang Tanda Tangan / Cap Stempel */}
              </div>
              <div className="font-bold text-stone-900 text-xs underline underline-offset-4 decoration-stone-500">
                {bendaharaOfficer}
              </div>
            </div>

            {/* 3. Sekretaris */}
            <div className="flex flex-col justify-between h-36 border border-stone-200 print:border-stone-400 p-2.5 rounded-xl print:rounded-none bg-stone-50/40 print:bg-white">
              <div className="text-[11px] font-semibold text-stone-700 uppercase tracking-tight">
                Sekretaris,
              </div>
              <div className="h-16 flex items-center justify-center">
                {/* Ruang Tanda Tangan / Cap Stempel */}
              </div>
              <div className="font-bold text-stone-900 text-xs underline underline-offset-4 decoration-stone-500">
                {sekretarisOfficer}
              </div>
            </div>
          </div>

          {/* Catatan Hukum Kearsipan Print Only */}
          <div className="hidden print:block text-center text-[10px] text-stone-500 mt-6 pt-3 border-t border-stone-300">
            Dokumen resmi ini dicetak dari Sistem Informasi Manajemen Koperasi Konsumen Desa Peduli Buruh Migran Indramayu.
            Sesuai UU No. 25/1992 tentang Perkoperasian, arsip laporan ini berkekuatan hukum penuh sebagai lampiran pertanggungjawaban RAT.
          </div>
        </div>

      </div>
    </div>
  )
}

export default FinancialReports
