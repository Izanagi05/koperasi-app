import { Link } from "react-router-dom";
import {
  ArrowRight,
  ArrowUpDown,
  BarChart3,
  Package,
  Receipt,
  ShoppingCart,
  Tag,
} from "lucide-react";
import { ROUTES } from "@/config/routes";

interface Props {
  itemCount: number;
  categoryCount: number;
  purchaseCount: number;
  saleCount: number;
}

export default function PersediaanQuickLinks({
  itemCount,
  categoryCount,
  purchaseCount,
  saleCount,
}: Props) {
  const links = [
    {
      to: ROUTES.admin.persediaan.barang.root,
      title: "Master Barang",
      description: `${itemCount} jenis barang`,
      Icon: Package,
    },
    {
      to: ROUTES.admin.persediaan.kategori,
      title: "Kategori Barang",
      description: `${categoryCount} kategori`,
      Icon: Tag,
    },
    {
      to: ROUTES.admin.persediaan.pembelian.root,
      title: "Pembelian Barang",
      description: `${purchaseCount} dokumen pembelian`,
      Icon: ShoppingCart,
    },
    {
      to: ROUTES.admin.persediaan.penjualan.root,
      title: "Penjualan / Kasir",
      description: `${saleCount} dokumen penjualan`,
      Icon: Receipt,
    },
    {
      to: ROUTES.admin.persediaan.mutasi,
      title: "Mutasi & Penyesuaian Stok",
      description: "Kartu stok dan stock opname",
      Icon: ArrowUpDown,
    },
    {
      to: ROUTES.admin.persediaan.laporan,
      title: "Laporan Persediaan",
      description: "Rekap stok dan nilai persediaan",
      Icon: BarChart3,
    },
  ];

  return (
    <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
      {links.map((link) => {
        const { Icon } = link;
        return (
          <Link
            key={link.to}
            to={link.to}
            className="group rounded-xl border border-[#DCE3DE] bg-white p-5 transition hover:border-[#09A46E]/50 hover:shadow-md"
          >
            <div className="flex items-start justify-between gap-3">
              <div>
                <div className="font-bold text-sm text-[#17211C]">
                  {link.title}
                </div>
                <div className="mt-1 text-xs text-[#526158]">
                  {link.description}
                </div>
              </div>

              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[#E8F7F1] text-[#09A46E] transition-colors group-hover:bg-[#09A46E] group-hover:text-white">
                <Icon className="h-4 w-4" />
              </span>
            </div>

            <div className="mt-4 inline-flex items-center gap-1 text-xs font-semibold text-[#09A46E] group-hover:underline">
              <span>Buka modul</span>
              <ArrowRight className="h-3.5 w-3.5" />
            </div>
          </Link>
        );
      })}
    </div>
  );
}