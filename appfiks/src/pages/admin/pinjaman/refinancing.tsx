import { useEffect, useState } from "react";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { extendPinjamanTerm, fetchPinjaman } from "@/store/slices/pinjamanSlice";
import {
  fetchCashTransaksi,
  fetchKeuanganOverview,
} from "@/store/slices/keuanganSlice";
import { COOPERATIVE_RULES } from "@/config/constants/rules";
import { StatCard } from "@/components/ui/StatCard";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable, { type Column } from "@/components/common/DataTable";
import StatusBadge from "@/components/common/StatusBadge";
import ConfirmModal from "@/components/common/ConfirmModal";
import { useNotice } from "@/hooks/useNotice";
import { fmtDate, rp } from "@/utils/format";
import type { Pinjaman } from "@/types";

export default function AdminPinjamanRefinancingPage() {
  const dispatch = useAppDispatch();
  const pinjaman = useAppSelector((state) => state.pinjaman.allItems);
  const currentUser = useAppSelector((state) => state.autentikasi.currentUser);
  const [notice, notify] = useNotice();
  const [target, setTarget] = useState<Pinjaman | null>(null);
  const today = new Date().toISOString().slice(0, 10);

  useEffect(() => {
    if (pinjaman.length === 0) {
      void dispatch(fetchPinjaman());
    }
  }, [dispatch, pinjaman.length]);

  const roleStr = String(currentUser?.role || "").toLowerCase();
  const canExtend = ["admin", "ketua", "bendahara"].includes(roleStr);

  const getPeriods = (l: any): any[] =>
    Array.isArray(l.periode) ? l.periode : Array.isArray(l.periods) ? l.periods : [];
  const getSisa = (l: any): number => Number(l.sisa_pinjaman ?? l.remainingBalance ?? 0);
  const getLoanNo = (l: any): string => String(l.nomor_pengajuan || l.loanNumber || `#${l.id_pinjaman ?? l.id}`);
  const getMemberName = (l: any): string =>
    String(l.anggota?.nama_lengkap || l.memberName || `Anggota #${l.id_anggota ?? l.memberId}`);

  const candidates = pinjaman.filter((l: any) => {
    const st = String(l.status || "").toLowerCase();
    return ["aktif", "active", "extended"].includes(st) && getSisa(l) > 0;
  });

  const lastPeriodEnd = (l: Pinjaman) => {
    const pList = getPeriods(l);
    const last = pList[pList.length - 1];
    return String(last?.tanggal_selesai || last?.endDate || "");
  };
  const due = (l: Pinjaman) => lastPeriodEnd(l) !== "" && lastPeriodEnd(l) <= today;

  const columns: Column<Pinjaman>[] = [
    {
      key: "n",
      header: "Pinjaman",
      render: (l) => (
        <div>
          <span className="font-mono font-semibold text-[#09A46E]">{getLoanNo(l)}</span>
          <div className="text-[10px] text-[#7A857F]">{getMemberName(l)}</div>
        </div>
      ),
    },
    { key: "s", header: "Status", render: (l) => <StatusBadge status={(l.status as any) || "aktif"} /> },
    { key: "p", header: "Siklus Periode (3 Bln)", align: "right", render: (l) => Math.max(1, getPeriods(l).length) },
    {
      key: "e",
      header: "Periode Berakhir",
      render: (l) => (
        <span className={due(l) ? "text-amber-700 font-semibold" : ""}>
          {fmtDate(lastPeriodEnd(l) || undefined)}
        </span>
      ),
    },
    {
      key: "r",
      header: "Sisa Tagihan",
      align: "right",
      render: (l) => <span className="tabular-nums font-bold">{rp(getSisa(l))}</span>,
    },
    {
      key: "x",
      header: "Aksi",
      align: "right",
      render: (l) =>
        canExtend ? (
          <button
            type="button"
            className="text-[#09A46E] font-semibold hover:underline cursor-pointer text-xs"
            onClick={() => setTarget(l)}
          >
            + Perpanjang 3 Bulan (+Rp30.000)
          </button>
        ) : null,
    },
  ];

  return (
    <div className="space-y-6">
      <PageHeader
        title="Perpanjangan Periode Pinjaman (Rollover 3 Bulan)"
        description={`Saat awal pencairan dikenakan biaya admin ${rp(COOPERATIVE_RULES.LOAN_ADMIN_FEE)}. Jika belum lunas melewati periode 3 bulan (masuk bulan 4–6 dst.), pinjaman diperpanjang dengan tambahan biaya admin ${rp(COOPERATIVE_RULES.LOAN_ADMIN_FEE)} yang seluruhnya masuk ke SHU.`}
      />
      {notice}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <StatCard label="Pinjaman Berjalan" value={candidates.length} />
        <StatCard label="Lewat Evaluasi 3 Bulan" value={candidates.filter(due).length} />
        <StatCard
          label="Sudah Diperpanjang (>1 Periode)"
          value={candidates.filter((l) => getPeriods(l).length > 1).length}
        />
      </div>
      <Card>
        <DataTable
          rows={candidates}
          columns={columns}
          rowKey={(l: any) => String(l.id_pinjaman ?? l.id)}
          searchText={(l) => `${getLoanNo(l)} ${getMemberName(l)}`}
          emptyTitle="Tidak Ada Pinjaman Berjalan"
        />
      </Card>
      <ConfirmModal
        isOpen={!!target}
        onClose={() => setTarget(null)}
        title="Perpanjang Periode Pinjaman (+3 Bulan)"
        message={
          target
            ? `${getLoanNo(target)} • ${getMemberName(target)}. Periode evaluasi 3 bulan berikutnya akan dibuka dan biaya administrasi tambahan sebesar ${rp(COOPERATIVE_RULES.LOAN_ADMIN_FEE)} otomatis ditambahkan ke sisa kewajiban pinjaman (masuk SHU).`
            : ""
        }
        confirmLabel="Perpanjang & Tambah Admin Rp30.000"
        onConfirm={async () => {
          if (!target) return;
          try {
            const loanId = String((target as any).id_pinjaman ?? target.id);
            await dispatch(extendPinjamanTerm({ loanId })).unwrap();
            void dispatch(fetchPinjaman({ force: true }));
            void dispatch(fetchCashTransaksi());
            void dispatch(fetchKeuanganOverview());
            notify(`${getLoanNo(target)} berhasil diperpanjang +3 bulan (+${rp(COOPERATIVE_RULES.LOAN_ADMIN_FEE)}).`);
          } catch (error) {
            return typeof error === "string" ? error : "Gagal memperpanjang pinjaman.";
          }
        }}
      />
    </div>
  );
}
