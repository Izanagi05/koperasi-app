import { useNavigate } from 'react-router-dom'
import { ArrowRight, FileBarChart2, Landmark, Wallet } from 'lucide-react'
import { useAppSelector } from '@/store/hooks'
import { calculateBalanceSheet, calculateProfitAndLoss, formatRupiah } from '@/services/accountingCalculations'
import { COOPERATIVE_INFO } from '@/config/constants/rules'
import { MetricCard, SectionCard, WorkspaceHeader } from '@/components/admin/WorkspaceUI'
import { ROUTES } from '@/config/routes'

export default function AdminLaporanIndexPage() {
  const navigate = useNavigate()
  const { accounts, journals } = useAppSelector((state) => state.accounting)
  const { transactions } = useAppSelector((state) => state.finance)
  const phu = calculateProfitAndLoss(COOPERATIVE_INFO.NAME, accounts, journals, 2026)
  const balance = calculateBalanceSheet(COOPERATIVE_INFO.NAME, accounts, journals, '2026-12-31', phu.shuSetelahPajak)
  const postedTransactions = transactions.filter((transaction) => transaction.status === 'POSTED' && transaction.date >= '2026-01-01' && transaction.date <= '2026-12-31')
  const cashEnd = 10_000_000 + postedTransactions.reduce((sum, transaction) => sum + (transaction.direction === 'INCOME' ? transaction.amount : transaction.direction === 'EXPENSE' ? -transaction.amount : 0), 0)
  const reports = [
    { title: 'Perhitungan Hasil Usaha (PHU)', description: 'Rincian penjualan, HPP, pendapatan lainnya, beban operasional, dan SHU.', to: ROUTES.admin.laporan.phu, icon: FileBarChart2, amount: formatRupiah(phu.shuSetelahPajak), label: 'SHU setelah pajak' },
    { title: 'Neraca Koperasi', description: 'Posisi aset, kewajiban, dan ekuitas pada tanggal laporan.', to: ROUTES.admin.laporan.neraca, icon: Landmark, amount: formatRupiah(balance.totalAssets), label: 'Total aset' },
    { title: 'Laporan Arus Kas', description: 'Rincian penerimaan dan pengeluaran kas/bank selama tahun buku.', to: ROUTES.admin.laporan.arusKas, icon: Wallet, amount: formatRupiah(cashEnd), label: 'Saldo akhir simulasi' },
  ]
  return <div className="space-y-5">
    <WorkspaceHeader title="Pusat Laporan Keuangan" description="Pilih laporan yang ingin ditinjau. Semua laporan keuangan pada halaman ini dibangun dari jurnal dan transaksi berstatus posted." actions={<button type="button" onClick={() => window.print()} className="rounded-xl border border-[#DCE3DE] bg-white px-3.5 py-2.5 text-xs font-bold text-[#37453C]">Cetak ringkasan</button>} />
    <div className="rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-[11px] leading-5 text-amber-950"><strong>Mode demonstrasi tahun buku 2026.</strong> Nilai bukan angka keuangan aktual; cocokkan dengan buku transaksi koperasi sebelum digunakan untuk laporan resmi.</div>
    <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3"><MetricCard label="SHU sebelum pajak" value={formatRupiah(phu.shuSebelumPajak)} note="PHU jurnal posted" tone="blue" /><MetricCard label="SHU setelah pajak" value={formatRupiah(phu.shuSetelahPajak)} note="Pajak simulasi Rp200.000" tone="amber" /><MetricCard label="Selisih neraca" value={formatRupiah(Math.abs(balance.totalAssets - balance.totalLiabilitiesAndEquity))} note={Math.abs(balance.totalAssets - balance.totalLiabilitiesAndEquity) < 1 ? 'Neraca seimbang' : 'Perlu rekonsiliasi'} tone={Math.abs(balance.totalAssets - balance.totalLiabilitiesAndEquity) < 1 ? 'green' : 'amber'} /></div>
    <SectionCard title="Daftar laporan" description="Pilih laporan untuk membuka rincian dan mencetaknya.">
      <div className="grid gap-3 p-4 lg:grid-cols-3">{reports.map(({ title, description, to, icon: Icon, amount, label }) => <button key={to} onClick={() => navigate(to)} className="group rounded-2xl border border-[#E8EDE8] p-5 text-left transition hover:border-emerald-300 hover:bg-emerald-50/30"><div className="flex items-start justify-between"><span className="rounded-xl bg-emerald-50 p-3 text-emerald-800"><Icon size={20} /></span><ArrowRight size={16} className="mt-1 text-[#7A857F] transition group-hover:translate-x-0.5 group-hover:text-emerald-800" /></div><h2 className="mt-4 text-sm font-extrabold text-[#17211C]">{title}</h2><p className="mt-1 min-h-10 text-xs leading-5 text-[#526158]">{description}</p><p className="mt-4 text-[10px] font-semibold uppercase tracking-wide text-[#7A857F]">{label}</p><p className="mt-1 text-lg font-extrabold text-[#17211C]">{amount}</p></button>)}</div>
    </SectionCard>
  </div>
}
