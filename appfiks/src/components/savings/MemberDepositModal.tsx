
import React, { useEffect, useMemo, useState } from 'react'
import { Banknote, CheckCircle2, Clock, Download, MapPin, QrCode } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { useAppSelector } from '@/store/hooks'
import { COOPERATIVE_RULES } from '@/config/constants/rules'
import { usePaymentQris } from '@/hooks/usePaymentQris'
import type { JenisSimpanan } from '@/services/api/simpananApi'
import type { SimpananAccount } from '@/types/cooperative-modules'
import {
  blobToDataUrl,
  compressImageFile,
  DEFAULT_MAX_IMAGE_BYTES,
} from '@/utils/imageCompressor'

export interface MemberDepositModalProps {
  isOpen: boolean
  onClose: () => void
  memberId: string
  memberName: string
  memberProfile?: any
  paidPokokAmount?: number
  savingsHistory?: any[]
  jenisSimpananList: JenisSimpanan[]
  savingsAccounts: SimpananAccount[]
  onSubmitDeposit: (data: {
    type: string
    amount: number
    paymentMethod: 'QRIS' | 'TUNAI'
    proofImage?: File | string
    notes?: string
    id_jenis_simpanan?: number | string
    id_simpanan?: number | string
  }) => Promise<void>
}

export const MemberDepositModal: React.FC<MemberDepositModalProps> = ({
  isOpen,
  onClose,
  memberId,
  memberProfile,
  paidPokokAmount,
  savingsHistory,
  jenisSimpananList,
  savingsAccounts,
  onSubmitDeposit,
}) => {
  const redStoreSavings = useAppSelector((state) => state.simpanan.allItems)
  const currentUser = useAppSelector((state) => state.autentikasi.currentUser)
  const { paymentInfo, downloadQris } = usePaymentQris()

  const availableTypes = useMemo<JenisSimpanan[]>(() => {
    if (jenisSimpananList && jenisSimpananList.length > 0) return jenisSimpananList
    return [
      { id_jenis_simpanan: 2, kode: 'WAJIB', nama: 'Simpanan Wajib', deskripsi: null, nominal_standar: 50_000, minimal_setoran: 50_000, wajib_dibayar: true, status_aktif: true },
      { id_jenis_simpanan: 3, kode: 'SUKARELA', nama: 'Simpanan Sukarela', deskripsi: null, nominal_standar: 0, minimal_setoran: 5_000, wajib_dibayar: false, status_aktif: true },
      { id_jenis_simpanan: 1, kode: 'POKOK', nama: 'Simpanan Pokok', deskripsi: null, nominal_standar: 1_000_000, minimal_setoran: 5_000, wajib_dibayar: true, status_aktif: true },
    ]
  }, [jenisSimpananList])

  const [depositType, setDepositType] = useState<string>('WAJIB')
  const [depositMonths, setDepositMonths] = useState(1)
  const [customAmount, setCustomAmount] = useState<number>(50_000)
  const [pokokAmount, setPokokAmount] = useState<number>(100_000)
  const [paymentMethod, setPaymentMethod] = useState<'QRIS' | 'TUNAI'>('QRIS')
  const [proofFile, setProofFile] = useState<File | null>(null)
  const [proofImage, setProofImage] = useState<string>('')
  const [depositNotes, setDepositNotes] = useState<string>('')
  const [isSubmitting, setIsSubmitting] = useState(false)

  const jenisWajib = availableTypes.find((j) => (j.kode || '').toUpperCase() === 'WAJIB')
  const jenisPokok = availableTypes.find((j) => (j.kode || '').toUpperCase() === 'POKOK')
  const selectedJenis = availableTypes.find(
    (j) => (j.kode || '').toUpperCase() === depositType.toUpperCase()
  )

  const monthlySavingsAmount = Number(jenisWajib?.nominal_standar) || COOPERATIVE_RULES.MONTHLY_SAVINGS || 50_000
  const pokokFullAmount = Number(jenisPokok?.nominal_standar) || 1_000_000
  const minPokokSetting = Number(jenisPokok?.minimal_setoran) > 0 ? Number(jenisPokok?.minimal_setoran) : 5_000
  const initialPokokSetting = Math.min(100_000, pokokFullAmount)

  // Helper status simpanan (prinsip: uang belum di-ACC, saldo/tagihan utama jangan disentuh)
  const isVerifiedStatus = (status: string) => {
    const s = String(status || '').toLowerCase()
    return ['diterima', 'terverifikasi', 'confirmed', 'verified', 'accepted'].includes(s)
  }

  const isPendingStatus = (status: string) => {
    const s = String(status || '').toLowerCase()
    return ['menunggu', 'pending', 'pending_verifikasi'].includes(s)
  }

  // Perhitungan Simpanan Pokok yang SAH diverifikasi dan yang PENDING dalam antrean
  const { verifiedPaidPokok, pendingPaidPokok } = useMemo(() => {
    const list = savingsHistory && savingsHistory.length > 0 ? savingsHistory : redStoreSavings
    const targetMid = String(memberId || memberProfile?.id || memberProfile?.id_anggota || currentUser.memberId || currentUser.anggota?.id_anggota || '')
    const targetUid = currentUser.id ? String(currentUser.id) : ''

    let verified = 0
    let pending = 0

    list.forEach((s: any) => {
      const sMid = String(s.memberId ?? s.id_anggota ?? '')
      const match =
        sMid === targetMid ||
        (targetUid && sMid === targetUid)
      if (!match && targetMid) return

      const typeCode = String(
        s.simpanan?.jenis_simpanan?.kode ||
        s.simpanan?.jenisSimpanan?.kode ||
        s.tipe ||
        s.type ||
        s.jenis_simpanan ||
        ''
      ).toUpperCase()
      const isPokok = typeCode === 'POKOK' || Number(s.id_jenis_simpanan) === 1
      if (!isPokok) return

      const status = String(s.status || '')
      const amt = Number(s.amount || s.nominal || 0)
      const isTarik = s.jenis_transaksi === 'tarik'

      if (isVerifiedStatus(status)) {
        verified += isTarik ? -amt : amt
      } else if (isPendingStatus(status) && !isTarik) {
        pending += amt
      }
    })

    return {
      verifiedPaidPokok: Math.max(0, verified),
      pendingPaidPokok: Math.max(0, pending),
    }
  }, [savingsHistory, redStoreSavings, memberId, memberProfile, currentUser])

  const paidPokok = useMemo(() => {
    const fromProps = Number(paidPokokAmount ?? 0)
    const fromProfile = Number(
      memberProfile?.total_simpanan_pokok ??
      memberProfile?.basicSavingsPaid ??
      memberProfile?.simpanan_pokok ??
      currentUser?.anggota?.total_simpanan_pokok ??
      0
    )
    return Math.max(fromProps, verifiedPaidPokok, fromProfile)
  }, [paidPokokAmount, verifiedPaidPokok, memberProfile, currentUser])

  // Sisa kewajiban resmi Simpanan Pokok (hanya berkurang jika transaksi disetujui / sah)
  const remainingPokok = Math.max(0, pokokFullAmount - paidPokok)
  // Batas maksimal setoran baru untuk mencegah overpay terhadap batas Rp1.000.000
  const maxAllowedPokokDeposit = Math.max(0, remainingPokok - pendingPaidPokok)

  useEffect(() => {
    if (isOpen) {
      if (maxAllowedPokokDeposit > 0) {
        const defaultAmount = paidPokok === 0
          ? Math.min(initialPokokSetting, maxAllowedPokokDeposit)
          : Math.min(Math.max(minPokokSetting, 50_000), maxAllowedPokokDeposit)
        setPokokAmount(defaultAmount)
      } else {
        setPokokAmount(0)
      }
    }
  }, [isOpen, maxAllowedPokokDeposit, paidPokok, initialPokokSetting, minPokokSetting])

  const handleFileUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    if (!file) return

    if (!file.type.startsWith('image/') || file.type === 'image/svg+xml') {
      alert('Format bukti pembayaran harus berupa gambar (JPG, PNG, atau WEBP).')
      return
    }

    const compressed = await compressImageFile(file, {
      maxDimension: 1600,
      maxBytes: DEFAULT_MAX_IMAGE_BYTES,
      quality: 0.82,
    })
    setProofFile(compressed)
    try {
      const dataUrl = await blobToDataUrl(compressed)
      setProofImage(dataUrl)
    } catch {
      const reader = new FileReader()
      reader.onloadend = () => {
        setProofImage(reader.result as string)
      }
      reader.readAsDataURL(compressed)
    }
  }

  const getComputedAmount = () => {
    const upper = depositType.toUpperCase()
    if (upper === 'WAJIB') return depositMonths * monthlySavingsAmount
    if (upper === 'POKOK') return Math.min(pokokAmount, maxAllowedPokokDeposit)
    return customAmount
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    const nominal = getComputedAmount()
    const upper = depositType.toUpperCase()

    if (nominal <= 0) {
      alert('Mohon tentukan nominal setoran yang valid.')
      return
    }

    if (upper === 'POKOK') {
      if (remainingPokok <= 0) {
        alert('Simpanan Pokok Anda sudah lunas penuh.')
        return
      }
      if (maxAllowedPokokDeposit <= 0 && pendingPaidPokok > 0) {
        alert(`Seluruh sisa kewajiban Simpanan Pokok Anda (Rp${pendingPaidPokok.toLocaleString('id-ID')}) sedang dalam antrean verifikasi Bendahara. Mohon tunggu verifikasi selesai sebelum mengajukan setoran baru.`)
        return
      }
      const minSpRequired = paidPokok === 0
        ? Math.min(initialPokokSetting, maxAllowedPokokDeposit)
        : Math.min(minPokokSetting, maxAllowedPokokDeposit)

      if (nominal < minSpRequired) {
        alert(`Minimal pembayaran Simpanan Pokok adalah Rp${minSpRequired.toLocaleString('id-ID')}.`)
        return
      }
      if (nominal > maxAllowedPokokDeposit) {
        alert(`Nominal melebihi batas pengajuan yang diizinkan (Maksimal Rp${maxAllowedPokokDeposit.toLocaleString('id-ID')}${pendingPaidPokok > 0 ? ` karena terdapat Rp${pendingPaidPokok.toLocaleString('id-ID')} dalam antrean verifikasi` : ''}).`)
        return
      }
    }

    if (upper !== 'POKOK' && upper !== 'WAJIB') {
      const minSetor = Number(selectedJenis?.minimal_setoran ?? 0) > 0 ? Number(selectedJenis?.minimal_setoran) : 500
      if (nominal < minSetor) {
        alert(`Minimal setoran untuk ${selectedJenis?.nama || depositType} adalah Rp${minSetor.toLocaleString('id-ID')}.`)
        return
      }
    }

    // Pembulatan ke kelipatan Rp 500 perak jika ada pecahan
    const roundedNominal = Math.round(nominal / 500) * 500

    if (paymentMethod === 'QRIS' && !proofFile && !proofImage) {
      alert('Mohon unggah foto / tangkapan layar bukti pembayaran QRIS terlebih dahulu.')
      return
    }

    const idJenisSimpanan = selectedJenis ? selectedJenis.id_jenis_simpanan : undefined

    const matchedAccount = savingsAccounts.find(
      (acc) =>
        String(acc.savingsTypeId) === String(idJenisSimpanan) ||
        String(acc.id_jenis_simpanan) === String(idJenisSimpanan)
    )
    const idSimpanan = matchedAccount?.id || matchedAccount?.id_simpanan

    setIsSubmitting(true)
    try {
      await onSubmitDeposit({
        type: depositType,
        amount: roundedNominal,
        paymentMethod,
        proofImage: proofFile || proofImage,
        notes: depositNotes || `Setoran ${selectedJenis?.nama || depositType} via ${paymentMethod}`,
        id_jenis_simpanan: idJenisSimpanan,
        id_simpanan: idSimpanan,
      })
      setProofFile(null)
      setProofImage('')
      setDepositNotes('')
      onClose()
    } catch (err: any) {
      alert(err.message || 'Gagal mengirim bukti setoran.')
    } finally {
      setIsSubmitting(false)
    }
  }

  return (
    <Modal
      isOpen={isOpen}
      onClose={onClose}
      title="Form Setor Simpanan & Pembayaran"
      subtitle="Pengajuan setoran simpanan anggota (menunggu verifikasi Bendahara/Ketua)"
      maxWidth="lg"
    >
      <form onSubmit={handleSubmit} className="space-y-4">
        <div>
          <label className="block text-xs font-semibold text-[#17211C] mb-1.5">
            Pilih Jenis Simpanan:
          </label>
          <div className="grid grid-cols-2 sm:grid-cols-3 gap-1.5 sm:gap-2">
            {availableTypes.map((j) => {
              const code = (j.kode || '').toUpperCase()
              const isSelected = depositType.toUpperCase() === code
              return (
                <button
                  key={j.id_jenis_simpanan || code}
                  type="button"
                  onClick={() => {
                    setDepositType(code)
                    if (Number(j.nominal_standar) > 0 && code !== 'WAJIB' && code !== 'POKOK') {
                      setCustomAmount(Number(j.nominal_standar))
                    }
                  }}
                  className={`py-2 px-2 sm:px-3 rounded-xl text-[11px] sm:text-xs font-semibold border cursor-pointer transition-all text-center leading-tight ${
                    isSelected
                      ? 'border-[#09A46E] bg-emerald-50 text-[#09A46E] font-bold shadow-xs'
                      : 'border-[#DCE3DE] text-[#526158] hover:bg-[#F8FAF7]'
                  }`}
                >
                  {j.nama || code}
                </button>
              )
            })}
          </div>
        </div>

        {depositType.toUpperCase() === 'WAJIB' && (
          <div>
            <label className="block text-xs font-semibold text-[#17211C] mb-1.5">
              Jumlah Bulan yang Ingin Dibayarkan (Rp{monthlySavingsAmount.toLocaleString('id-ID')}/bln):
            </label>
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
              {[1, 3, 6, 12].map((m) => (
                <button
                  key={m}
                  type="button"
                  onClick={() => setDepositMonths(m)}
                  className={`py-2 px-2.5 rounded-xl border cursor-pointer transition-all text-center ${
                    depositMonths === m
                      ? 'border-[#075D20] bg-emerald-50 text-[#075D20] font-bold shadow-xs'
                      : 'border-[#DCE3DE] text-[#526158] hover:bg-stone-50'
                  }`}
                >
                  <div className="text-xs font-bold">{m} Bulan</div>
                  <div className="text-[10px] opacity-80 mt-0.5">
                    Rp{(m * monthlySavingsAmount).toLocaleString('id-ID')}
                  </div>
                </button>
              ))}
            </div>
          </div>
        )}

        {depositType.toUpperCase() !== 'WAJIB' && depositType.toUpperCase() !== 'POKOK' && (
          <div>
            <div className="flex items-center justify-between mb-1">
              <label className="text-xs font-semibold text-[#17211C]">
                Nominal {selectedJenis?.nama || depositType} (Rupiah):
              </label>
              {Number(selectedJenis?.minimal_setoran ?? 0) > 0 && (
                <span className="text-[11px] text-[#09A46E] font-medium">
                  Min: Rp{Number(selectedJenis?.minimal_setoran).toLocaleString('id-ID')}
                </span>
              )}
            </div>
            <div className="relative">
              <span className="absolute left-3 top-2.5 text-sm font-bold text-[#7A857F]">Rp</span>
              <input
                type="number"
                min={Number(selectedJenis?.minimal_setoran ?? 1000) > 0 ? Number(selectedJenis?.minimal_setoran) : 500}
                step={500}
                value={customAmount}
                onChange={(e) => setCustomAmount(Number(e.target.value))}
                className="w-full pl-10 pr-4 py-2.5 text-sm rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none font-bold font-mono"
                required
              />
            </div>
            <p className="text-[11px] text-[#7A857F] mt-1">
              Setoran minimum Rp{Number(selectedJenis?.minimal_setoran ?? 1000).toLocaleString('id-ID')} (kelipatan Rp500).
            </p>
          </div>
        )}

        {depositType.toUpperCase() === 'POKOK' && (
          <div className="p-3.5 rounded-xl bg-emerald-50/70 border border-emerald-200/80 text-xs text-[#17211C] space-y-3">
            <div className="flex items-center justify-between">
              <span className="font-bold text-[#064E3B]">Kewajiban Simpanan Pokok:</span>
              <span className="font-bold text-xs text-stone-700">
                Sah Terverifikasi: Rp{paidPokok.toLocaleString('id-ID')} / Rp{pokokFullAmount.toLocaleString('id-ID')}
              </span>
            </div>

            {/* Kotak Info Antrean Verifikasi Jika Ada */}
            {pendingPaidPokok > 0 && (
              <div className="p-3 rounded-lg bg-amber-50 border border-amber-200 text-amber-900 space-y-1">
                <div className="flex items-center gap-1.5 font-bold text-amber-950">
                  <Clock className="w-3.5 h-3.5 text-amber-700 shrink-0" />
                  <span>Setoran Sedang Menunggu Verifikasi Bendahara</span>
                </div>
                <p className="text-[11px] leading-relaxed text-amber-800">
                  Terdapat setoran sebesar <strong>Rp{pendingPaidPokok.toLocaleString('id-ID')}</strong> dalam proses verifikasi. Sisa kewajiban resmi Anda tetap <strong>Rp{remainingPokok.toLocaleString('id-ID')}</strong> hingga setoran disetujui, dan batas pengajuan tambahan saat ini adalah <strong>Rp{maxAllowedPokokDeposit.toLocaleString('id-ID')}</strong> agar tidak melampaui target.
                </p>
              </div>
            )}

            {remainingPokok <= 0 ? (
              <div className="p-3 rounded-lg bg-emerald-100 text-[#064E3B] font-bold text-xs flex items-center justify-center gap-1.5 border border-emerald-300">
                <CheckCircle2 className="w-4 h-4 text-[#09A46E] shrink-0" />
                <span>
                  Simpanan Pokok Anda telah lunas penuh (Rp{pokokFullAmount.toLocaleString('id-ID')}). Tidak ada sisa tagihan Simpanan Pokok.
                </span>
              </div>
            ) : maxAllowedPokokDeposit <= 0 ? (
              <div className="p-3 rounded-lg bg-amber-100 text-amber-900 font-bold text-xs flex items-center justify-center gap-1.5 border border-amber-300">
                <Clock className="w-4 h-4 text-amber-700 shrink-0" />
                <span>
                  Seluruh sisa kewajiban Simpanan Pokok Anda (Rp{pendingPaidPokok.toLocaleString('id-ID')}) telah diajukan dan sedang menunggu verifikasi Bendahara. Anda tidak perlu menyetor lagi.
                </span>
              </div>
            ) : (
              <>
                <div>
                  <div className="flex items-center justify-between mb-1.5">
                    <label className="text-xs font-semibold text-[#17211C]">
                      Nominal Setoran (Maksimal: Rp{maxAllowedPokokDeposit.toLocaleString('id-ID')}):
                    </label>
                    <button
                      type="button"
                      onClick={() => setPokokAmount(maxAllowedPokokDeposit)}
                      className="text-[11px] font-bold text-emerald-800 hover:text-emerald-950 underline cursor-pointer"
                    >
                      Bayar Maksimal (Rp{maxAllowedPokokDeposit.toLocaleString('id-ID')})
                    </button>
                  </div>
                  <div className="relative">
                    <span className="absolute left-3 top-2.5 text-sm font-bold text-[#7A857F]">
                      Rp
                    </span>
                    <input
                      type="number"
                      min={paidPokok === 0 ? Math.min(initialPokokSetting, maxAllowedPokokDeposit) : Math.min(minPokokSetting, maxAllowedPokokDeposit)}
                      max={maxAllowedPokokDeposit}
                      step={500}
                      value={pokokAmount || ''}
                      onChange={(e) => {
                        const val = Number(e.target.value)
                        setPokokAmount(Math.min(maxAllowedPokokDeposit, Math.max(0, val)))
                      }}
                      className="w-full pl-10 pr-4 py-2.5 text-sm rounded-xl border border-emerald-300 bg-white focus:border-[#09A46E] focus:outline-none font-bold tabular-nums text-[#064E3B]"
                      required
                    />
                  </div>
                </div>
                <div className="flex items-center justify-between text-[11px] text-[#526158]">
                  <span>
                    Sisa kewajiban sah: <strong className="text-emerald-800 font-mono">Rp{remainingPokok.toLocaleString('id-ID')}</strong>
                  </span>
                  <span>Maksimal pengajuan: Rp{maxAllowedPokokDeposit.toLocaleString('id-ID')}</span>
                </div>
              </>
            )}
          </div>
        )}

        <div>
          <label className="block text-xs font-semibold text-[#17211C] mb-1.5">
            Pilihan Metode Pembayaran:
          </label>
          <div className="grid grid-cols-2 gap-2 sm:gap-3">
            <button
              type="button"
              onClick={() => setPaymentMethod('QRIS')}
              className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                paymentMethod === 'QRIS'
                  ? 'border-[#09A46E] bg-emerald-50 text-[#09A46E] font-bold shadow-xs'
                  : 'border-[#DCE3DE] bg-white text-[#526158] hover:bg-[#F8FAF7]'
              }`}
            >
              <div className="text-xs font-bold flex items-center gap-1.5">
                <QrCode className="w-4 h-4 shrink-0" />
                <span>QRIS Dinamis</span>
              </div>
              <div className="text-[10px] text-[#7A857F] mt-0.5 font-normal">
                m-Banking & e-Wallet
              </div>
            </button>
            <button
              type="button"
              onClick={() => setPaymentMethod('TUNAI')}
              className={`p-3 rounded-xl border text-left cursor-pointer transition-all ${
                paymentMethod === 'TUNAI'
                  ? 'border-[#09A46E] bg-emerald-50 text-[#09A46E] font-bold shadow-xs'
                  : 'border-[#DCE3DE] bg-white text-[#526158] hover:bg-[#F8FAF7]'
              }`}
            >
              <div className="text-xs font-bold flex items-center gap-1.5">
                <Banknote className="w-4 h-4 shrink-0" />
                <span>Setor Tunai</span>
              </div>
              <div className="text-[10px] text-[#7A857F] mt-0.5 font-normal">
                Sekretariat Koperasi
              </div>
            </button>
          </div>
        </div>

        {paymentMethod === 'QRIS' && (
          <div className="p-3.5 sm:p-4 rounded-xl bg-stone-50 border border-stone-200 text-center space-y-2.5 text-xs">
            <div className="font-bold text-[#17211C]">Pindai Kode QRIS Koperasi:</div>
            <div className="w-40 h-40 sm:w-44 sm:h-44 mx-auto bg-white p-2.5 rounded-xl border border-[#DCE3DE] flex flex-col items-center justify-center shadow-2xs">
              <img
                src={paymentInfo.qris_image_url}
                alt="QRIS Setoran Koperasi"
                className="w-full h-full object-contain"
                onError={(e) => {
                  (e.target as HTMLImageElement).src =
                    'https://api.qrserver.com/v1/create-qr-code/?size=150x150&data=KOPERASI-SETORAN-QRIS';
                }}
              />
            </div>
            <div className="text-[11px] font-bold text-emerald-800">
              {paymentInfo.atas_nama}
            </div>
            <p className="text-[11px] text-[#526158] max-w-sm mx-auto leading-relaxed">
              Dapat dipindai menggunakan m-Banking (BCA, BRI, Mandiri, BNI) atau dompet digital (GoPay, OVO, ShopeePay, DANA).
            </p>
            <div>
              <button
                type="button"
                onClick={() => void downloadQris(`qris-setoran-${depositType.toLowerCase()}.png`)}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-emerald-700 hover:bg-emerald-800 text-white font-bold text-xs transition-all shadow-xs cursor-pointer"
              >
                <Download className="w-3.5 h-3.5 shrink-0" />
                <span>Unduh Gambar QRIS</span>
              </button>
            </div>
          </div>
        )}

        {paymentMethod === 'TUNAI' && (
          <div className="p-3.5 sm:p-4 rounded-xl bg-amber-50 border border-amber-200 text-amber-950 text-xs space-y-1.5">
            <div className="font-bold flex items-center gap-1.5">
              <MapPin className="w-4 h-4 text-amber-700 shrink-0" />
              <span>Setoran Tunai Langsung di Kantor Koperasi:</span>
            </div>
            <p className="text-[11px] leading-relaxed text-amber-900">
              Silakan datang ke Sekretariat Koperasi. Serahkan uang tunai kepada Bendahara untuk pencetakan bukti kuitansi fisik sah.
            </p>
          </div>
        )}

        {paymentMethod === 'QRIS' && (
          <div>
            <label className="block text-xs font-semibold text-[#17211C] mb-1">
              Unggah Bukti Struk / Screenshot QRIS: *
            </label>
            <input
              type="file"
              accept="image/*"
              onChange={handleFileUpload}
              className="w-full text-xs text-[#526158] file:mr-3 file:py-2 file:px-3 file:rounded-xl file:border-0 file:text-xs file:font-semibold file:bg-emerald-50 file:text-emerald-800 hover:file:bg-emerald-100 cursor-pointer"
              required
            />
            {proofImage && (
              <div className="mt-2.5 p-2 rounded-xl bg-stone-50 border border-[#DCE3DE] inline-flex items-center gap-3">
                <img
                  src={proofImage}
                  alt="Pratinjau Bukti"
                  className="h-14 w-14 sm:h-16 sm:w-16 object-cover rounded-lg border border-[#DCE3DE]"
                />
                <div>
                  <span className="text-xs font-bold text-emerald-800 inline-flex items-center gap-1">
                    <CheckCircle2 className="w-3.5 h-3.5 text-emerald-700 shrink-0" />
                    <span>Bukti Siap Diunggah</span>
                  </span>
                  <span className="text-[10px] text-[#7A857F]">
                    Pastikan nominal dan tanggal transaksi terlihat jelas.
                  </span>
                </div>
              </div>
            )}
          </div>
        )}

        <div>
          <label className="block text-xs font-semibold text-[#17211C] mb-1">
            Catatan Pengirim (Opsional):
          </label>
          <input
            type="text"
            placeholder={
              paymentMethod === 'QRIS'
                ? 'Contoh: QRIS via BCA a.n. Siti'
                : 'Contoh: Setoran tunai titip Bendahara'
            }
            value={depositNotes}
            onChange={(e) => setDepositNotes(e.target.value)}
            className="w-full px-3.5 py-2 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#075D20] focus:outline-none"
          />
        </div>

        <div className="p-3 sm:p-3.5 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] flex items-center justify-between">
          <span className="text-xs font-semibold text-[#526158]">
            {paymentMethod === 'QRIS'
              ? 'Total yang Harus Dipindai (QRIS):'
              : 'Total Setoran Tunai:'}
          </span>
          <span className="text-base font-mono font-bold text-[#075D20]">
            Rp{getComputedAmount().toLocaleString('id-ID')}
          </span>
        </div>

        <div className="flex flex-col-reverse sm:flex-row justify-end gap-2 pt-2 border-t border-[#F0F3EF]">
          <Button
            variant="secondary"
            size="sm"
            type="button"
            onClick={onClose}
            disabled={isSubmitting}
            className="w-full sm:w-auto"
          >
            Batal
          </Button>
          <Button
            variant="primary"
            size="sm"
            type="submit"
            disabled={isSubmitting || (depositType.toUpperCase() === 'POKOK' && (remainingPokok <= 0 || maxAllowedPokokDeposit <= 0))}
            loading={isSubmitting}
            loadingText="Mengirim Bukti..."
            className="w-full sm:w-auto"
          >
            {paymentMethod === 'TUNAI'
              ? 'Konfirmasi Setoran Tunai'
              : 'Kirim Bukti Pembayaran QRIS'}
          </Button>
        </div>
      </form>
    </Modal>
  )
}
