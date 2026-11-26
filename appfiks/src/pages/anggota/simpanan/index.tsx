import React, { useState, useEffect } from 'react'
import { Lightbulb } from 'lucide-react'
import { useAppDispatch, useAppSelector } from '@/store/hooks'
import { submitSavingsDeposit, fetchSimpanan, fetchJenisSimpanan, fetchSimpananAccounts } from '@/store/slices/simpananSlice'
import { StatCard } from '@/components/ui/StatCard'
import { Badge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { EmptyState } from '@/components/ui/EmptyState'
import DataTable from '@/components/common/DataTable'
import {
  IconSavings,
  IconShield,
  IconTrendingUp,
  IconPlus,
  IconSearch,
  IconCheck,
  IconClock,
  IconEye,
} from '@/components/ui/Icons'
import { COOPERATIVE_RULES } from '@/config/constants/rules'
import { MemberDepositModal } from '@/components/savings/MemberDepositModal'
import { MemberWithdrawModal } from '@/components/savings/MemberWithdrawModal'
import { useLoading } from '@/context/LoadingContext'
import { MemberSavingsSkeleton } from '@/components/ui/Skeleton'
import { resolveImageUrl, DEFAULT_IMAGE_FALLBACK } from '@/utils/imageUrl'

export const MemberSavingsPage: React.FC = () => {
  const dispatch = useAppDispatch()
  const { withActionLoading } = useLoading()
  const currentUser = useAppSelector((state) => state.autentikasi.currentUser)
  const savingsLoading = useAppSelector((state) => state.simpanan.loadingAll)
  const members = useAppSelector((state) => state.anggota.allItems)
  const savings = useAppSelector((state) => state.simpanan.allItems)
  const jenisSimpananList = useAppSelector((state) => state.simpanan.jenisSimpananItems)
  const savingsAccounts = useAppSelector((state) => state.simpanan.accounts)

  const jenisWajib = jenisSimpananList.find((j) => (j.kode || '').toUpperCase() === 'WAJIB')
  const monthlySavingsAmount = Number(jenisWajib?.nominal_standar) || COOPERATIVE_RULES.MONTHLY_SAVINGS || 50_000

  const jenisPokok = jenisSimpananList.find((j) => (j.kode || '').toUpperCase() === 'POKOK')
  const targetPokok = Number(jenisPokok?.nominal_standar) || 1_000_000

  // Fetch data simpanan terbaru dari server
  useEffect(() => {
    void dispatch(fetchSimpanan())
    void dispatch(fetchJenisSimpanan())
    void dispatch(fetchSimpananAccounts())
  }, [dispatch])

  const memberProfile = members.find(
    (m) =>
      (m.userId && currentUser.id && String(m.userId) === String(currentUser.id)) ||
      (currentUser.memberId && (String(m.id) === String(currentUser.memberId) || String(m.id_anggota) === String(currentUser.memberId))) ||
      (currentUser.email && m.email && m.email.toLowerCase() === currentUser.email.toLowerCase())
  ) || (currentUser.anggota as any)

  const realAnggotaId = currentUser.anggota?.id_anggota || memberProfile?.id_anggota || memberProfile?.id || currentUser.memberId
  const memberId = realAnggotaId ? String(realAnggotaId) : ''

  const memberName =
    memberProfile?.fullName ||
    memberProfile?.nama_lengkap ||
    currentUser.anggota?.nama_lengkap ||
    currentUser.name ||
    'Anggota'

  // Modal State
  const [isDepositModalOpen, setIsDepositModalOpen] = useState(false)
  const [isWithdrawModalOpen, setIsWithdrawModalOpen] = useState(false)
  const [statusNotice, setStatusNotice] = useState<string | null>(null)

  // Filter & Search State
  const [filterType, setFilterType] = useState<string>('ALL')
  const [searchQuery, setSearchQuery] = useState('')
  const [previewImageModal, setPreviewImageModal] = useState<string | null>(null)
  const [showAllJenisCards, setShowAllJenisCards] = useState(false)
  const MAX_VISIBLE_JENIS_CARDS = 2

  const memberSavingsHistory = savings.filter((s) => {
    const sMemberId = String(s.memberId ?? s.id_anggota ?? '')
    if (memberId && sMemberId) {
      return sMemberId === memberId
    }
    // Jika ID belum terpetakan, karena backend sudah otomatis mengunci data transaksi anggota yang login,
    // tampilkan transaksi tersebut secara aman
    return true
  })

  // Rekening simpanan anggota terisolasi
  const mySavingsAccounts = savingsAccounts.filter((acc) => {
    const accMemberId = String(acc.memberId ?? (acc as any).id_anggota ?? '')
    if (memberId && accMemberId) {
      return accMemberId === memberId
    }
    return true
  })

  const getRowTypeCode = (s: any): string => {
    const code = (
      s.simpanan?.jenis_simpanan?.kode ||
      s.simpanan?.jenisSimpanan?.kode ||
      s.type ||
      s.tipe ||
      s.jenis_simpanan ||
      ''
    ).toString().toUpperCase().trim()

    if (code) return code

    const idJenis = s.id_jenis_simpanan || s.simpanan?.id_jenis_simpanan
    if (idJenis) {
      const found = jenisSimpananList.find((j) => Number(j.id_jenis_simpanan) === Number(idJenis))
      if (found?.kode) return found.kode.toUpperCase()
    }

    return 'WAJIB'
  }

  const getRowTypeName = (s: any): string => {
    const code = getRowTypeCode(s)

    const found = jenisSimpananList.find(
      (j) =>
        (j.kode || '').toUpperCase() === code ||
        Number(j.id_jenis_simpanan) === Number(s.id_jenis_simpanan || s.simpanan?.id_jenis_simpanan)
    )
    if (found?.nama) return found.nama

    if (s.simpanan?.jenis_simpanan?.nama) return s.simpanan.jenis_simpanan.nama
    if (s.simpanan?.jenisSimpanan?.nama) return s.simpanan.jenisSimpanan.nama

    if (code === 'POKOK') return 'Simpanan Pokok'
    if (code === 'WAJIB') return 'Simpanan Wajib'
    if (code === 'SUKARELA') return 'Simpanan Sukarela'

    return code || 'Simpanan'
  }

  const getTypeBadgeVariant = (code: string): 'info' | 'success' | 'warning' | 'neutral' => {
    switch (code) {
      case 'POKOK':
        return 'info'
      case 'WAJIB':
        return 'success'
      case 'SUKARELA':
        return 'neutral'
      default:
        return 'warning'
    }
  }

  const isVerifiedStatus = (status?: string): boolean => {
    if (!status) return false
    const s = String(status).toLowerCase().trim()
    return s === 'diterima' || s === 'terverifikasi' || s === 'confirmed' || s === 'verified' || s === 'accepted'
  }

  const isPendingStatus = (status?: string): boolean => {
    if (!status) return false
    const s = String(status).toLowerCase().trim()
    return s === 'menunggu' || s === 'pending' || s === 'pending_verifikasi'
  }

  // Hanya mutasi yang SAH (sudah diverifikasi Bendahara)
  const verifiedSavingsHistory = memberSavingsHistory.filter((s) => isVerifiedStatus(s.status))

  // Mutasi yang masih tertahan dalam antrean verifikasi Bendahara
  const pendingDeposits = memberSavingsHistory.filter((s) => isPendingStatus(s.status))

  const summary = {
    pokok: verifiedSavingsHistory
      .filter((s) => getRowTypeCode(s) === 'POKOK')
      .reduce((sum, s) => {
        const amt = Number(s.amount || s.nominal || 0)
        return s.jenis_transaksi === 'tarik' ? sum - amt : sum + amt
      }, 0),
    wajib: verifiedSavingsHistory
      .filter((s) => getRowTypeCode(s) === 'WAJIB')
      .reduce((sum, s) => {
        const amt = Number(s.amount || s.nominal || 0)
        return s.jenis_transaksi === 'tarik' ? sum - amt : sum + amt
      }, 0),
    sukarela: verifiedSavingsHistory
      .filter((s) => getRowTypeCode(s) === 'SUKARELA')
      .reduce((sum, s) => {
        const amt = Number(s.amount || s.nominal || 0)
        return s.jenis_transaksi === 'tarik' ? sum - amt : sum + amt
      }, 0),
    total: verifiedSavingsHistory
      .reduce((sum, s) => {
        const amt = Number(s.amount || s.nominal || 0)
        return s.jenis_transaksi === 'tarik' ? sum - amt : sum + amt
      }, 0),
  }

  // Akumulasi dana setoran yang masih antre verifikasi
  const pendingSummary = {
    pokok: pendingDeposits
      .filter((s) => getRowTypeCode(s) === 'POKOK' && s.jenis_transaksi !== 'tarik')
      .reduce((sum, s) => sum + Number(s.amount || s.nominal || 0), 0),
    wajib: pendingDeposits
      .filter((s) => getRowTypeCode(s) === 'WAJIB' && s.jenis_transaksi !== 'tarik')
      .reduce((sum, s) => sum + Number(s.amount || s.nominal || 0), 0),
    sukarela: pendingDeposits
      .filter((s) => getRowTypeCode(s) === 'SUKARELA' && s.jenis_transaksi !== 'tarik')
      .reduce((sum, s) => sum + Number(s.amount || s.nominal || 0), 0),
    total: pendingDeposits
      .filter((s) => s.jenis_transaksi !== 'tarik')
      .reduce((sum, s) => sum + Number(s.amount || s.nominal || 0), 0),
    totalTarik: pendingDeposits
      .filter((s) => s.jenis_transaksi === 'tarik')
      .reduce((sum, s) => sum + Number(s.amount || s.nominal || 0), 0),
  }

  // Simpanan Pokok yang Sah (hanya dari transaksi terverifikasi)
  const paidPokok = Math.max(
    Number(memberProfile?.total_simpanan_pokok || 0),
    Number(currentUser.anggota?.total_simpanan_pokok || 0),
    summary.pokok
  )
  // Sisa kewajiban resmi Simpanan Pokok (TIDAK terpengaruh transaksi pending)
  const remainingPokok = Math.max(0, targetPokok - paidPokok)
  const isPokokLunas = paidPokok >= targetPokok && targetPokok > 0

  // Daftar ringkasan dinamis per Jenis Simpanan
  const activeJenisTypes = jenisSimpananList.length > 0
    ? jenisSimpananList.filter((j) => j.status_aktif !== false)
    : [
        { id_jenis_simpanan: 1, kode: 'POKOK', nama: 'Simpanan Pokok', nominal_standar: targetPokok, wajib_dibayar: true, status_aktif: true },
        { id_jenis_simpanan: 2, kode: 'WAJIB', nama: 'Simpanan Wajib', nominal_standar: monthlySavingsAmount, wajib_dibayar: true, status_aktif: true },
        { id_jenis_simpanan: 3, kode: 'SUKARELA', nama: 'Simpanan Sukarela', nominal_standar: 0, wajib_dibayar: false, status_aktif: true },
      ]

  const jenisCardsData = activeJenisTypes.map((jenis) => {
    const code = String(jenis.kode || '').toUpperCase()
    const name = jenis.nama || code
    const verifiedTx = verifiedSavingsHistory.filter((s) => getRowTypeCode(s) === code)
    const rawAmount = verifiedTx.reduce((sum, s) => {
      const amt = Number(s.amount || s.nominal || 0)
      return s.jenis_transaksi === 'tarik' ? sum - amt : sum + amt
    }, 0)
    const amount = code === 'POKOK' ? paidPokok : rawAmount
    const pendingAmt = pendingDeposits
      .filter((s) => getRowTypeCode(s) === code && s.jenis_transaksi !== 'tarik')
      .reduce((sum, s) => sum + Number(s.amount || s.nominal || 0), 0)

    return {
      id: String(jenis.id_jenis_simpanan ?? code),
      code,
      name,
      amount,
      pendingAmt,
      txCount: verifiedTx.length,
      standardAmount: Number(jenis.nominal_standar || 0),
    }
  })

  const visibleJenisCards = showAllJenisCards
    ? jenisCardsData
    : jenisCardsData.slice(0, MAX_VISIBLE_JENIS_CARDS)
  const hiddenJenisCount = Math.max(0, jenisCardsData.length - MAX_VISIBLE_JENIS_CARDS)

  const filterOptions = [
    { key: 'ALL', label: 'Semua' },
    ...(pendingDeposits.length > 0
      ? [{ key: 'PENDING', label: `Antrean (${pendingDeposits.length})` }]
      : []),
    ...(jenisSimpananList.length > 0
      ? jenisSimpananList.map((j) => ({
        key: (j.kode || '').toUpperCase(),
        label: j.nama || j.kode,
      }))
      : [
        { key: 'POKOK', label: 'Pokok' },
        { key: 'WAJIB', label: 'Wajib' },
        { key: 'SUKARELA', label: 'Sukarela' },
      ]),
  ].filter((opt, idx, arr) => arr.findIndex((o) => o.key === opt.key) === idx)

  const filteredList = memberSavingsHistory.filter((s) => {
    const typeCode = getRowTypeCode(s)
    const isPending = isPendingStatus(s.status)

    if (filterType === 'PENDING') {
      if (!isPending) return false
    } else if (filterType !== 'ALL' && typeCode !== filterType.toUpperCase()) {
      return false
    }

    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase()
      const typeName = getRowTypeName(s).toLowerCase()
      return (
        (s.referenceNumber && s.referenceNumber.toLowerCase().includes(q)) ||
        (s.nomor_referensi && s.nomor_referensi.toLowerCase().includes(q)) ||
        (s.notes && s.notes.toLowerCase().includes(q)) ||
        (s.catatan && s.catatan.toLowerCase().includes(q)) ||
        (s.recordedBy && s.recordedBy.toLowerCase().includes(q)) ||
        typeName.includes(q) ||
        typeCode.toLowerCase().includes(q)
      )
    }
    return true
  })

  const handleDepositSubmit = async (data: {
    type: string
    amount: number
    paymentMethod: 'QRIS' | 'TUNAI'
    proofImage?: File | string
    notes?: string
    id_jenis_simpanan?: number | string
    id_simpanan?: number | string
  }) => {
    await withActionLoading(
      async () => {
        const actionResult = await dispatch(
          submitSavingsDeposit({
            memberId: String(memberId),
            memberName,
            type: data.type,
            amount: data.amount,
            paymentMethod: data.paymentMethod,
            id_jenis_simpanan: data.id_jenis_simpanan,
            id_simpanan: data.id_simpanan,
            proofImage: data.proofImage,
            notes: data.notes,
          })
        ).unwrap()

        setStatusNotice(actionResult.message)
        void dispatch(fetchSimpanan())
        return actionResult
      },
      {
        title: "Mengajukan Setoran Simpanan",
        description: "Mengunggah bukti setoran dan mengirimkan transaksi ke antrean verifikasi Bendahara...",
        icon: "cash",
        successMessage: `Setoran ${data.type} sebesar Rp${data.amount.toLocaleString('id-ID')} berhasil diajukan!`,
      }
    )
  }

  const handleWithdrawSubmit = async (data: {
    type: string
    amount: number
    paymentMethod: 'TUNAI' | 'TRANSFER'
    notes?: string
    id_jenis_simpanan: number | string
    id_simpanan?: number | string
  }) => {
    await withActionLoading(
      async () => {
        const actionResult = await dispatch(
          submitSavingsDeposit({
            memberId: String(memberId),
            memberName,
            type: data.type,
            amount: data.amount,
            paymentMethod: data.paymentMethod,
            id_jenis_simpanan: data.id_jenis_simpanan,
            id_simpanan: data.id_simpanan,
            notes: data.notes,
            jenis_transaksi: 'tarik',
          })
        ).unwrap()

        setStatusNotice(actionResult.message)
        void dispatch(fetchSimpanan())
        return actionResult
      },
      {
        title: "Mengajukan Penarikan Simpanan",
        description: "Mengirimkan pengajuan penarikan simpanan ke antrean verifikasi Bendahara...",
        icon: "cash",
        successMessage: `Pengajuan penarikan ${data.type} sebesar Rp${data.amount.toLocaleString('id-ID')} berhasil diajukan!`,
      }
    )
  }

  if (savingsLoading && (!savings || savings.length === 0)) {
    return <MemberSavingsSkeleton />
  }

  return (
    <div className="space-y-6 sm:space-y-8">
      {/* Header */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-6 sm:p-7 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <h1 className="text-2xl sm:text-3xl font-extrabold text-[#17211C] tracking-tight">Simpanan Anggota</h1>
          <p className="text-xs sm:text-sm text-[#526158] mt-0.5">
            Laporan kepemilikan Simpanan Pokok, Simpanan Wajib bulanan, dan Simpanan Sukarela Anda.
          </p>
        </div>

        <div className="flex flex-col sm:flex-row gap-2 w-full sm:w-auto">
          <Button
            variant="secondary"
            size="sm"
            onClick={() => setIsWithdrawModalOpen(true)}
            className="flex items-center justify-center gap-1.5 w-full sm:w-auto border-rose-300 text-rose-700 hover:bg-rose-50"
          >
            Ajukan Penarikan
          </Button>

          <Button
            variant="primary"
            size="sm"
            onClick={() => setIsDepositModalOpen(true)}
            className="flex items-center justify-center gap-1.5 w-full sm:w-auto"
          >
            <IconPlus size={16} />
            Setor Simpanan & Upload Bukti
          </Button>
        </div>
      </div>

      {/* Success / Status Notice */}
      {statusNotice && (
        <div className="p-4 rounded-xl bg-emerald-50 border border-emerald-300 text-emerald-900 text-xs flex items-center justify-between shadow-2xs">
          <div className="flex items-center gap-2">
            <IconCheck size={18} className="text-emerald-700 shrink-0" />
            <span>{statusNotice}</span>
          </div>
          <button
            onClick={() => setStatusNotice(null)}
            className="text-emerald-800 font-bold hover:underline cursor-pointer"
          >
            Tutup
          </button>
        </div>
      )}

      {/* Pending Verification Tracking Hero Card */}
      {pendingDeposits.length > 0 && (
        <div className="p-5 sm:p-6 rounded-2xl bg-gradient-to-br from-amber-50 via-orange-50/40 to-amber-100/50 border-2 border-amber-300 shadow-sm space-y-4">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 border-b border-amber-200/80 pb-3.5">
            <div className="flex items-start sm:items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-amber-400/20 border border-amber-300 flex items-center justify-center text-amber-800 shrink-0">
                <IconClock size={22} className="animate-spin-slow" />
              </div>
              <div>
                <div className="flex items-center gap-2">
                  <h3 className="text-base font-extrabold text-amber-950">
                    Tracking Dana Dalam Antrean Verifikasi
                  </h3>
                  <span className="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-200 text-amber-900 border border-amber-300 animate-pulse">
                    {pendingDeposits.length} Transaksi Pending
                  </span>
                </div>
                <p className="text-xs text-amber-800 mt-0.5">
                  Dana Anda telah terkirim dan sedang dalam antrean verifikasi rekening kas oleh Bendahara/Ketua.
                </p>
              </div>
            </div>

            <div className="flex items-center gap-2 sm:self-center">
              <div className="px-3 py-1.5 rounded-xl bg-amber-200/80 border border-amber-300/80 text-right">
                <span className="text-[10px] font-semibold text-amber-800 block uppercase tracking-wider">
                  Total Dana Tertahan
                </span>
                <span className="text-base sm:text-lg font-mono font-extrabold text-amber-950">
                  Rp{pendingSummary.total.toLocaleString('id-ID')}
                </span>
              </div>
              <button
                type="button"
                onClick={() => setFilterType('PENDING')}
                className="px-3 py-2 rounded-xl bg-amber-600 hover:bg-amber-700 text-white font-bold text-xs shadow-xs transition-colors cursor-pointer"
              >
                Filter Antrean
              </button>
            </div>
          </div>

          {/* Rincian Kartu Transaksi Dalam Antrean */}
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3">
            {pendingDeposits.map((p) => {
              const pTypeCode = getRowTypeCode(p)
              const pTypeName = getRowTypeName(p)
              const isTarik = p.jenis_transaksi === 'tarik'
              const pAmount = Number(p.amount || p.nominal || 0)
              const ref = p.referenceNumber || p.nomor_referensi || 'DEP-PENDING'
              const date = p.transactionDate || p.tanggal_pembayaran || 'Hari ini'
              const method = (p.paymentMethod || p.metode_pembayaran || 'QRIS').replace('_', ' ')
              const proof = p.proofImageUrl || p.bukti_pembayaran

              return (
                <div
                  key={p.id || p.id_transaksi_simpanan}
                  className="bg-white/95 rounded-xl p-3.5 border border-amber-200/90 shadow-2xs hover:shadow-xs transition-all space-y-2.5"
                >
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-1.5 flex-wrap">
                      <Badge variant={getTypeBadgeVariant(pTypeCode)} size="sm">
                        {pTypeName}
                      </Badge>
                      <span className={`px-1.5 py-0.5 rounded text-[10px] font-bold ${isTarik ? 'bg-rose-100 text-rose-800' : 'bg-emerald-100 text-emerald-800'
                        }`}>
                        {isTarik ? 'Penarikan' : 'Setoran'}
                      </span>
                    </div>
                    <span className="font-mono text-[11px] font-bold text-amber-900 bg-amber-50 px-1.5 py-0.5 rounded border border-amber-200">
                      {ref}
                    </span>
                  </div>

                  <div className="flex items-baseline justify-between gap-2 border-y border-stone-100 py-1.5">
                    <span className="text-xs text-[#526158]">Nominal Pengajuan:</span>
                    <span className={`text-base font-extrabold font-mono tabular-nums ${isTarik ? 'text-rose-700' : 'text-amber-800'
                      }`}>
                      {isTarik ? '-' : '+'}Rp{pAmount.toLocaleString('id-ID')}
                    </span>
                  </div>

                  <div className="text-[11px] text-[#526158] space-y-0.5">
                    <div className="flex justify-between">
                      <span>Metode Pembayaran:</span>
                      <strong className="text-[#17211C] uppercase font-mono">{method}</strong>
                    </div>
                    <div className="flex justify-between">
                      <span>Tanggal Pengajuan:</span>
                      <span className="text-[#17211C]">{date}</span>
                    </div>
                  </div>

                  {/* Status Progress Mini Step */}
                  <div className="pt-1 border-t border-stone-100 flex items-center justify-between text-[10px]">
                    <span className="flex items-center gap-1 text-amber-800 font-semibold">
                      <span className="w-1.5 h-1.5 rounded-full bg-amber-500 animate-ping" />
                      Menunggu verifikasi kasir/bendahara
                    </span>
                    {proof && (
                      <button
                        type="button"
                        onClick={() => setPreviewImageModal(proof)}
                        className="inline-flex items-center gap-1 font-bold text-emerald-700 hover:text-emerald-900 bg-emerald-50 px-2 py-0.5 rounded cursor-pointer"
                      >
                        <IconEye size={12} />
                        Lihat Struk
                      </button>
                    )}
                  </div>
                </div>
              )
            })}
          </div>

          <div className="pt-2 border-t border-amber-200/60 text-[11px] text-amber-800/90 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-1">
            <span className="inline-flex items-start gap-1.5">
              <Lightbulb size={14} className="shrink-0 text-amber-700 mt-0.5" />
              <span>
                <em>Prinsip Akuntansi:</em> Saldo aktif simpanan hanya akan bertambah/berkurang setelah Bendahara memvalidasi mutasi kas/rekening bank koperasi.
              </span>
            </span>
            <span className="font-semibold text-amber-950 shrink-0">
              Uang Anda tercatat aman dalam sistem.
            </span>
          </div>
        </div>
      )}

      {/* KPI Cards & Dynamic Jenis Simpanan Cards (Dibatasi + Lihat Semua) */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <span className="text-xs font-bold uppercase tracking-wider text-[#526158]">
            Ringkasan Saldo Simpanan ({jenisCardsData.length} Jenis Simpanan)
          </span>
          {jenisCardsData.length > MAX_VISIBLE_JENIS_CARDS && (
            <button
              type="button"
              onClick={() => setShowAllJenisCards((prev) => !prev)}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-white border border-[#DCE3DE] hover:border-[#09A46E] text-xs font-bold text-[#09A46E] shadow-2xs transition-all cursor-pointer"
            >
              {showAllJenisCards
                ? "Sembunyikan Sebagian ↑"
                : `Lihat Semua Jenis (${jenisCardsData.length}) ↓`}
            </button>
          )}
        </div>

        <div className={`grid grid-cols-1 sm:grid-cols-2 ${pendingDeposits.length > 0 ? 'lg:grid-cols-4' : 'lg:grid-cols-3'} gap-4 sm:gap-5`}>
          <StatCard
            label="Total Simpanan Sah"
            value={`Rp${summary.total.toLocaleString('id-ID')}`}
            subValue={
              pendingSummary.total > 0
                ? `Sah diverifikasi (Antrean: +Rp${pendingSummary.total.toLocaleString('id-ID')})`
                : "Seluruh simpanan telah diverifikasi Bendahara"
            }
            trend={
              pendingSummary.total > 0
                ? { text: `Antrean verifikasi: Rp${pendingSummary.total.toLocaleString('id-ID')}`, isPositive: false }
                : undefined
            }
            icon={<IconSavings size={22} />}
            variant="highlight"
          />

          {pendingDeposits.length > 0 && (
            <div className="p-5 sm:p-6 rounded-2xl bg-gradient-to-br from-amber-500/10 via-amber-50 to-orange-50/50 border-2 border-amber-300 shadow-xs flex flex-col justify-between relative overflow-hidden">
              <div className="flex items-center justify-between gap-2 mb-2">
                <span className="text-xs font-bold text-amber-950 uppercase tracking-wider flex items-center gap-1.5">
                  <span className="w-2 h-2 rounded-full bg-amber-500 animate-ping" />
                  Dana Dalam Antrean
                </span>
                <span className="px-2 py-0.5 rounded-full bg-amber-200 text-amber-950 font-bold text-[10px]">
                  {pendingDeposits.length} Pending
                </span>
              </div>

              <div>
                <div className="text-2xl sm:text-3xl font-extrabold text-amber-950 font-mono tracking-tight">
                  +Rp{pendingSummary.total.toLocaleString('id-ID')}
                </div>
                {pendingSummary.totalTarik > 0 && (
                  <div className="text-[11px] font-semibold text-rose-700 mt-0.5">
                    Antrean penarikan: -Rp{pendingSummary.totalTarik.toLocaleString('id-ID')}
                  </div>
                )}
              </div>

              <div className="mt-3 pt-2.5 border-t border-amber-200/80 flex items-center justify-between text-[11px]">
                <span className="text-amber-800 font-medium">Menunggu ACC Bendahara</span>
                <button
                  type="button"
                  onClick={() => setFilterType('PENDING')}
                  className="font-bold text-amber-900 hover:text-amber-950 underline cursor-pointer"
                >
                  Lihat Rincian →
                </button>
              </div>
            </div>
          )}

          {visibleJenisCards.map((item) => {
            if (item.code === 'POKOK') {
              return (
                <StatCard
                  key={item.id}
                  label={`${item.name} Sah`}
                  value={`Rp${item.amount.toLocaleString('id-ID')}`}
                  subValue={
                    isPokokLunas
                      ? 'Lunas Penuh (Sah)'
                      : item.pendingAmt > 0
                        ? `Sisa tagihan: Rp${remainingPokok.toLocaleString('id-ID')} (Antrean: Rp${item.pendingAmt.toLocaleString('id-ID')})`
                        : `Sisa yang harus dibayarkan: Rp${remainingPokok.toLocaleString('id-ID')}`
                  }
                  trend={
                    isPokokLunas
                      ? { text: `Lunas penuh (Target Rp${targetPokok.toLocaleString('id-ID')} terpenuhi)`, isPositive: true }
                      : item.pendingAmt > 0
                        ? { text: `Menunggu ACC: Rp${item.pendingAmt.toLocaleString('id-ID')}`, isPositive: true }
                        : { text: `Target kewajiban: Rp${targetPokok.toLocaleString('id-ID')}`, isPositive: false }
                  }
                  icon={<IconShield size={22} />}
                />
              )
            }

            if (item.code === 'WAJIB') {
              return (
                <StatCard
                  key={item.id}
                  label={`${item.name} Sah`}
                  value={`Rp${item.amount.toLocaleString('id-ID')}`}
                  subValue={
                    item.pendingAmt > 0
                      ? `Terverifikasi • Antrean: Rp${item.pendingAmt.toLocaleString('id-ID')}`
                      : `Setoran rutin Rp${monthlySavingsAmount.toLocaleString('id-ID')}/bulan`
                  }
                  trend={
                    item.pendingAmt > 0
                      ? { text: `Pending ACC: Rp${item.pendingAmt.toLocaleString('id-ID')}`, isPositive: true }
                      : undefined
                  }
                  icon={<IconTrendingUp size={22} />}
                />
              )
            }

            return (
              <StatCard
                key={item.id}
                label={`${item.name} Sah`}
                value={`Rp${item.amount.toLocaleString('id-ID')}`}
                subValue={
                  item.pendingAmt > 0
                    ? `${item.txCount} transaksi sah • Antrean: Rp${item.pendingAmt.toLocaleString('id-ID')}`
                    : `${item.txCount} transaksi terverifikasi`
                }
                trend={
                  item.pendingAmt > 0
                    ? { text: `Pending ACC: Rp${item.pendingAmt.toLocaleString('id-ID')}`, isPositive: true }
                    : undefined
                }
                icon={<IconSavings size={22} />}
              />
            )
          })}
        </div>

        {!showAllJenisCards && hiddenJenisCount > 0 && (
          <div className="flex justify-center pt-1">
            <button
              type="button"
              onClick={() => setShowAllJenisCards(true)}
              className="text-xs font-semibold text-[#526158] hover:text-[#09A46E] bg-[#F8FAF7] hover:bg-[#E8F7F1] px-4 py-1.5 rounded-full border border-[#DCE3DE] transition-colors cursor-pointer"
            >
              + Tampilkan {hiddenJenisCount} jenis simpanan lainnya ({jenisCardsData.slice(MAX_VISIBLE_JENIS_CARDS).map((j) => j.name).join(', ')})
            </button>
          </div>
        )}
      </div>

      {/* Daftar Riwayat Simpanan */}
      <div className="bg-white rounded-2xl p-6 sm:p-7 border border-[#DCE3DE] shadow-xs space-y-5">
        <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3 border-b border-[#F0F3EF] pb-4">
          <div>
            <h2 className="text-base font-bold text-[#17211C]">Buku Mutasi Simpanan Anda</h2>
            <p className="text-xs text-[#526158]">
              Catatan mutasi setor dan tarik simpanan pokok, wajib, dan sukarela anggota secara transparan.
            </p>
          </div>

          <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
            {/* Search */}
            <div className="relative">
              <IconSearch size={14} className="absolute left-3 top-2.5 text-[#7A857F]" />
              <input
                type="text"
                placeholder="Cari no. bukti / catatan / jenis..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="pl-8 pr-3 py-1.5 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none w-full sm:w-52"
              />
            </div>

            {/* Dynamic Filter Tabs */}
            <div className="inline-flex rounded-xl border border-[#DCE3DE] p-0.5 text-xs bg-[#F8FAF7] overflow-x-auto max-w-full">
              {filterOptions.map((opt) => (
                <button
                  key={opt.key}
                  onClick={() => setFilterType(opt.key)}
                  className={`px-3 py-1 rounded-lg cursor-pointer whitespace-nowrap transition-all ${filterType === opt.key ? 'bg-white font-semibold text-[#17211C] shadow-2xs' : 'text-[#7A857F]'
                    }`}
                >
                  {opt.label}
                </button>
              ))}
            </div>
          </div>
        </div>

        {filteredList.length === 0 ? (
          <EmptyState
            title="Belum Ada Riwayat Simpanan"
            description="Anda belum memiliki mutasi setoran untuk filter ini. Silakan klik tombol 'Setor Simpanan & Upload Bukti' untuk menambah simpanan Anda."
          />
        ) : (
          <>
            {/* Desktop Table View */}
            <div className="hidden sm:block overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead>
                  <tr className="border-b border-[#DCE3DE] text-xs text-[#7A857F] uppercase tracking-wider">
                    <th className="py-2.5 font-medium">Tanggal</th>
                    <th className="py-2.5 font-medium">No. Bukti</th>
                    <th className="py-2.5 font-medium">Jenis Simpanan</th>
                    <th className="py-2.5 font-medium">Metode</th>
                    <th className="py-2.5 font-medium">Status Verifikasi</th>
                    <th className="py-2.5 font-medium">Catatan / Bukti</th>
                    <th className="py-2.5 font-medium text-right">Nominal</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F0F3EF]">
                  {filteredList.map((s) => {
                    const isPending = s.status === 'PENDING_VERIFIKASI' || s.status === 'menunggu'
                    const isRejected = s.status === 'DITOLAK' || s.status === 'ditolak'
                    const isTarik = s.jenis_transaksi === 'tarik'
                    const amount = Number(s.amount || s.nominal || 0)
                    const ref = s.referenceNumber || s.nomor_referensi || '-'
                    const date = s.transactionDate || s.tanggal_pembayaran || '-'
                    const method = (s.paymentMethod || s.metode_pembayaran || 'TUNAI').replace('_', ' ')
                    const typeCode = getRowTypeCode(s)
                    const typeName = getRowTypeName(s)
                    return (
                      <tr
                        key={s.id || s.id_transaksi_simpanan}
                        className={`transition-colors ${isPending
                            ? 'bg-amber-50/70 border-l-4 border-l-amber-500 font-medium'
                            : 'hover:bg-[#F8FAF7]'
                          }`}
                      >
                        <td className="py-3 text-xs text-[#526158] whitespace-nowrap">
                          {date}
                        </td>
                        <td className="py-3 font-mono font-semibold text-xs text-[#17211C]">
                          {ref}
                        </td>
                        <td className="py-3">
                          <div className="flex flex-col gap-1 items-start">
                            <Badge
                              variant={getTypeBadgeVariant(typeCode)}
                              size="sm"
                            >
                              {typeName}
                            </Badge>
                            {isTarik ? (
                              <span className="inline-flex items-center text-[10px] font-semibold text-rose-700 bg-rose-50 px-1.5 py-0.5 rounded">
                                Penarikan
                              </span>
                            ) : (
                              <span className="inline-flex items-center text-[10px] font-semibold text-emerald-700 bg-emerald-50 px-1.5 py-0.5 rounded">
                                Setoran
                              </span>
                            )}
                          </div>
                        </td>
                        <td className="py-3 text-xs text-[#526158]">
                          {method}
                        </td>
                        <td className="py-3">
                          {isPending ? (
                            <div className="flex flex-col gap-0.5 items-start">
                              <Badge variant="warning" size="sm" className="animate-pulse">
                                Menunggu Verifikasi
                              </Badge>
                              <span className="inline-flex items-center gap-1 text-[10px] text-amber-800 font-semibold">
                                <IconClock size={11} />
                                <span>Antrean Bendahara</span>
                              </span>
                            </div>
                          ) : isRejected ? (
                            <Badge variant="danger" size="sm">
                              Ditolak
                            </Badge>
                          ) : (
                            <span className="inline-flex items-center text-[10px] font-semibold text-emerald-700 bg-emerald-50 px-1.5 py-0.5 rounded">
                              Setoran
                            </span>
                          )}
                        </div>
                      );
                    },
                  },
                  {
                    key: "metode",
                    header: "Metode",
                    render: (s) => (
                      <span className="text-xs text-[#526158]">
                        {(s.paymentMethod || s.metode_pembayaran || 'TUNAI').replace('_', ' ')}
                      </span>
                    ),
                  },
                  {
                    key: "status",
                    header: "Status Verifikasi",
                    render: (s) => {
                      const isPending = s.status === 'PENDING_VERIFIKASI' || s.status === 'menunggu';
                      const isRejected = s.status === 'DITOLAK' || s.status === 'ditolak';
                      return isPending ? (
                        <div className="flex flex-col gap-0.5 items-start">
                          <Badge variant="warning" size="sm" className="animate-pulse">
                            Menunggu Verifikasi
                          </Badge>
                          <span className="text-[10px] text-amber-800 font-semibold">
                            ⏳ Antrean Bendahara
                          </span>
                        </div>
                      ) : isRejected ? (
                        <Badge variant="danger" size="sm">
                          Ditolak
                        </Badge>
                      ) : (
                        <Badge variant="success" size="sm">
                          Terverifikasi
                        </Badge>
                      );
                    },
                  },
                  {
                    key: "catatan",
                    header: "Catatan / Bukti",
                    render: (s) => {
                      const typeCode = getRowTypeCode(s);
                      return (
                        <div className="flex items-center gap-2">
                          <span className="truncate max-w-[180px] text-xs text-[#526158]">
                            {s.notes || s.catatan || (typeCode === 'POKOK' ? 'Setoran awal anggota' : 'Setoran rutin')}
                          </span>
                          {(s.proofImageUrl || s.bukti_pembayaran) && (
                            <button
                              type="button"
                              onClick={() => setPreviewImageModal(s.proofImageUrl || s.bukti_pembayaran || null)}
                              className="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-700 bg-emerald-50 px-2 py-0.5 rounded-md hover:bg-emerald-100 cursor-pointer shrink-0"
                            >
                              <IconEye size={12} />
                              Bukti
                            </button>
                          )}
                        </div>
                      );
                    },
                  },
                  {
                    key: "nominal",
                    header: "Nominal",
                    align: "right",
                    render: (s) => {
                      const isPending = s.status === 'PENDING_VERIFIKASI' || s.status === 'menunggu';
                      const isTarik = s.jenis_transaksi === 'tarik';
                      const amount = Number(s.amount || s.nominal || 0);
                      return (
                        <div className={`font-mono font-bold text-sm text-right whitespace-nowrap ${isPending ? 'text-amber-800' : isTarik ? 'text-rose-600' : 'text-[#075D20]'
                          }`}>
                          <div>
                            {isTarik ? `-Rp${amount.toLocaleString('id-ID')}` : `+Rp${amount.toLocaleString('id-ID')}`}
                          </div>
                          {isPending && (
                            <span className="text-[10px] text-amber-700 font-sans block text-right font-medium">
                              (Tertahan di Antrean)
                            </span>
                          )}
                        </div>
                      );
                    },
                  },
                ]}
                rowKey={(s) => String(s.id || s.id_transaksi_simpanan)}
                pageSize={10}
                emptyTitle="Belum Ada Riwayat Simpanan"
              />
            </div>

            {/* Mobile Cards View */}
            <div className="sm:hidden space-y-3">
              {filteredList.map((s) => {
                const isPending = s.status === 'PENDING_VERIFIKASI' || s.status === 'menunggu'
                const isRejected = s.status === 'DITOLAK' || s.status === 'ditolak'
                const isTarik = s.jenis_transaksi === 'tarik'
                const amount = Number(s.amount || s.nominal || 0)
                const ref = s.referenceNumber || s.nomor_referensi || '-'
                const date = s.transactionDate || s.tanggal_pembayaran || '-'
                const method = (s.paymentMethod || s.metode_pembayaran || 'TUNAI').replace('_', ' ')
                const typeCode = getRowTypeCode(s)
                const typeName = getRowTypeName(s)
                return (
                  <div
                    key={s.id || s.id_transaksi_simpanan}
                    className={`p-4 rounded-xl border ${isPending
                      ? 'border-amber-300 bg-amber-50/80 border-l-4 border-l-amber-500 shadow-2xs'
                      : 'border-[#DCE3DE] bg-[#F8FAF7]/80'
                      } space-y-2`}
                  >
                    <div className="flex items-center justify-between">
                      <span className="font-mono font-bold text-xs text-[#17211C]">
                        {ref}
                      </span>
                      <div className="flex items-center gap-1">
                        <Badge
                          variant={getTypeBadgeVariant(typeCode)}
                          size="sm"
                        >
                          {typeName}
                        </Badge>
                        {isPending ? (
                          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-200 text-amber-900 border border-amber-300 animate-pulse">
                            <IconClock size={10} /> Pending
                          </span>
                        ) : isRejected ? (
                          <Badge variant="danger" size="sm">Ditolak</Badge>
                        ) : (
                          <Badge variant="success" size="sm">Sah</Badge>
                        )}
                      </div>
                    </div>
                    <div className="text-xs text-[#526158] flex justify-between items-center">
                      <div className="flex items-center gap-2">
                        <span>{s.notes || s.catatan || (isTarik ? 'Penarikan Simpanan' : 'Setoran Simpanan')}</span>
                        {isTarik && (
                          <span className="text-[10px] font-semibold text-rose-700 bg-rose-50 px-1 py-0.2 rounded">
                            Tarik
                          </span>
                        )}
                      </div>
                      {(s.proofImageUrl || s.bukti_pembayaran) && (
                        <button
                          type="button"
                          onClick={() => setPreviewImageModal(s.proofImageUrl || s.bukti_pembayaran || null)}
                          className="text-[11px] font-bold text-emerald-700 underline"
                        >
                          Lihat Struk
                        </button>
                      )}
                    </div>
                    <div className="pt-2 border-t border-[#DCE3DE]/60 flex items-center justify-between text-xs">
                      <span className="text-[11px] text-[#7A857F]">
                        {date} • {method}
                      </span>
                      <div className="text-right">
                        <span className={`font-mono font-bold text-sm block ${isPending
                          ? 'text-amber-800'
                          : isTarik
                            ? 'text-rose-600'
                            : 'text-[#075D20]'
                          }`}>
                          {isTarik ? `-Rp${amount.toLocaleString('id-ID')}` : `+Rp${amount.toLocaleString('id-ID')}`}
                        </span>
                        {isPending && (
                          <span className="text-[10px] text-amber-700 font-sans block">
                            (Antrean Verifikasi)
                          </span>
                        )}
                      </div>
                    </div>
                  </div>
                )
              })}
            </div>
          </>
        )}
      </div>

      {/* Modal Terpisah Komponen Setor Simpanan Dinamis */}
      {isDepositModalOpen && (
        <MemberDepositModal
          isOpen={isDepositModalOpen}
          onClose={() => setIsDepositModalOpen(false)}
          memberId={String(memberId)}
          memberName={memberName}
          memberProfile={memberProfile}
          paidPokokAmount={paidPokok}
          savingsHistory={memberSavingsHistory}
          jenisSimpananList={jenisSimpananList}
          savingsAccounts={mySavingsAccounts.length > 0 ? mySavingsAccounts : savingsAccounts}
          onSubmitDeposit={handleDepositSubmit}
        />
      )}

      {/* Modal Terpisah Komponen Penarikan Simpanan Sukarela/THR */}
      {isWithdrawModalOpen && (
        <MemberWithdrawModal
          isOpen={isWithdrawModalOpen}
          onClose={() => setIsWithdrawModalOpen(false)}
          memberId={String(memberId)}
          memberName={memberName}
          savingsHistory={memberSavingsHistory}
          jenisSimpananList={jenisSimpananList}
          savingsAccounts={mySavingsAccounts.length > 0 ? mySavingsAccounts : savingsAccounts}
          onSubmitWithdraw={handleWithdrawSubmit}
        />
      )}

      {/* Modal Preview Bukti Transfer Full Size */}
      <Modal
        isOpen={!!previewImageModal}
        onClose={() => setPreviewImageModal(null)}
        title="Bukti Struk Pembayaran"
        subtitle="Dokumen transaksi sah yang diunggah anggota"
      >
        <div className="space-y-4">
          <div className="max-h-[60vh] sm:max-h-[70vh] overflow-auto rounded-xl border border-[#DCE3DE] bg-stone-100 p-2 flex items-center justify-center">
            <pre
              style={{
                background: "#1e1e1e",
                color: "#d4d4d4",
                padding: "16px",
                borderRadius: "8px",
                overflow: "auto",
                whiteSpace: "pre-wrap",
                maxHeight: "400px",
              }}
            >
              {JSON.stringify(previewImageModal, null, 2)}
            </pre>
            {previewImageModal && (

              <img
                src={resolveImageUrl(previewImageModal)}
                alt="Bukti Pembayaran Penuh"
                className="max-w-full max-h-[50vh] sm:max-h-[60vh] object-contain rounded-lg"
                onError={(e) => {
                  (e.target as HTMLImageElement).src = DEFAULT_IMAGE_FALLBACK;
                }}
              />
            )}
          </div>
          <div className="flex items-center justify-between gap-2">
            {previewImageModal && (
              <a
                href={resolveImageUrl(previewImageModal)}
                target="_blank"
                rel="noreferrer"
                className="text-xs font-bold text-[#09A46E] hover:underline inline-flex items-center gap-1"
              >
                <span>Buka Gambar Penuh</span>
                <span>↗</span>
              </a>
            )}
            <Button variant="secondary" size="sm" onClick={() => setPreviewImageModal(null)} className="w-full sm:w-auto">
              Tutup Pratinjau
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  )
}

export default MemberSavingsPage
