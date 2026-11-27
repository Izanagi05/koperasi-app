import { useEffect } from "react";
import { Link, useParams } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { fetchPinjaman } from "@/store/slices/pinjamanSlice";
import { fetchAnggota } from "@/store/slices/anggotaSlice";
import { EmptyState } from "@/components/ui/EmptyState";
import { StatCard } from "@/components/ui/StatCard";
import PageHeader, { Card } from "@/components/common/PageHeader";
import StatusBadge from "@/components/common/StatusBadge";
import { fmtDate, rp } from "@/utils/format";
import { matchesPublicId } from "@/utils/identifier";

export default function AdminPinjamanDetailPage() {
  const { id } = useParams();
  const dispatch = useAppDispatch();
  const daftarPinjaman = useAppSelector((state) => state.pinjaman.allItems);
  const loadingPinjaman = useAppSelector((state) => state.pinjaman.loadingAll);
  const daftarAnggota = useAppSelector((state) => state.anggota.allItems);
  const rawPinjaman = daftarPinjaman.find(
    (l) => String((l as any).id_pinjaman ?? l.id ?? "") === String(id ?? ""),
  ) as any;

  if (!rawPinjaman) {
    if (loadingPinjaman) {
      return (
        <div className="rounded-2xl border border-[#DCE3DE] bg-white p-8 text-center text-sm text-[#526158]">
          Memuat detail pinjaman...
        </div>
      );
    }
    return <EmptyState title="Pinjaman Tidak Ditemukan" action={<Link to={ROUTES.admin.pinjaman.root} className="text-[#09A46E] font-semibold text-sm">← Daftar pinjaman</Link>} />;
  }

  const memberIdVal = rawPinjaman.id_anggota ?? rawPinjaman.memberId ?? rawPinjaman.anggota?.id_anggota;
  const anggota = daftarAnggota.find(
    (m) => String((m as any).id_anggota ?? m.id ?? "") === String(memberIdVal ?? ""),
  ) as any;

  const loanNumber = rawPinjaman.nomor_pengajuan || rawPinjaman.loanNumber || `PINJ-${rawPinjaman.id_pinjaman ?? rawPinjaman.id ?? ""}`;
  const memberName = rawPinjaman.anggota?.nama_lengkap || rawPinjaman.memberName || anggota?.nama_lengkap || anggota?.fullName || "-";
  const memberNumber = rawPinjaman.anggota?.nomor_anggota || rawPinjaman.memberNumber || anggota?.nomor_anggota || anggota?.memberNumber || "-";
  const purpose = rawPinjaman.tujuan || rawPinjaman.purpose || "-";
  const principalAmount = Number(rawPinjaman.jumlah_pokok_disetujui ?? rawPinjaman.jumlah_pokok_pengajuan ?? rawPinjaman.principalAmount ?? 0);
  const tenorMonths = Number(rawPinjaman.tenor_bulan_disetujui ?? rawPinjaman.tenor_bulan_diajukan ?? rawPinjaman.tenorMonths ?? 0);
  const remainingBalance = Number(rawPinjaman.sisa_pinjaman ?? rawPinjaman.remainingBalance ?? 0);
  const totalKewajiban = Number(rawPinjaman.total_kewajiban ?? rawPinjaman.totalRepayment ?? principalAmount);

  const rawPeriods: any[] = Array.isArray(rawPinjaman.periods)
    ? rawPinjaman.periods
    : Array.isArray(rawPinjaman.periode)
      ? rawPinjaman.periode
      : [];

  const rawPayments: any[] = Array.isArray(rawPinjaman.pembayaran)
    ? rawPinjaman.pembayaran
    : rawPeriods.flatMap((p) => (p.angsuran ?? []).flatMap((a: any) => a.pembayaran ?? []));

  const paidBalance =
    typeof rawPinjaman.paidBalance === "number"
      ? rawPinjaman.paidBalance
      : rawPayments.length > 0
        ? rawPayments
            .filter((p) => ["terverifikasi", "lunas", "paid"].includes(String(p.status || "").toLowerCase()))
            .reduce((sum, p) => sum + Number(p.nominal_diterima ?? p.nominal ?? 0), 0)
        : Math.max(0, totalKewajiban - remainingBalance);

  const monthlyInstallment = Number(
    rawPinjaman.monthlyInstallment ?? (tenorMonths > 0 ? Math.round(totalKewajiban / tenorMonths) : 0),
  );

  const periods = rawPeriods.map((p: any, idx: number) => ({
    id: String(p.id_periode_pinjaman ?? p.id ?? idx),
    periodNumber: p.nomor_periode ?? p.periodNumber ?? idx + 1,
    startDate: p.tanggal_mulai ?? p.startDate,
    endDate: p.tanggal_selesai ?? p.endDate,
    adminFee: Number(p.biaya_administrasi ?? p.adminFee ?? 0),
    adminFeePaid: Boolean(
      p.adminFeePaid ??
        ["lunas", "terbayar", "paid", "selesai"].includes(String(p.status_biaya_admin ?? p.status ?? "").toLowerCase()),
    ),
  }));

  const rawInstallments: any[] =
    Array.isArray(rawPinjaman.installments) && rawPinjaman.installments.length > 0
      ? rawPinjaman.installments
      : rawPeriods.flatMap((p: any) => p.angsuran ?? []);

  const installments = rawInstallments.map((i: any, idx: number) => {
    const amount = Number(i.nominal_angsuran ?? i.jumlah_pokok ?? i.nominal ?? i.amount ?? 0);
    const st = String(i.status || "").toLowerCase();
    const isPaidItem = st === "paid" || st === "lunas" || st === "terbayar" || st === "terverifikasi";
    const isDueItem = st === "due" || st === "menunggak" || st === "jatuh_tempo" || st === "unpaid";
    return {
      id: String(i.id_angsuran_pinjaman ?? i.id ?? idx),
      monthNumber: i.bulan_ke ?? i.nomor_angsuran ?? i.monthNumber ?? idx + 1,
      dueDate: i.tanggal_jatuh_tempo ?? i.dueDate,
      amount,
      paidAmount: Number(i.nominal_terbayar ?? i.paidAmount ?? (isPaidItem ? amount : 0)),
      paidAt: i.tanggal_bayar ?? i.paidAt,
      status: isPaidItem ? "PAID" : isDueItem ? "DUE" : "UPCOMING",
    };
  });

  const timeline: Array<[string, string | undefined, string | undefined]> = [
    ["Diajukan", rawPinjaman.tanggal_pengajuan ?? rawPinjaman.applicationDate, memberName],
    ["Ditinjau", rawPinjaman.tanggal_peninjauan ?? rawPinjaman.reviewedAt, rawPinjaman.reviewedBy],
    ["Disetujui", rawPinjaman.tanggal_disetujui ?? rawPinjaman.approvedAt, rawPinjaman.approvedBy],
    ["Dicairkan", rawPinjaman.pencairan?.[0]?.tanggal_pencairan ?? rawPinjaman.disbursedAt, rawPinjaman.disbursedBy],
    ["Lunas", rawPinjaman.tanggal_lunas ?? rawPinjaman.completedAt, undefined],
  ];

  return (
    <div className="space-y-6">
      <PageHeader title={`Pinjaman ${loanNumber}`} description={`${memberName} (${memberNumber}) • ${purpose}`} actions={<><Link to={ROUTES.admin.pinjaman.root} className="text-xs font-semibold text-[#526158] hover:text-[#17211C]">← Daftar Pinjaman</Link><StatusBadge status={rawPinjaman.status} size="md" /></>} />
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4"><StatCard label="Pokok Pinjaman" value={rp(principalAmount)} subValue={`${tenorMonths} bulan`} /><StatCard label="Angsuran Pokok / Bulan" value={rp(monthlyInstallment)} /><StatCard label="Sudah Dibayar" value={rp(paidBalance)} /><StatCard label="Sisa Pokok" value={rp(remainingBalance)} variant="highlight" /></div>
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <Card title="Riwayat Proses">
          <div className="space-y-3 text-xs">{timeline.map(([k, d, by]) => (<div key={k} className="flex items-start gap-3"><span className={`mt-1 w-2.5 h-2.5 rounded-full ${d ? "bg-[#09A46E]" : "bg-stone-300"}`} /><div><div className="font-semibold text-[#17211C]">{k}</div><div className="text-[#7A857F]">{d ? `${fmtDate(d)}${by ? ` • ${by}` : ""}` : "Belum"}</div></div></div>))}</div>
          {anggota && <div className="pt-3 border-t border-[#F0F3EF] text-xs text-[#526158]">Kontak: {anggota.no_hp ?? anggota.phone ?? "-"} • {anggota.email ?? "-"}</div>}
        </Card>
        <Card title="Periode & Biaya Admin" className="lg:col-span-2">
          {periods.length === 0 ? (
            <p className="text-xs text-[#7A857F]">Belum ada periode pinjaman.</p>
          ) : (
            <div className="overflow-x-auto"><table className="w-full text-xs"><thead><tr className="border-b border-[#DCE3DE] text-[10px] uppercase tracking-wider text-[#7A857F]"><th className="py-2 text-left font-medium">Periode</th><th className="text-left font-medium">Rentang</th><th className="text-right font-medium">Biaya Admin</th><th className="text-left font-medium pl-3">Status</th></tr></thead>
              <tbody className="divide-y divide-[#F0F3EF]">{periods.map((p) => (<tr key={p.id}><td className="py-2.5 font-semibold">Periode {p.periodNumber}</td><td>{fmtDate(p.startDate)} – {fmtDate(p.endDate)}</td><td className="text-right tabular-nums">{rp(p.adminFee)}</td><td className="pl-3">{p.adminFeePaid ? <StatusBadge status="PAID" /> : <StatusBadge status="UNPAID" />}</td></tr>))}</tbody></table></div>
          )}
        </Card>
      </div>
      <Card title="Jadwal Angsuran Pokok">
        {installments.length === 0 ? (
          <p className="text-xs text-[#7A857F]">Jadwal angsuran belum dibuat.</p>
        ) : (
          <div className="overflow-x-auto"><table className="w-full text-xs"><thead><tr className="border-b border-[#DCE3DE] text-[10px] uppercase tracking-wider text-[#7A857F]"><th className="py-2 text-left font-medium">Bulan</th><th className="text-left font-medium">Jatuh Tempo</th><th className="text-right font-medium">Angsuran</th><th className="text-right font-medium">Dibayar</th><th className="text-left font-medium pl-3">Status</th></tr></thead>
            <tbody className="divide-y divide-[#F0F3EF]">{installments.map((i) => (<tr key={i.id}><td className="py-2.5 font-semibold">Bulan {i.monthNumber}</td><td>{fmtDate(i.dueDate)}</td><td className="text-right tabular-nums">{rp(i.amount)}</td><td className="text-right tabular-nums">{rp(i.paidAmount)}{i.paidAt ? ` • ${fmtDate(i.paidAt)}` : ""}</td><td className="pl-3"><StatusBadge status={i.status === "PAID" ? "PAID" : i.status === "DUE" ? "UNPAID" : "PENDING"} /></td></tr>))}</tbody></table></div>
        )}
      </Card>
    </div>
  );
}
