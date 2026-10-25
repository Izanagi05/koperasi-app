import { useMemo } from 'react'
import { useNavigate } from 'react-router-dom'
import { Activity, ArrowRight, BookOpen, ClipboardCheck, Coins, FileBarChart2, Landmark, ShieldCheck, Wallet, Users, PiggyBank, Receipt } from 'lucide-react'
import type { Role } from '@/types/auth'
import { ROUTES } from '@/config/routes'
import { useAuth } from '@/context/AuthContext'
import { useApp } from '@/context/AppContext'
import { useAppSelector } from '@/store/hooks'
import { calculateBalanceSheet, calculateProfitAndLoss, calculateTrialBalance, formatRupiah } from '@/services/accountingCalculations'
import { MetricCard, SectionCard, StatusPill, WorkspaceHeader, tableCellClass, tableHeadClass, EmptyTableRow } from './WorkspaceUI'

const ROLE_LABEL: Record<Role, string> = {
  ketua: 'Ketua Koperasi', bendahara: 'Bendahara', sekretaris: 'Sekretaris', pengawas: 'Badan Pengawas', anggota: 'Anggota', calon_anggota: 'Calon Anggota',
}

type QuickLink = { title: string; description: string; to: string; icon: typeof Wallet }
const QUICK_LINKS: Record<Extract<Role, 'ketua' | 'bendahara' | 'sekretaris' | 'pengawas'>, QuickLink[]> = {
  ketua: [
    { title: 'PHU tahun buku 2026', description: 'Tinjau hasil usaha sebelum dan setelah pajak.', to: ROUTES.admin.laporan.phu, icon: FileBarChart2 },
    { title: 'Perhitungan SHU', description: 'Periksa alokasi dan setujui perhitungan.', to: ROUTES.admin.shu.perhitungan.root, icon: Coins },
    { title: 'Keanggotaan', description: 'Tinjau calon anggota dan hasil verifikasi.', to: ROUTES.admin.keanggotaan.root, icon: Users },
    { title: 'Neraca', description: 'Periksa posisi aset, kewajiban, dan ekuitas.', to: ROUTES.admin.laporan.neraca, icon: Landmark },
  ],
  bendahara: [
    { title: 'Transaksi keuangan', description: 'Catat, verifikasi, dan posting penerimaan/pengeluaran.', to: ROUTES.admin.keuangan.transaksi.root, icon: Receipt },
    { title: 'Jurnal umum', description: 'Kelola jurnal dan lakukan posting ke buku besar.', to: ROUTES.admin.akuntansi.jurnal.root, icon: BookOpen },
    { title: 'Kas & bank', description: 'Kelola rekening kas/bank dan akun buku besar.', to: ROUTES.admin.keuangan.kasBank, icon: Wallet },
    { title: 'Pembayaran SHU', description: 'Catat pembayaran hak SHU per penerima.', to: ROUTES.admin.shu.pembayaran, icon: Coins },
  ],
  sekretaris: [
    { title: 'Calon anggota', description: 'Periksa pendaftaran yang masuk.', to: ROUTES.admin.keanggotaan.calon, icon: Users },
    { title: 'Verifikasi', description: 'Tindak lanjuti dokumen dan status anggota.', to: ROUTES.admin.keanggotaan.verifikasi, icon: ClipboardCheck },
    { title: 'Anggota aktif', description: 'Tinjau daftar anggota yang sudah aktif.', to: ROUTES.admin.keanggotaan.anggotaAktif, icon: ShieldCheck },
    { title: 'Dokumen koperasi', description: 'Kelola konten dan halaman informasi.', to: ROUTES.admin.konten.root, icon: BookOpen },
  ],
  pengawas: [
    { title: 'Neraca saldo', description: 'Cek keseimbangan saldo debit dan kredit.', to: ROUTES.admin.akuntansi.neracaSaldo, icon: BookOpen },
    { title: 'PHU', description: 'Tinjau pendapatan, HPP, dan beban usaha.', to: ROUTES.admin.laporan.phu, icon: FileBarChart2 },
    { title: 'Neraca', description: 'Tinjau aset dan sumber pendanaan.', to: ROUTES.admin.laporan.neraca, icon: Landmark },
    { title: 'Audit log', description: 'Telusuri aktivitas yang tercatat pada sistem.', to: ROUTES.admin.auditLog, icon: Activity },
  ],
}

export default function AdminRoleDashboard({ role }: { role: Extract<Role, 'ketua' | 'bendahara' | 'sekretaris' | 'pengawas'> }) {
  const navigate = useNavigate()
  const { user } = useAuth()
  const { members, loans, auditLogs } = useApp()
  const { accounts, journals } = useAppSelector((state) => state.accounting)
  const { calculations } = useAppSelector((state) => state.shu)
  const yearEnd = '2026-12-31'
  const phu = useMemo(() => calculateProfitAndLoss('Koperasi Berkah Bersama', accounts, journals, 2026), [accounts, journals])
  const balance = useMemo(() => calculateBalanceSheet('Koperasi Berkah Bersama', accounts, journals, yearEnd, phu.shuSetelahPajak), [accounts, journals, phu.shuSetelahPajak])
  const trialBalance = useMemo(() => calculateTrialBalance(accounts, journals, yearEnd), [accounts, journals])
  const cashBalance = trialBalance.rows.find((row) => row.accountCode === '1000')?.debit ?? 0
  const outstandingLoans = trialBalance.rows.find((row) => row.accountCode === '1100')?.debit ?? 0
  const activeLoans = loans.filter((loan) => !['PAID_OFF', 'REJECTED'].includes(loan.status))
  const pendingMembers = members.filter((member) => ['PENDING_VERIFICATION', 'PAYMENT_PENDING'].includes(member.status))
  const recentLogs = [...auditLogs].slice(-5).reverse()
  const quickLinks = QUICK_LINKS[role]
  const roleMessage: Record<typeof role, string> = {
    ketua: 'Pantau hasil usaha, persetujuan, dan akuntabilitas koperasi.',
    bendahara: 'Kelola pencatatan transaksi, buku besar, dan pembayaran.',
    sekretaris: 'Tindak lanjuti administrasi pendaftaran dan data anggota.',
    pengawas: 'Lakukan peninjauan laporan dan aktivitas secara read-only.',
  }

  return <div className="space-y-5">
    <WorkspaceHeader eyebrow="Dashboard operasional" title={`Selamat datang, ${user?.name ?? ROLE_LABEL[role]}`} description={roleMessage[role]} actions={<span className="rounded-full border border-emerald-200 bg-emerald-50 px-3 py-2 text-[11px] font-bold text-emerald-800">{ROLE_LABEL[role]}</span>} />
    <div className="flex items-start gap-3 rounded-2xl border border-amber-200 bg-amber-50 px-4 py-3 text-[11px] leading-5 text-amber-950"><Activity size={16} className="mt-0.5 shrink-0" /><p><strong>Data demo 2026.</strong> Angka laporan keuangan berasal dari jurnal simulasi yang disediakan pada frontend. Untuk penggunaan nyata, hubungkan modul ke API backend dan ganti data demo dengan hasil transaksi koperasi.</p></div>
    <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
      <MetricCard label="Total aset" value={formatRupiah(balance.totalAssets)} note="Neraca sampai 31 Desember 2026" />
      <MetricCard label="SHU setelah pajak" value={formatRupiah(phu.shuSetelahPajak)} note="Berdasarkan jurnal posted" tone="blue" />
      <MetricCard label="Piutang pinjaman" value={formatRupiah(outstandingLoans)} note={`${activeLoans.length} pinjaman aktif/berjalan dari modul pinjaman`} tone="amber" />
      <MetricCard label="Saldo kas/bank" value={formatRupiah(cashBalance)} note="Arus kas posted + saldo awal" />
    </div>
    <div className="grid gap-5 xl:grid-cols-[1.35fr_1fr]">
      <SectionCard title="Akses cepat" description="Akses langsung mengikuti peran pengguna.">
        <div className="grid gap-3 p-4 sm:grid-cols-2">{quickLinks.map(({ title, description, to, icon: Icon }) => <button key={to} onClick={() => navigate(to)} className="group flex items-start gap-3 rounded-xl border border-[#E8EDE8] p-4 text-left transition hover:border-emerald-300 hover:bg-emerald-50/50"><span className="rounded-lg bg-emerald-50 p-2.5 text-emerald-800"><Icon size={17} /></span><span className="min-w-0 flex-1"><span className="block text-sm font-bold text-[#17211C]">{title}</span><span className="mt-1 block text-[11px] leading-5 text-[#7A857F]">{description}</span></span><ArrowRight size={14} className="mt-1 text-[#7A857F] transition group-hover:translate-x-0.5 group-hover:text-emerald-800" /></button>)}</div>
      </SectionCard>
      <SectionCard title="Pemeriksaan sistem" description="Ringkasan antrian dan kontrol keuangan.">
        <div className="space-y-3 p-4">
          <div className="flex items-center justify-between rounded-xl border border-[#E8EDE8] p-3"><div className="flex items-center gap-2.5"><Users size={16} className="text-emerald-800" /><span className="text-xs font-semibold">Total anggota terdaftar</span></div><strong className="text-sm">{members.length}</strong></div>
          <div className="flex items-center justify-between rounded-xl border border-[#E8EDE8] p-3"><div className="flex items-center gap-2.5"><ClipboardCheck size={16} className="text-amber-700" /><span className="text-xs font-semibold">Menunggu verifikasi</span></div><span className="text-sm font-extrabold">{pendingMembers.length}</span></div>
          <div className="flex items-center justify-between rounded-xl border border-[#E8EDE8] p-3"><div className="flex items-center gap-2.5"><BookOpen size={16} className="text-sky-700" /><span className="text-xs font-semibold">Jurnal posted 2026</span></div><strong className="text-sm">{journals.filter((journal) => journal.status === 'POSTED' && journal.date <= yearEnd).length}</strong></div>
          <div className="flex items-center justify-between rounded-xl border border-[#E8EDE8] p-3"><div className="flex items-center gap-2.5"><Coins size={16} className="text-emerald-800" /><span className="text-xs font-semibold">Perhitungan SHU</span></div><StatusPill status={calculations[0]?.status ?? 'BELUM ADA'} /></div>
          {role === 'sekretaris' && pendingMembers.length > 0 && <button className="w-full rounded-xl bg-emerald-800 px-4 py-2.5 text-xs font-bold text-white" onClick={() => navigate(ROUTES.admin.keanggotaan.verifikasi)}>Buka antrean verifikasi</button>}
        </div>
      </SectionCard>
    </div>
    <SectionCard title="Aktivitas terakhir" description="Aktivitas audit yang dicatat oleh modul operasional.">
      <div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Waktu</th><th className={tableHeadClass}>Aktivitas</th><th className={tableHeadClass}>Pengguna</th><th className={tableHeadClass}>Modul</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{recentLogs.map((item) => <tr key={item.id}><td className={`${tableCellClass} whitespace-nowrap`}>{new Date(item.timestamp).toLocaleString('id-ID')}</td><td className={tableCellClass}>{item.description}</td><td className={tableCellClass}>{item.userName}</td><td className={tableCellClass}>{item.module}</td></tr>)}{recentLogs.length === 0 && <EmptyTableRow columns={4} label="Belum ada aktivitas audit pada sesi ini." />}</tbody></table></div>
    </SectionCard>
  </div>
}
