import { useEffect, useMemo } from "react";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { fetchSimpanan } from "@/store/slices/simpananSlice";
import { fetchPinjamanSaya } from "@/store/slices/pinjamanSlice";
import { fetchAnggota } from "@/store/slices/anggotaSlice";
import { Badge } from "@/components/ui/Badge";
import { StatCard } from "@/components/ui/StatCard";
import { MemberTransactionsSkeleton } from "@/components/ui/Skeleton";
import {
  IconTransaksi,
  IconArrowDownLeft,
  IconArrowUpRight,
  IconSimpanan,
  IconPinjaman,
} from "@/components/ui/Icons";
import { BaseTable, type BaseTableColumn, type BaseTableFilter } from "@/components/ui/BaseTable";
import { rp } from "@/utils/format";

interface MergedTx {
  id: string;
  ref: string;
  date: string;
  title: string;
  category: "SIMPANAN" | "PINJAMAN";
  amount: number;
  type: "IN" | "OUT";
  author: string;
  status?: string;
}

export default function AnggotaRiwayatTransaksiPage() {
  const dispatch = useAppDispatch();
  const currentPengguna = useAppSelector((state) => state.autentikasi.currentUser);
  const anggota = useAppSelector((state) => state.anggota.allItems);
  const simpanan = useAppSelector((state) => state.simpanan.allItems);
  const myPinjaman = useAppSelector((state) => state.pinjaman.myItems);
  const allPinjaman = useAppSelector((state) => state.pinjaman.allItems);
  const loadingSimpanan = useAppSelector((state) => state.simpanan.loadingAll);
  const loadingPinjaman = useAppSelector((state) => state.pinjaman.loadingAll);

  // Ambil data terbaru saat halaman dimuat
  useEffect(() => {
    void dispatch(fetchSimpanan({ force: true }));
    void dispatch(fetchPinjamanSaya({ force: true }));
    void dispatch(fetchAnggota({ force: true }));
  }, [dispatch]);

  // Resolusi profil anggota yang sedang login
  const anggotaProfile = useMemo(() => {
    return anggota.find(
      (m: any) =>
        Number(m.userId ?? m.id_user) === Number(currentPengguna?.id) ||
        String(m.id ?? m.id_anggota) === String(currentPengguna?.memberId)
    );
  }, [anggota, currentPengguna]);

  const resolvedAnggotaId =
    anggotaProfile?.id ??
    (anggotaProfile as any)?.id_anggota ??
    currentPengguna?.memberId ??
    "";

  // Helper pencocokan kepemilikan data anggota
  const isMyRecord = (rawId: any) => {
    if (!rawId) return false;
    const s = String(rawId);
    return (
      s === String(resolvedAnggotaId) ||
      s === String(currentPengguna?.memberId) ||
      s === String(currentPengguna?.id) ||
      s === String((anggotaProfile as any)?.id_anggota)
    );
  };

  // 1. Transaksi Simpanan Milik Anggota
  const anggotaSimpanan = useMemo(() => {
    return (Array.isArray(simpanan) ? simpanan : []).filter((s: any) => {
      const mid = s.memberId ?? s.id_anggota ?? s.simpanan?.id_anggota ?? s.simpanan?.anggota?.id_anggota;
      return isMyRecord(mid);
    });
  }, [simpanan, resolvedAnggotaId, currentPengguna, anggotaProfile]);

  // 2. Daftar Pinjaman Milik Anggota
  const pinjamanList = useMemo(() => {
    const list = myPinjaman.length > 0 ? myPinjaman : allPinjaman;
    return (Array.isArray(list) ? list : []).filter((l: any) => {
      const mid = l.id_anggota ?? l.memberId ?? l.anggota?.id_anggota;
      return isMyRecord(mid);
    });
  }, [myPinjaman, allPinjaman, resolvedAnggotaId, currentPengguna, anggotaProfile]);

  // Agregasi seluruh mutasi keuangan anggota
  const mergedList: MergedTx[] = useMemo(() => {
    const list: MergedTx[] = [];

    // A. Masukkan seluruh transaksi simpanan (Setoran & Penarikan)
    anggotaSimpanan.forEach((s: any) => {
      const isTarik = String(s.jenis_transaksi ?? "").toLowerCase() === "tarik";
      const typeCode = String(
        s.simpanan?.jenis_simpanan?.kode ??
        s.simpanan?.jenisSimpanan?.kode ??
        s.tipe ??
        s.type ??
        s.jenis_simpanan ??
        ""
      ).toUpperCase();

      let title = isTarik ? "Penarikan Simpanan" : "Setoran Simpanan";
      if (typeCode.includes("POKOK") || Number(s.id_jenis_simpanan) === 1) {
        title = isTarik ? "Penarikan Simpanan Pokok" : "Setoran Simpanan Pokok";
      } else if (typeCode.includes("WAJIB") || Number(s.id_jenis_simpanan) === 2) {
        title = isTarik ? "Penarikan Simpanan Wajib" : "Setoran Simpanan Wajib";
      } else if (typeCode.includes("SUKARELA") || Number(s.id_jenis_simpanan) === 3) {
        title = isTarik ? "Penarikan Simpanan Sukarela" : "Setoran Simpanan Sukarela";
      }

      list.push({
        id: `simp-${s.id ?? s.id_transaksi_simpanan}`,
        ref: s.referenceNumber || s.nomor_transaksi || s.nomor_referensi || `TRX-SIMP-${s.id ?? s.id_transaksi_simpanan}`,
        date: s.transactionDate || s.tanggal_transaksi || (s.created_at ? String(s.created_at).slice(0, 10) : "-"),
        title,
        category: "SIMPANAN",
        amount: Number(s.amount ?? s.nominal ?? 0),
        type: isTarik ? "OUT" : "IN",
        author: s.recordedBy || s.pencatat?.name || "Kasir / Bendahara",
        status: s.status,
      });
    });

    // B. Masukkan transaksi pinjaman (Pencairan dana masuk & Pembayaran angsuran keluar)
    pinjamanList.forEach((l: any) => {
      const loanNo = l.nomor_pengajuan ?? l.loanNumber ?? `PJM-${l.id_pinjaman ?? l.id}`;

      // B1. Pencairan Pinjaman (Dana Masuk ke Rekening Anggota)
      const pencairanList = Array.isArray(l.pencairan) ? l.pencairan : [];
      pencairanList.forEach((c: any) => {
        list.push({
          id: `cair-${c.id_pencairan ?? c.id}`,
          ref: c.nomor_referensi || `CAIR-${c.id_pencairan ?? c.id}`,
          date: c.tanggal_pencairan || (c.created_at ? String(c.created_at).slice(0, 10) : "-"),
          title: `Pencairan Modal Pinjaman (${loanNo})`,
          category: "PINJAMAN",
          amount: Number(c.nominal ?? 0),
          type: "IN",
          author: c.petugas?.name || "Bendahara Koperasi",
          status: c.status,
        });
      });

      // B2. Pembayaran Angsuran Pinjaman (Dana Keluar dari Anggota)
      const pembayaranList = Array.isArray(l.pembayaran) ? l.pembayaran : [];
      pembayaranList.forEach((p: any) => {
        list.push({
          id: `bayar-${p.id_pembayaran_pinjaman ?? p.id}`,
          ref: p.nomor_kwitansi || `KWT-${p.id_pembayaran_pinjaman ?? p.id}`,
          date: p.tanggal_pembayaran || (p.created_at ? String(p.created_at).slice(0, 10) : "-"),
          title: `Pembayaran Angsuran Pinjaman (${loanNo})`,
          category: "PINJAMAN",
          amount: Number(p.nominal ?? 0),
          type: "OUT",
          author: p.petugas?.name || "Petugas Kasir",
          status: p.status,
        });
      });
    });

    // Urutkan transaksi terbaru di atas
    return list.sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
  }, [anggotaSimpanan, pinjamanList]);

  // Statistik akumulasi
  const totalInflow = useMemo(() => {
    return mergedList
      .filter((tx) => tx.type === "IN")
      .reduce((sum, tx) => sum + tx.amount, 0);
  }, [mergedList]);

  const totalOutflow = useMemo(() => {
    return mergedList
      .filter((tx) => tx.type === "OUT")
      .reduce((sum, tx) => sum + tx.amount, 0);
  }, [mergedList]);

  const filters: BaseTableFilter[] = [
    { value: "ALL", label: `Semua Transaksi (${mergedList.length})`, all: true },
    { value: "SIMPANAN", label: "Simpanan" },
    { value: "PINJAMAN", label: "Pinjaman & Cicilan" },
  ];

  const columns: BaseTableColumn<MergedTx>[] = [
    {
      key: "date",
      header: "Tanggal",
      render: (tx) => (
        <span className="text-xs text-[#526158] whitespace-nowrap">
          {tx.date}
        </span>
      ),
    },
    {
      key: "ref",
      header: "No. Bukti / Kwitansi",
      render: (tx) => (
        <span className="font-mono text-xs text-[#09A46E] font-bold whitespace-nowrap">
          {tx.ref}
        </span>
      ),
    },
    {
      key: "category",
      header: "Kategori",
      render: (tx) => (
        <Badge
          variant={tx.category === "SIMPANAN" ? "emerald" : "info"}
          size="sm"
        >
          {tx.category}
        </Badge>
      ),
    },
    {
      key: "title",
      header: "Deskripsi Transaksi",
      render: (tx) => {
        const isInflow = tx.type === "IN";
        return (
          <div className="flex items-center gap-2 text-xs text-[#17211C] font-medium">
            <span
              className={`p-1.5 rounded-lg shrink-0 ${
                isInflow
                  ? "bg-emerald-100 text-emerald-800"
                  : "bg-amber-100 text-amber-800"
              }`}
            >
              {isInflow ? (
                <IconArrowDownLeft size={13} />
              ) : (
                <IconArrowUpRight size={13} />
              )}
            </span>
            <div>
              <div className="font-semibold">{tx.title}</div>
              <div className="text-[11px] text-[#7A857F]">
                {isInflow ? "Dana Masuk (Penerimaan)" : "Dana Keluar (Pengeluaran)"}
              </div>
            </div>
          </div>
        );
      },
    },
    {
      key: "author",
      header: "Petugas / Kanal",
      render: (tx) => (
        <span className="text-xs text-[#526158] whitespace-nowrap">
          {tx.author}
        </span>
      ),
    },
    {
      key: "amount",
      header: "Nominal",
      align: "right",
      render: (tx) => {
        const isInflow = tx.type === "IN";
        return (
          <span
            className={`font-bold font-mono whitespace-nowrap tabular-nums text-sm ${
              isInflow ? "text-emerald-700" : "text-stone-900"
            }`}
          >
            {isInflow ? "+" : "-"}
            {rp(tx.amount)}
          </span>
        );
      },
    },
  ];

  if ((loadingSimpanan || loadingPinjaman) && mergedList.length === 0) {
    return <MemberTransactionsSkeleton />;
  }

  return (
    <div className="space-y-6 sm:space-y-8">
      {/* Header Bar */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-6 sm:p-7 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <h1 className="text-2xl sm:text-3xl font-extrabold text-[#17211C] tracking-tight">
            Riwayat Transaksi Keuangan
          </h1>
          <p className="text-xs sm:text-sm text-[#526158] mt-0.5">
            Seluruh catatan mutasi simpanan, pencairan pinjaman modal, dan pembayaran cicilan yang tercatat resmi di buku kas koperasi.
          </p>
        </div>
      </div>

      {/* Stat Cards Ringkasan */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <StatCard
          label="Total Riwayat Transaksi"
          value={`${mergedList.length} Transaksi`}
          subValue="Mutasi simpanan & pinjaman"
          icon={<IconTransaksi size={20} />}
        />
        <StatCard
          label="Total Dana Masuk (Inflow)"
          value={rp(totalInflow)}
          subValue="Setoran simpanan + Pencairan pinjaman"
          variant="highlight"
          icon={<IconSimpanan size={20} />}
        />
        <StatCard
          label="Total Dana Keluar (Outflow)"
          value={rp(totalOutflow)}
          subValue="Penarikan simpanan + Bayar angsuran"
          icon={<IconPinjaman size={20} />}
        />
      </div>

      {/* Base Table */}
      <BaseTable<MergedTx>
        title="Daftar Mutasi Kas Anggota"
        description="Data transaksi keuangan anggota terverifikasi pada pembukuan koperasi."
        data={mergedList}
        columns={columns}
        rowKey={(tx) => tx.id}
        searchableText={(tx) => `${tx.ref} ${tx.title} ${tx.author} ${tx.category}`}
        searchPlaceholder="Cari no. bukti, keterangan, atau petugas..."
        filters={filters}
        getFilterValue={(tx) => tx.category}
        defaultFilterValue="ALL"
        emptyIcon={<IconTransaksi size={32} />}
        emptyTitle="Tidak Ada Riwayat Transaksi"
        emptyDescription="Belum ada mutasi keuangan yang tercatat untuk filter ini."
      />
    </div>
  );
}
