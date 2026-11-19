import { useMemo } from "react";
import { useAppSelector } from "@/store/hooks";
import { Badge } from "@/components/ui/Badge";
import { MemberTransactionsSkeleton } from "@/components/ui/Skeleton";
import {
  IconTransaksi,
  IconArrowDownLeft,
  IconArrowUpRight,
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
}

export default function AnggotaRiwayatTransaksiPage() {
  const currentPengguna = useAppSelector((state) => state.autentikasi.currentUser);
  const anggota = useAppSelector((state) => state.anggota.allItems);
  const simpanan = useAppSelector((state) => state.simpanan.allItems);
  const pinjaman = useAppSelector((state) => state.pinjaman.allItems);
  const cashTransaksi = useAppSelector((state) => state.keuangan.cashTransactions);
  const loadingSimpanan = useAppSelector((state) => state.simpanan.loadingAll);
  const loadingPinjaman = useAppSelector((state) => state.pinjaman.loadingAll);

  const anggotaProfile = anggota.find(
    (m) =>
    m.userId === currentPengguna?.id ||
    m.id === (currentPengguna as any)?.memberId,
  );

  const anggotaId = anggotaProfile?.id || "MEM-001";

  const anggotaSimpanan = simpanan.filter(
    (s) => s.memberId === anggotaId,
  );

  const anggotaCash = cashTransaksi.filter((c) => {
    const dataPinjaman = pinjaman.find(
      (l) =>
        l.id === c.relatedId &&
        l.memberId === anggotaId,
    );

    return !!dataPinjaman || c.relatedId === anggotaId;
  });

  const mergedList: MergedTx[] = useMemo(() => {
    return [
      ...anggotaSimpanan.map((s) => ({
        id: s.id,
        ref: s.referenceNumber || (s as any).nomor_referensi || "-",
        date: s.transactionDate || (s as any).tanggal_pembayaran || "-",
        title:
          s.type === "POKOK"
            ? "Setoran Simpanan Pokok"
            : s.type === "WAJIB"
              ? "Setoran Simpanan Wajib"
              : "Setoran Simpanan Sukarela",
        category: "SIMPANAN" as const,
        amount: s.amount,
        type: ((s as any).jenis_transaksi === "tarik" ? "OUT" : "IN") as "IN" | "OUT",
        author: s.recordedBy || "Kasir / Bendahara",
      })),

      ...anggotaCash.map((c) => ({
        id: c.id,
        ref: c.referenceNumber || "-",
        date: c.date,
        title: c.description,
        category: "PINJAMAN" as const,
        amount: c.amount,
        type: (c.type === "INCOME" ? "IN" : "OUT") as "IN" | "OUT",
        author: c.recordedBy || "Petugas Kasir",
      })),
    ].sort(
      (a, b) =>
        new Date(b.date).getTime() -
        new Date(a.date).getTime(),
    );
  }, [anggotaSimpanan, anggotaCash]);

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
        header: "No. Bukti",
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
            <div className="flex items-center gap-1.5 text-xs text-[#17211C] font-medium">
              <span
                className={`p-1 rounded-md shrink-0 ${isInflow
                    ? "bg-emerald-100 text-emerald-800"
                    : "bg-amber-100 text-amber-800"
                  }`}
              >
                {isInflow ? (
                  <IconArrowDownLeft size={12} />
                ) : (
                  <IconArrowUpRight size={12} />
                )}
              </span>
              <span>{tx.title}</span>
            </div>
          );
        },
      },
      {
        key: "author",
        header: "Petugas",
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
              className={`font-bold font-mono whitespace-nowrap tabular-nums ${isInflow ? "text-emerald-700" : "text-stone-900"
                }`}
            >
              {isInflow ? "+" : "-"}
              {rp(tx.amount)}
            </span>
          );
        },
      },
    ];

    if ((loadingSimpanan || loadingPinjaman) && simpanan.length === 0 && pinjaman.length === 0) {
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
            Seluruh catatan mutasi simpanan, pencairan pinjaman,
            dan pembayaran cicilan yang tercatat resmi di buku kas koperasi.
          </p>
        </div>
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
