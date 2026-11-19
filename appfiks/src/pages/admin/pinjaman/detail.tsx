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
  const daftarAnggota = useAppSelector((state) => state.anggota.allItems);

  useEffect(() => {
    if (daftarPinjaman.length === 0) {
      void dispatch(fetchPinjaman());
    }
    if (daftarAnggota.length === 0) {
      void dispatch(fetchAnggota());
    }
  }, [dispatch, daftarPinjaman.length, daftarAnggota.length]);

  const pinjamanRaw = daftarPinjaman.find((l) =>
    matchesPublicId(
      id,
      l.id,
      (l as any).id_pinjaman,
      l.loanNumber,
      (l as any).nomor_pengajuan,
    )
  );

  if (!pinjamanRaw) {
    return (
      <EmptyState
        title="Pinjaman Tidak Ditemukan"
        action={
          <Link
            to={ROUTES.admin.pinjaman.root}
            className="text-[#09A46E] font-semibold text-sm"
          >
            ← Daftar pinjaman
          </Link>
        }
      />
    );
  }

  const raw = pinjamanRaw as any;
  const memberIdStr = String(raw.memberId ?? raw.id_anggota ?? raw.anggota?.id_anggota ?? "");
  const anggota = daftarAnggota.find(
    (m) => String(m.id ?? (m as any).id_anggota) === memberIdStr
  );

  const loanNumber = String(raw.loanNumber || raw.nomor_pengajuan || `#${raw.id_pinjaman ?? raw.id}`);
  const memberName = String(
    raw.memberName ||
      raw.anggota?.nama_lengkap ||
      anggota?.fullName ||
      (anggota as any)?.nama_lengkap ||
      "Anggota"
  );
  const memberNumber = String(
    raw.memberNumber ||
      raw.anggota?.nomor_anggota ||
      anggota?.memberNumber ||
      (anggota as any)?.nomor_anggota ||
      "-"
  );
  const purpose = String(raw.purpose || raw.tujuan || "Keperluan Anggota");
  const statusStr = String(raw.status || "diajukan").toUpperCase();
  const principalAmount = Number(
    raw.principalAmount ??
      raw.jumlah_pokok_disetujui ??
      raw.jumlah_pokok_pengajuan ??
      0
  );
  const tenorMonths = Number(
    raw.tenorMonths ??
      raw.tenor_bulan_disetujui ??
      raw.tenor_bulan_diajukan ??
      1
  );
  const remainingBalance = Number(
    raw.remainingBalance ?? raw.sisa_pinjaman ?? principalAmount
  );
  const paidBalance = Number(
    raw.paidBalance ?? Math.max(0, principalAmount - remainingBalance)
  );
  const monthlyInstallment = Number(
    raw.monthlyInstallment ??
      (tenorMonths > 0 ? Math.round(principalAmount / tenorMonths) : principalAmount)
  );

  const periodsRaw = Array.isArray(raw.periods)
    ? raw.periods
    : Array.isArray(raw.periode)
    ? raw.periode
    : [];

  const periods = periodsRaw.map((p: any, idx: number) => ({
    id: String(p.id ?? p.id_periode_pinjaman ?? idx),
    periodNumber: Number(p.periodNumber ?? p.periode_ke ?? idx + 1),
    startDate: p.startDate ?? p.tanggal_mulai ?? raw.tanggal_pengajuan,
    endDate: p.endDate ?? p.tanggal_jatuh_tempo ?? raw.tanggal_pengajuan,
    adminFee: Number(p.adminFee ?? p.biaya_admin ?? 0),
    adminFeePaid: Boolean(
      p.adminFeePaid ??
        (String(p.status || "").toLowerCase() === "selesai" || paidBalance > 0)
    ),
  }));

  const installmentsRaw = Array.isArray(raw.installments)
    ? raw.installments
    : periodsRaw.flatMap((p: any) =>
        Array.isArray(p?.angsuran) ? p.angsuran : []
      );

  const installments = installmentsRaw.map((inst: any, idx: number) => {
    const rawSt = String(inst.status || "").toLowerCase();
    const isPaid = rawSt === "lunas" || rawSt === "paid";
    const isPartial = rawSt === "sebagian";
    return {
      id: String(inst.id ?? inst.id_angsuran ?? idx),
      monthNumber: Number(inst.monthNumber ?? inst.angsuran_ke ?? idx + 1),
      dueDate: inst.dueDate ?? inst.tanggal_jatuh_tempo ?? "",
      amount: Number(inst.amount ?? inst.nominal_tagihan ?? 0),
      paidAmount: Number(inst.paidAmount ?? inst.nominal_terbayar ?? 0),
      paidAt: inst.paidAt ?? inst.dibayar_pada,
      status: isPaid ? "PAID" : isPartial ? "PARTIAL" : "UNPAID",
    };
  });

  const timeline: Array<[string, string | undefined, string | undefined]> = [
    ["Diajukan", raw.applicationDate ?? raw.tanggal_pengajuan, memberName],
    [
      "Ditinjau (Tahap 1)",
      raw.reviewedAt ?? raw.disetujui_satu_pada,
      raw.reviewedBy ?? raw.penyetujuSatu?.nama,
    ],
    [
      "Disetujui (Tahap 2)",
      raw.approvedAt ?? raw.disetujui_dua_pada,
      raw.approvedBy ?? raw.penyetujuDua?.nama,
    ],
    [
      "Dicairkan",
      raw.disbursedAt ?? raw.dicairkan_pada ?? raw.pencairan?.tanggal_pencairan,
      raw.disbursedBy,
    ],
    ["Lunas", raw.completedAt ?? (raw.status === "lunas" ? raw.updated_at : undefined), undefined],
  ];

  return (
    <div className="space-y-6">
      <PageHeader
        title={`Pinjaman ${loanNumber}`}
        description={`${memberName} (${memberNumber}) • ${purpose}`}
        actions={
          <>
            <Link
              to={ROUTES.admin.pinjaman.root}
              className="text-xs font-semibold text-[#526158] hover:text-[#17211C]"
            >
              ← Daftar Pinjaman
            </Link>
            <StatusBadge status={statusStr} size="md" />
          </>
        }
      />
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Pokok Pinjaman"
          value={rp(principalAmount)}
          subValue={`${tenorMonths} bulan`}
        />
        <StatCard
          label="Angsuran Pokok / Bulan"
          value={rp(monthlyInstallment)}
        />
        <StatCard label="Sudah Dibayar" value={rp(paidBalance)} />
        <StatCard
          label="Sisa Pokok"
          value={rp(remainingBalance)}
          variant="highlight"
        />
      </div>
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <Card title="Riwayat Proses">
          <div className="space-y-3 text-xs">
            {timeline.map(([k, d, by]) => (
              <div key={k} className="flex items-start gap-3">
                <span
                  className={`mt-1 w-2.5 h-2.5 rounded-full ${
                    d ? "bg-[#09A46E]" : "bg-stone-300"
                  }`}
                />
                <div>
                  <div className="font-semibold text-[#17211C]">{k}</div>
                  <div className="text-[#7A857F]">
                    {d ? `${fmtDate(d)}${by ? ` • ${by}` : ""}` : "Belum"}
                  </div>
                </div>
              </div>
            ))}
          </div>
          {anggota && (
            <div className="pt-3 border-t border-[#F0F3EF] text-xs text-[#526158]">
              Kontak: {anggota.phone || (anggota as any).nomor_telepon || "-"} •{" "}
              {anggota.email || "-"}
            </div>
          )}
        </Card>
        <Card title="Periode & Biaya Admin" className="lg:col-span-2">
          <div className="overflow-x-auto">
            <table className="w-full text-xs">
              <thead>
                <tr className="border-b border-[#DCE3DE] text-[10px] uppercase tracking-wider text-[#7A857F]">
                  <th className="py-2 text-left font-medium">Periode</th>
                  <th className="text-left font-medium">Rentang</th>
                  <th className="text-right font-medium">Biaya Admin</th>
                  <th className="text-left font-medium pl-3">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#F0F3EF]">
                {periods.length === 0 ? (
                  <tr>
                    <td colSpan={4} className="py-4 text-center text-[#7A857F]">
                      Periode akan terbuat otomatis saat pencairan pinjaman.
                    </td>
                  </tr>
                ) : (
                  periods.map((p: any) => (
                    <tr key={p.id}>
                      <td className="py-2.5 font-semibold">
                        Periode {p.periodNumber}
                      </td>
                      <td>
                        {fmtDate(p.startDate)} – {fmtDate(p.endDate)}
                      </td>
                      <td className="text-right tabular-nums">{rp(p.adminFee)}</td>
                      <td className="pl-3">
                        {p.adminFeePaid ? (
                          <StatusBadge status="PAID" />
                        ) : (
                          <StatusBadge status="UNPAID" />
                        )}
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </Card>
      </div>
      <Card title="Jadwal Angsuran Pokok">
        <div className="overflow-x-auto">
          <table className="w-full text-xs">
            <thead>
              <tr className="border-b border-[#DCE3DE] text-[10px] uppercase tracking-wider text-[#7A857F]">
                <th className="py-2 text-left font-medium">Bulan</th>
                <th className="text-left font-medium">Jatuh Tempo</th>
                <th className="text-right font-medium">Angsuran</th>
                <th className="text-right font-medium">Dibayar</th>
                <th className="text-left font-medium pl-3">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#F0F3EF]">
              {installments.length === 0 ? (
                <tr>
                  <td colSpan={5} className="py-4 text-center text-[#7A857F]">
                    Jadwal angsuran belum tersedia (pinjaman belum dicairkan).
                  </td>
                </tr>
              ) : (
                installments.map((i: any) => (
                  <tr key={i.id}>
                    <td className="py-2.5 font-semibold">Bulan {i.monthNumber}</td>
                    <td>{fmtDate(i.dueDate)}</td>
                    <td className="text-right tabular-nums">{rp(i.amount)}</td>
                    <td className="text-right tabular-nums">
                      {rp(i.paidAmount)}
                      {i.paidAt ? ` • ${fmtDate(i.paidAt)}` : ""}
                    </td>
                    <td className="pl-3">
                      <StatusBadge status={i.status} />
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
