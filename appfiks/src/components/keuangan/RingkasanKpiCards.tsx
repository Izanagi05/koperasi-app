import { StatCard } from "@/components/ui/StatCard";
import { Button } from "@/components/ui/Button";
import { rp } from "@/utils/format";
import type { KeuanganOverview } from "@/services/api/keuanganApi";

const IconRefresh = ({ size = 16, className = "" }: { size?: number; className?: string }) => (
  <svg
    className={className}
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    strokeWidth={1.5}
    strokeLinecap="round"
    strokeLinejoin="round"
  >
    <path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67" />
  </svg>
);

interface Props {
  overview?: KeuanganOverview | null;
  computedKasBank?: number;
  computedSimpanan?: number;
  computedPiutang?: number;
  computedPendapatan?: number;
  computedBeban?: number;
  isLoading?: boolean;
  onRefresh?: () => void;
}

export const RingkasanKpiCards = ({
  overview,
  computedKasBank = 0,
  computedSimpanan = 0,
  computedPiutang = 0,
  computedPendapatan = 0,
  computedBeban = 0,
  isLoading = false,
  onRefresh,
}: Props) => {
  const totalAset = overview?.totalAset ?? (computedKasBank + computedPiutang);
  const saldoKas = overview?.saldoKas ?? computedKasBank;
  const totalSimpanan = overview?.totalSimpanan ?? computedSimpanan;
  const totalPiutang = overview?.totalPiutang ?? computedPiutang;
  const totalBukuAset = (overview as any)?.totalNilaiBukuAset ?? 0;
  const nilaiPersediaan = (overview as any)?.nilaiPersediaan ?? 0;
  const totalPendapatan = (overview as any)?.totalPendapatan ?? computedPendapatan;
  const totalBeban = (overview as any)?.totalBeban ?? computedBeban;
  const shuBerjalan = (overview as any)?.shuBerjalan ?? (totalPendapatan - totalBeban);

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-base font-bold text-[#17211C]">Ikhtisar Keuangan Real-Time</h2>
          <p className="text-xs text-[#526158]">Posisi likuiditas kas/bank, aset, piutang, dan simpanan koperasi</p>
        </div>
        {onRefresh && (
          <Button
            variant="secondary"
            size="sm"
            onClick={onRefresh}
            disabled={isLoading}
            className="flex items-center gap-1.5 text-xs"
          >
            <IconRefresh size={14} className={isLoading ? "animate-spin" : ""} />
            {isLoading ? "Menyinkronkan..." : "Sinkronkan Data"}
          </Button>
        )}
      </div>

      {/* SEKSI 1: DATA KEUANGAN LIKUID (KAS & BANK — MENCAKUP SIMPANAN POKOK & WAJIB) */}
      <div className="space-y-2">
        <div className="flex items-center justify-between">
          <span className="text-[11px] font-bold uppercase tracking-wider text-[#09A46E]">
            1. Data Keuangan Likuid (Kas &amp; Bank — Mencakup Simpanan Pokok &amp; Wajib)
          </span>
          <span className="text-[11px] text-[#7A857F]">
            Dana Likuid Operasional Simpan Pinjam
          </span>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <StatCard
            label="Saldo Kas & Bank (Likuid)"
            value={rp(saldoKas)}
            variant="highlight"
            subValue="Mencakup dana Simpok & Simwa"
          />
          <StatCard
            label="Total Simpanan Anggota"
            value={rp(totalSimpanan)}
            subValue="Simpanan Pokok, Wajib & Sukarela"
          />
          <StatCard
            label="Sisa Piutang Pinjaman"
            value={rp(totalPiutang)}
            subValue={`${overview?.activeLoansCount ?? 0} pinjaman berjalan`}
          />
          <StatCard
            label="Estimasi SHU Berjalan"
            value={rp(shuBerjalan)}
            variant={shuBerjalan >= 0 ? "default" : "highlight"}
            subValue={`Termasuk biaya admin • Beban ${rp(totalBeban)}`}
          />
        </div>
      </div>

      {/* SEKSI 2: ASET TETAP & INVENTARIS (NON-LIKUID — DIPISAHKAN DARI KAS & BANK) */}
      <div className="space-y-2 pt-2 border-t border-[#E4EDE8]">
        <div className="flex items-center justify-between">
          <span className="text-[11px] font-bold uppercase tracking-wider text-[#526158]">
            2. Aset Tetap &amp; Inventaris Kantor (Non-Likuid — Terpisah dari Kas &amp; Bank)
          </span>
          <span className="text-[11px] text-[#7A857F]">
            Tidak tercampur dengan saldo likuid Simpok/Simwa
          </span>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <StatCard
            label="Nilai Buku Aset & Inventaris"
            value={rp(totalBukuAset)}
            subValue="Inventaris kantor (setelah penyusutan)"
          />
          <StatCard
            label="Nilai Persediaan Unit Usaha"
            value={rp(nilaiPersediaan)}
            subValue="Stok barang dagang aktif"
          />
          <StatCard
            label="Pendapatan Operasional & Admin"
            value={rp(totalPendapatan)}
            subValue="Jasa usaha & biaya admin pinjaman"
          />
          <StatCard
            label="Total Kekayaan Koperasi"
            value={rp(totalAset)}
            subValue="Gabungan Likuid + Piutang + Inventaris"
          />
        </div>
      </div>
    </div>
  );
};
export default RingkasanKpiCards;
