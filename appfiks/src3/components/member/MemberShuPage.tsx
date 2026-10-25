import { useMemo } from 'react'
import { useNavigate } from 'react-router-dom'
import { ArrowLeft, CalendarClock, Coins, FileText, Info, Wallet } from 'lucide-react'
import { useAuth } from '@/context/AuthContext'
import { useAppSelector } from '@/store/hooks'
import { formatRupiah } from '@/services/accountingCalculations'
import { WorkspaceHeader, MetricCard, SectionCard, StatusPill, tableCellClass, tableHeadClass, EmptyTableRow } from '@/components/admin/WorkspaceUI'

function dateLabel(value: string) {
  const date = new Date(`${value}T00:00:00`)
  return Number.isNaN(date.getTime()) ? value : new Intl.DateTimeFormat('id-ID', { day: '2-digit', month: 'long', year: 'numeric' }).format(date)
}

export default function MemberShuPage({ historyOnly = false }: { historyOnly?: boolean }) {
  const { user } = useAuth()
  const navigate = useNavigate()
  const shu = useAppSelector((state) => state.shu)
  const row = useMemo(() => shu.memberRows.find((item) => (user?.memberId && item.memberId === user.memberId) || item.memberName.toLowerCase() === user?.name.toLowerCase()), [shu.memberRows, user])
  const currentCalculationId = shu.calculations[0]?.id
  const recipient = useMemo(() => {
    const matchesMember = (item: (typeof shu.recipients)[number]) => (row && item.nameSnapshot.toLowerCase() === row.memberName.toLowerCase()) || (user?.memberId && item.memberId === user.memberId)
    return shu.recipients.find((item) => item.calculationId === currentCalculationId && matchesMember(item)) ?? shu.recipients.find(matchesMember)
  }, [shu.recipients, currentCalculationId, row, user])
  const payments = useMemo(() => shu.payments.filter((payment) => recipient && payment.recipientResultId === recipient.id && payment.status === 'COMPLETED').sort((a, b) => b.paymentDate.localeCompare(a.paymentDate)), [shu.payments, recipient])
  const paidTotal = payments.reduce((sum, payment) => sum + payment.amount, 0)
  const gross = row?.totalShu ?? recipient?.grossShu ?? 0
  const deduction = recipient?.totalDeductions ?? 0
  const net = recipient?.netShu ?? Math.max(0, gross - deduction)
  const outstanding = Math.max(0, net - paidTotal)
  const title = historyOnly ? 'Riwayat Pembayaran SHU' : 'Sisa Hasil Usaha (SHU) Saya'

  return <div className="space-y-5">
    <WorkspaceHeader eyebrow="Portal Anggota" title={title} description={historyOnly ? 'Lihat pembayaran SHU yang telah dicatat bendahara beserta sisa hak yang belum dibayarkan.' : 'Ringkasan hak SHU tahun buku 2026 berdasarkan data simulasi yang tercatat pada sistem.'} actions={<button type="button" onClick={() => navigate(historyOnly ? '/anggota/shu' : '/anggota/shu/riwayat')} className="inline-flex items-center gap-2 rounded-xl border border-[#DCE3DE] bg-white px-3.5 py-2.5 text-xs font-bold text-[#334238] hover:bg-[#F8FAF7]">{historyOnly ? <ArrowLeft size={14} /> : <CalendarClock size={14} />}{historyOnly ? 'Ringkasan SHU' : 'Riwayat pembayaran'}</button>} />
    {!row && !recipient ? <div className="rounded-2xl border border-amber-200 bg-amber-50 p-5 text-sm leading-6 text-amber-950"><div className="flex items-start gap-3"><Info size={18} className="mt-0.5 shrink-0" /><div><p className="font-bold">Data SHU belum tersedia</p><p className="mt-1">Belum ada hasil SHU yang dikaitkan dengan akun ini. Setelah perhitungan SHU disetujui dan penerima dikaitkan dengan data anggota, ringkasan akan muncul di sini.</p></div></div></div> : <>
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <MetricCard label="SHU bruto" value={formatRupiah(gross)} note="Hak sebelum potongan" />
        <MetricCard label="Potongan tercatat" value={formatRupiah(deduction)} note="Sesuai simulasi aturan potongan" tone="amber" />
        <MetricCard label="Hak bersih" value={formatRupiah(net)} note="Hak setelah potongan" tone="blue" />
        <MetricCard label="Sisa belum dibayar" value={formatRupiah(outstanding)} note={`Sudah dibayar ${formatRupiah(paidTotal)}`} tone={outstanding > 0 ? 'amber' : 'green'} />
      </div>
      {!historyOnly && <SectionCard title="Rincian dasar perhitungan" description="Perincian hak anggota untuk tahun buku 2026. Nilai pada halaman ini merupakan simulasi, bukan data keuangan aktual.">
        <div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Komponen</th><th className={`${tableHeadClass} text-right`}>Basis / nilai</th><th className={`${tableHeadClass} text-right`}>Hak SHU</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">
          <tr><td className={tableCellClass}><span className="font-semibold">Simpanan</span><span className="mt-1 block text-[10px] text-[#7A857F]">Simpanan pokok + simpanan wajib</span></td><td className={`${tableCellClass} text-right`}>{formatRupiah(row?.jumlahSimpanan ?? recipient?.totalSavingsSnapshot ?? 0)}</td><td className={`${tableCellClass} text-right font-semibold`}>{formatRupiah(row?.shuSimpanan ?? 0)}</td></tr>
          <tr><td className={tableCellClass}><span className="font-semibold">Jasa pinjaman</span><span className="mt-1 block text-[10px] text-[#7A857F]">Basis jasa pinjaman yang memenuhi syarat</span></td><td className={`${tableCellClass} text-right`}>{formatRupiah(row?.jasaPinjaman ?? recipient?.loanServiceSnapshot ?? 0)}</td><td className={`${tableCellClass} text-right font-semibold`}>{formatRupiah(row?.shuJasaPinjaman ?? 0)}</td></tr>
          <tr><td className={tableCellClass}><span className="font-semibold">Pembelian anggota</span><span className="mt-1 block text-[10px] text-[#7A857F]">Ditampilkan sebagai komponen pembelian pada simulasi</span></td><td className={`${tableCellClass} text-right`}>{formatRupiah(recipient?.purchasesSnapshot ?? 0)}</td><td className={`${tableCellClass} text-right font-semibold`}>{formatRupiah(row?.shuPelatihan ?? 0)}</td></tr>
          <tr className="bg-emerald-50/60"><td className={`${tableCellClass} font-extrabold`}>Total SHU bruto</td><td className={`${tableCellClass} text-right`}>—</td><td className={`${tableCellClass} text-right font-extrabold`}>{formatRupiah(gross)}</td></tr>
          <tr><td className={tableCellClass}>Potongan</td><td className={`${tableCellClass} text-right`}>—</td><td className={`${tableCellClass} text-right font-semibold text-rose-700`}>− {formatRupiah(deduction)}</td></tr>
          <tr className="bg-slate-50"><td className={`${tableCellClass} font-extrabold`}>Hak SHU bersih</td><td className={`${tableCellClass} text-right`}>—</td><td className={`${tableCellClass} text-right font-extrabold`}>{formatRupiah(net)}</td></tr>
        </tbody></table></div>
        <div className="border-t border-[#E8EDE8] px-5 py-4 text-[11px] leading-5 text-amber-900"><Info size={13} className="mr-1 inline" />Dataset ini memakai skema simulasi workbook 2026. Dasar potongan 10% serta label kolom lama “SHU atas pelatihan” perlu dikonfirmasi koperasi sebelum angka digunakan sebagai data aktual.</div>
      </SectionCard>}
      <SectionCard title={historyOnly ? 'Daftar pembayaran SHU' : 'Status pembayaran'} description="Setiap baris berasal dari catatan pembayaran yang telah diselesaikan bendahara." actions={!historyOnly && <button type="button" onClick={() => navigate('/anggota/shu/riwayat')} className="text-xs font-bold text-emerald-800 hover:underline">Lihat semua riwayat</button>}>
        <div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Tanggal</th><th className={tableHeadClass}>Referensi</th><th className={tableHeadClass}>Metode</th><th className={tableHeadClass}>Status</th><th className={`${tableHeadClass} text-right`}>Nominal</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{payments.map((payment) => <tr key={payment.id}><td className={`${tableCellClass} whitespace-nowrap`}>{dateLabel(payment.paymentDate)}</td><td className={`${tableCellClass} font-mono`}>{payment.referenceNumber}</td><td className={tableCellClass}>{payment.method === 'CASH' ? 'Tunai' : 'Transfer'}</td><td className={tableCellClass}><StatusPill status={payment.status} /></td><td className={`${tableCellClass} whitespace-nowrap text-right font-semibold`}>{formatRupiah(payment.amount)}</td></tr>)}{payments.length === 0 && <EmptyTableRow columns={5} label="Belum ada pembayaran SHU yang selesai dicatat." />}</tbody></table></div>
        <div className="flex flex-col gap-3 border-t border-[#E8EDE8] bg-[#FBFCFA] px-5 py-4 sm:flex-row sm:items-center sm:justify-between"><div className="flex items-center gap-2 text-xs text-[#526158]"><Wallet size={15} />Total pembayaran tercatat: <strong className="text-[#17211C]">{formatRupiah(paidTotal)}</strong></div><div className="flex items-center gap-2 text-xs text-[#526158]"><Coins size={15} />Sisa hak bersih: <strong className="text-[#17211C]">{formatRupiah(outstanding)}</strong></div></div>
      </SectionCard>
      <div className="flex items-start gap-3 rounded-2xl border border-[#DCE3DE] bg-white px-4 py-3 text-[11px] leading-5 text-[#526158]"><FileText size={16} className="mt-0.5 shrink-0" /><p>Data hak SHU dibaca dari hasil perhitungan yang disimpan. Jika ada selisih, hubungi bendahara; anggota tidak dapat mengubah hasil perhitungan atau status pembayaran dari portal ini.</p></div>
    </>}
  </div>
}
