import { useEffect, useMemo, useState } from "react";
import { Link, useParams } from "react-router-dom";
import { ArrowLeft, Clock, RefreshCw } from "lucide-react";
import { ROUTES } from "@/config/routes";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { COOPERATIVE_RULES } from "@/config/constants/rules";
import { EmptyState } from "@/components/ui/EmptyState";
import { StatCard } from "@/components/ui/StatCard";
import { Badge } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable, { type Column } from "@/components/common/DataTable";
import { fmtDate, rp } from "@/utils/format";
import { matchesPublicId } from "@/utils/identifier";
import { fetchSimpanan, fetchSimpananAccounts, fetchJenisSimpanan } from "@/store/slices/simpananSlice";
import { fetchAnggota } from "@/store/slices/anggotaSlice";
import type { SimpananTransaksi } from "@/types";

export default function AdminSimpananRekeningDetailPage() {
  const { id } = useParams<{ id: string }>();
  const dispatch = useAppDispatch();

  const anggotaList = useAppSelector((state) => state.anggota.allItems);
  const simpananList = useAppSelector((state) => state.simpanan.allItems);
  const accounts = useAppSelector((state) => state.simpanan.accounts);
  const jenisSimpananItems = useAppSelector((state) => state.simpanan.jenisSimpananItems);

  const [isLoading, setIsLoading] = useState(false);

  // Auto-fetch data on mount jika belum lengkap
  const loadData = async (force = false) => {
    setIsLoading(true);
    try {
      await Promise.all([
        dispatch(fetchAnggota({ force })).unwrap().catch(() => { }),
        dispatch(fetchSimpanan({ force })).unwrap().catch(() => { }),
        dispatch(fetchSimpananAccounts({ all: true, force })).unwrap().catch(() => { }),
        dispatch(fetchJenisSimpanan({ force })).unwrap().catch(() => { }),
      ]);
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    if (anggotaList.length === 0 || simpananList.length === 0 || accounts.length === 0) {
      loadData(false);
    }
  }, [dispatch, anggotaList.length, simpananList.length, accounts.length]);

  // Resolusi Anggota: id bisa berupa public slug, id_anggota, id_simpanan, atau no_rekening
  const member = useMemo(() => {
    if (!id) return null;

    // 1. Cek langsung ke daftar anggota (mendukung public slug & nomor_anggota)
    const byAnggotaId = anggotaList.find((x) =>
      matchesPublicId(
        id,
        x.id,
        (x as any).id_anggota,
        x.memberNumber,
        (x as any).nomor_anggota,
      )
    );
    if (byAnggotaId) return byAnggotaId;

    // 2. Cek apakah id adalah public slug / id_simpanan / no_rekening
    const matchedAccount = accounts.find((a) =>
      matchesPublicId(
        id,
        a.id_simpanan,
        a.id,
        a.nomor_rekening_simpanan,
        a.id_anggota,
        (a.anggota as any)?.nomor_anggota,
      )
    );
    if (matchedAccount) {
      const accMemberId = matchedAccount.id_anggota ?? (matchedAccount.anggota as any)?.id_anggota;
      if (accMemberId) {
        const found = anggotaList.find(
          (x) => String(x.id ?? (x as any).id_anggota) === String(accMemberId)
        );
        if (found) return found;
      }
      if (matchedAccount.anggota) {
        return {
          id: String(matchedAccount.id_anggota),
          id_anggota: matchedAccount.id_anggota,
          fullName: matchedAccount.anggota.nama_lengkap,
          nama_lengkap: matchedAccount.anggota.nama_lengkap,
          memberNumber: matchedAccount.anggota.nomor_anggota,
          nomor_anggota: matchedAccount.anggota.nomor_anggota,
          status: matchedAccount.anggota.status_keanggotaan || "aktif",
        } as any;
      }
    }

    return null;
  }, [id, anggotaList, accounts]);

  const memberIdStr = member ? String(member.id ?? (member as any).id_anggota) : "";

  // Rekening-rekening yang dimiliki anggota ini
  const memberAccounts = useMemo(() => {
    if (!memberIdStr) return [];
    return accounts.filter((a) => String(a.id_anggota) === memberIdStr);
  }, [accounts, memberIdStr]);

  // Transaksi anggota ini
  const memberTransactions = useMemo(() => {
    if (!memberIdStr) return [];
    return simpananList.filter(
      (entry) => String(entry.memberId ?? (entry as any).id_anggota) === memberIdStr
    );
  }, [simpananList, memberIdStr]);

  // Transaksi sah vs antrean
  const { sahTransactions, pendingTransactions, balanceMap } = useMemo(() => {
    const sah: SimpananTransaksi[] = [];
    const pending: SimpananTransaksi[] = [];

    memberTransactions.forEach((entry) => {
      const st = String(entry.status || "").toLowerCase();
      if (st === "menunggu") {
        pending.push(entry);
      } else if (st === "diterima" || st === "terverifikasi") {
        sah.push(entry);
      }
    });

    // Urutkan ascending untuk menghitung running balance
    const sorted = [...sah].sort((a, b) => {
      const dateA = a.transactionDate || (a as any).tanggal_pembayaran || "";
      const dateB = b.transactionDate || (b as any).tanggal_pembayaran || "";
      return dateA.localeCompare(dateB);
    });

    const bMap = new Map<string, number>();
    let running = 0;
    sorted.forEach((item) => {
      const amount = Number(item.amount || (item as any).nominal || 0);
      const isSetor = (item as any).jenis_transaksi !== "tarik";
      running += isSetor ? amount : -amount;
      const key = String(item.id_transaksi_simpanan ?? item.id);
      bMap.set(key, running);
    });

    return {
      sahTransactions: sah.sort((a, b) => {
        const dateA = a.transactionDate || (a as any).tanggal_pembayaran || "";
        const dateB = b.transactionDate || (b as any).tanggal_pembayaran || "";
        return dateB.localeCompare(dateA);
      }),
      pendingTransactions: pending,
      balanceMap: bMap,
    };
  }, [memberTransactions]);

  // Standar simpanan
  const targetSp =
    Number(
      jenisSimpananItems.find((j) => String(j.kode || "").toUpperCase() === "POKOK")
        ?.nominal_standar
    ) || 1_000_000;

  const monthlySavingsAmount =
    Number(
      jenisSimpananItems.find((j) => String(j.kode || "").toUpperCase() === "WAJIB")
        ?.nominal_standar
    ) ||
    COOPERATIVE_RULES.MONTHLY_SAVINGS ||
    50_000;

  // Akumulasi Saldo Sah Per Kategori
  const balances = useMemo(() => {
    let pokok = 0;
    let wajib = 0;
    let sukarela = 0;

    sahTransactions.forEach((entry) => {
      const amount = Number(entry.amount || (entry as any).nominal || 0);
      const isSetor = (entry as any).jenis_transaksi !== "tarik";
      const signed = isSetor ? amount : -amount;
      const typeStr = String(entry.type || (entry as any).jenis_simpanan || "").toUpperCase();

      if (typeStr.includes("POKOK")) {
        pokok += signed;
      } else if (typeStr.includes("WAJIB")) {
        wajib += signed;
      } else {
        sukarela += signed;
      }
    });

    return {
      pokok,
      wajib,
      sukarela,
      total: pokok + wajib + sukarela,
    };
  }, [sahTransactions]);

  if (!member) {
    if (isLoading) {
      return (
        <div className="p-12 text-center text-[#526158]">
          <RefreshCw className="w-8 h-8 mx-auto mb-2 animate-spin text-[#09A46E]" />
          <p>Sedang memuat data rekening simpanan anggota...</p>
        </div>
      );
    }
    return (
      <EmptyState
        title="Rekening Tidak Ditemukan"
        description="Data anggota atau rekening simpanan yang Anda cari tidak ditemukan di sistem."
        action={
          <Link
            to={ROUTES.admin.simpanan.rekening.root}
            className="inline-flex items-center text-[#09A46E] font-semibold text-sm hover:underline"
          >
            <ArrowLeft className="w-4 h-4 mr-1" /> Kembali ke Daftar Rekening
          </Link>
        }
      />
    );
  }

  // Kolom Mutasi Rekening
  const columnsMutasi: Column<SimpananTransaksi>[] = [
    {
      key: "d",
      header: "Tanggal",
      render: (r) => fmtDate(r.transactionDate || (r as any).tanggal_pembayaran),
    },
    {
      key: "f",
      header: "No. Referensi",
      render: (r) => (
        <span className="font-mono text-xs text-[#526158]">
          {r.referenceNumber || (r as any).nomor_referensi || "-"}
        </span>
      ),
    },
    {
      key: "t",
      header: "Jenis Simpanan",
      render: (r) => {
        const typeStr = String(r.type || (r as any).jenis_simpanan || "SIMPANAN").toUpperCase();
        let variant: "info" | "neutral" | "warning" = "info";
        if (typeStr.includes("WAJIB")) variant = "neutral";
        if (typeStr.includes("SUKARELA")) variant = "warning";
        return (
          <Badge variant={variant} size="sm">
            {typeStr}
          </Badge>
        );
      },
    },
    {
      key: "j",
      header: "Arus",
      render: (r) => {
        const isSetor = (r as any).jenis_transaksi !== "tarik";
        return (
          <Badge variant={isSetor ? "success" : "danger"} size="sm">
            {isSetor ? "Setoran" : "Penarikan"}
          </Badge>
        );
      },
    },
    {
      key: "a",
      header: "Nominal",
      align: "right",
      render: (r) => {
        const isSetor = (r as any).jenis_transaksi !== "tarik";
        const amt = Number(r.amount || (r as any).nominal || 0);
        return (
          <span
            className={`tabular-nums font-semibold ${isSetor ? "text-emerald-700" : "text-rose-600"
              }`}
          >
            {isSetor ? "+" : "-"}
            {rp(amt)}
          </span>
        );
      },
    },
    {
      key: "b",
      header: "Saldo Berjalan",
      align: "right",
      render: (r) => {
        const key = String(r.id_transaksi_simpanan ?? r.id);
        const bal = balanceMap.get(key) ?? 0;
        return <span className="tabular-nums font-bold text-[#17211C]">{rp(bal)}</span>;
      },
    },
  ];

  return (
    <div className="space-y-6">
      <PageHeader
        title={member.fullName || (member as any).nama_lengkap || "Detail Rekening"}
        description={`${member.memberNumber || (member as any).nomor_anggota || "Calon Anggota"
          } • Rekening & Mutasi Simpanan`}
        actions={
          <div className="flex items-center gap-2">
            <Button
              variant="outline"
              size="sm"
              onClick={() => loadData(true)}
              disabled={isLoading}
            >
              <RefreshCw className={`w-4 h-4 mr-1.5 ${isLoading ? "animate-spin" : ""}`} />
              Segarkan
            </Button>
            <Link
              to={ROUTES.admin.simpanan.rekening.root}
              className="inline-flex items-center px-3 py-1.5 text-xs font-semibold text-[#526158] hover:text-[#17211C] bg-[#F0F4F1] hover:bg-[#E2EAE4] rounded-xl transition"
            >
              <ArrowLeft className="w-4 h-4 mr-1" /> Kembali
            </Link>
          </div>
        }
      />

      {/* KPI Cards Ringkasan Simpanan Sah */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Simpanan Pokok"
          value={rp(balances.pokok)}
          subValue={balances.pokok >= targetSp ? "Lunas" : `Target ${rp(targetSp)}`}
        />
        <StatCard
          label="Simpanan Wajib"
          value={rp(balances.wajib)}
          subValue={`Ekuivalen ${Math.floor(balances.wajib / monthlySavingsAmount)} bulan`}
        />
        <StatCard
          label="Simpanan Sukarela"
          value={rp(balances.sukarela)}
        />
        <StatCard
          label="Total Simpanan Sah"
          value={rp(balances.total)}
          variant="highlight"
        />
      </div>

      {/* Dana Antrean Verifikasi (Jika ada) */}
      {pendingTransactions.length > 0 && (
        <div className="p-4 bg-amber-50 border border-amber-200 rounded-2xl flex items-start gap-3">
          <Clock className="w-5 h-5 text-amber-600 mt-0.5 shrink-0" />
          <div className="space-y-1">
            <div className="text-sm font-bold text-amber-900">
              Ada {pendingTransactions.length} Setoran Dalam Antrean Verifikasi
            </div>
            <p className="text-xs text-amber-800">
              Total nominal setoran yang sedang menunggu persetujuan bendahara:{" "}
              <strong>
                {rp(
                  pendingTransactions.reduce(
                    (s, t) => s + Number(t.amount || (t as any).nominal || 0),
                    0
                  )
                )}
              </strong>
              . Nominal ini belum memengaruhi saldo aktif sampai transaksi dinyatakan sah (diterima).
            </p>
          </div>
        </div>
      )}

      {/* Daftar Akun Rekening Fisik DB Milik Anggota */}
      <Card title="Daftar Rekening Simpanan">
        {memberAccounts.length === 0 ? (
          <p className="text-xs text-[#526158] py-2">
            Belum ada nomor rekening simpanan resmi yang terdaftar untuk anggota ini.
          </p>
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
            {memberAccounts.map((acc) => (
              <div
                key={String(acc.id_simpanan ?? acc.id)}
                className="p-3.5 bg-[#F8FAF7] rounded-xl border border-[#DCE3DE] space-y-2"
              >
                <div className="flex items-center justify-between">
                  <span className="font-mono font-bold text-xs text-[#09A46E]">
                    {acc.nomor_rekening_simpanan || `#${acc.id_simpanan ?? acc.id}`}
                  </span>
                  <Badge
                    variant={String(acc.status || "").toLowerCase() === "aktif" ? "success" : "danger"}
                    size="sm"
                  >
                    {acc.status || "Aktif"}
                  </Badge>
                </div>
                <div>
                  <div className="text-xs font-semibold text-[#17211C]">
                    {acc.jenis_simpanan?.nama || "Simpanan"}
                  </div>
                  <div className="text-sm font-bold text-emerald-700">
                    Saldo: {rp(Number(acc.saldo || 0))}
                  </div>
                </div>
                {acc.target_simpanan && Number(acc.target_simpanan) > 0 && (
                  <div className="text-[11px] text-[#526158]">
                    Target: {rp(Number(acc.target_simpanan))}
                  </div>
                )}
              </div>
            ))}
          </div>
        )}
      </Card>

      {/* Mutasi Rekening Sah */}
      <Card title="Riwayat Mutasi Transaksi Sah">
        <DataTable
          rows={sahTransactions}
          columns={columnsMutasi}
          rowKey={(r) => String(r.id_transaksi_simpanan ?? r.id)}
          emptyTitle="Belum Ada Mutasi Transaksi"
          emptyDescription="Transaksi simpanan yang sudah diverifikasi akan tampil di sini."
        />
      </Card>
    </div>
  );
}
