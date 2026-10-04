import { useEffect } from "react";
import { CalendarDays, Clock3, HandCoins, Landmark, Users, WalletCards } from "lucide-react";
import { fetchDashboardSummary } from "@/services/dashboardService";
import { useAppDispatch, useAppSelector, useAuthUser } from "@/hooks/useApp";
import { rupiah, tanggal, waktu } from "@/lib/format";
import PageHeader from "@/components/ui/PageHeader";
import StatCard from "@/components/ui/StatCard";
import Badge from "@/components/ui/Badge";

export default function Dashboard() {
  const dispatch = useAppDispatch();
  const user = useAuthUser();
  const { summary: s, loading, error } = useAppSelector((st) => st.dashboard);

  useEffect(() => {
    dispatch(fetchDashboardSummary());
  }, [dispatch]);

  if (!s) return <p className="py-20 text-center text-slate-500">{loading ? "Memuat ringkasan..." : error ?? "Ringkasan belum tersedia."}</p>;
  const total = s.totalSimpanan || 1;

  return (
    <>
      <PageHeader title={`Halo, ${user.nama_pengguna}`} desc="Ringkasan aktivitas koperasi hari ini." />
      <div className="grid grid-cols-3 gap-4">
        <StatCard label="Anggota Aktif" value={String(s.anggotaAktif)} icon={Users} />
        <StatCard label="Total Simpanan" value={rupiah(s.totalSimpanan)} icon={WalletCards} />
        <StatCard label="Pinjaman Berjalan" value={rupiah(s.pinjamanBerjalan.sisa)} meta={`${s.pinjamanBerjalan.jumlah} pinjaman`} icon={HandCoins} tone="blue" />
        <StatCard label="Saldo Kas" value={rupiah(s.saldoKas)} icon={Landmark} tone="gold" />
        <StatCard label="Menunggu Persetujuan" value={String(s.menungguPersetujuan)} icon={Clock3} tone="gold" />
        <StatCard label="Angsuran ≤ 7 Hari" value={String(s.angsuranJatuhTempo.jumlah)} meta={rupiah(s.angsuranJatuhTempo.total)} icon={CalendarDays} tone="red" />
      </div>

      <div className="mt-6 grid grid-cols-5 gap-4">
        <section className="col-span-2 rounded-xl border border-slate-200 bg-white p-5">
          <h2 className="font-semibold text-slate-900">Komposisi Simpanan</h2>
          <div className="mt-4 space-y-3">
            {s.simpananPerJenis.map((x) => (
              <div key={x.jenis}>
                <div className="mb-1 flex justify-between text-sm"><span>{x.jenis}</span><span className="text-slate-500">{rupiah(x.nominal)}</span></div>
                <div className="h-2 rounded-full bg-slate-100"><div className="h-2 rounded-full bg-brand-500" style={{ width: `${(x.nominal / total) * 100}%` }} /></div>
              </div>
            ))}
          </div>
        </section>
        <section className="col-span-3 rounded-xl border border-slate-200 bg-white p-5">
          <h2 className="mb-3 font-semibold text-slate-900">Pengajuan Pinjaman Terbaru</h2>
          <table className="w-full text-sm">
            <tbody className="divide-y divide-slate-100">
              {s.pengajuanTerbaru.map((p) => (
                <tr key={p.id_pinjaman}>
                  <td className="py-2 font-medium">{p.nomor_pengajuan}<small className="block font-normal text-slate-400">{tanggal(p.tanggal_pengajuan)}</small></td>
                  <td>{p.nama_anggota}</td>
                  <td>{rupiah(p.jumlah_pokok)}</td>
                  <td className="text-right"><Badge>{p.status}</Badge></td>
                </tr>
              ))}
            </tbody>
          </table>
        </section>
      </div>

      <section className="mt-6 rounded-xl border border-slate-200 bg-white p-5">
        <h2 className="mb-3 font-semibold text-slate-900">Aktivitas Terakhir</h2>
        {s.aktivitasTerakhir.length === 0 ? (
          <p className="text-sm text-slate-500">Belum ada aktivitas. Coba tambah atau ubah data.</p>
        ) : (
          <ul className="divide-y divide-slate-100 text-sm">
            {s.aktivitasTerakhir.map((l) => (
              <li key={l.id_log_audit} className="flex justify-between py-2">
                <span>{l.nama_pengguna} — {l.deskripsi}</span>
                <span className="text-slate-400">{waktu(l.dibuat_pada)}</span>
              </li>
            ))}
          </ul>
        )}
      </section>
    </>
  );
}
