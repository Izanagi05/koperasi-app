import {
  FileClock,
  HandCoins,
  Landmark,
  LayoutDashboard,
  Settings,
  ShieldCheck,
  Users,
  WalletCards,
  type LucideIcon,
} from "lucide-react";

export interface NavLeaf {
  label: string;
  route: string;
  perm: string;
  icon?: LucideIcon;
  children?: undefined;
}
export interface NavGroup {
  label: string;
  icon: LucideIcon;
  children: NavLeaf[];
  route?: undefined;
  perm?: undefined;
}
export type NavItem = NavLeaf | NavGroup;

export const nav: NavItem[] = [
  { label: "Dashboard", icon: LayoutDashboard, route: "dashboard", perm: "dashboard.lihat" },
  { label: "Anggota", icon: Users, route: "anggota", perm: "anggota.lihat" },
  {
    label: "Simpanan",
    icon: WalletCards,
    children: [
      { label: "Data Simpanan", route: "simpanan", perm: "simpanan.lihat" },
      {
        label: "Transaksi Simpanan",
        route: "transaksi-simpanan",
        perm: "transaksi_simpanan.lihat",
      },
    ],
  },
  {
    label: "Pinjaman",
    icon: HandCoins,
    children: [
      { label: "Pengajuan", route: "pengajuan", perm: "pinjaman.lihat" },
      { label: "Persetujuan", route: "persetujuan", perm: "persetujuan.lihat" },
      { label: "Pencairan", route: "pencairan", perm: "pencairan.lihat" },
      { label: "Periode", route: "periode", perm: "periode_pinjaman.lihat" },
      { label: "Angsuran", route: "angsuran", perm: "angsuran.lihat" },
      { label: "Pembayaran", route: "pembayaran", perm: "pembayaran.lihat" },
    ],
  },
  {
    label: "Keuangan",
    icon: Landmark,
    children: [
      { label: "Transaksi Keuangan", route: "keuangan", perm: "keuangan.lihat" },
      { label: "Kas", route: "kas", perm: "kas.lihat" },
      { label: "Jenis Transaksi", route: "jenis-transaksi", perm: "jenis_transaksi.lihat" },
    ],
  },
  {
    label: "Pengguna & Peran",
    icon: ShieldCheck,
    children: [
      { label: "Pengguna", route: "pengguna", perm: "pengguna.lihat" },
      { label: "Peran", route: "peran", perm: "peran.lihat" },
      { label: "Hak Akses", route: "hak-akses", perm: "hak_akses.lihat" },
      { label: "Matriks Peran", route: "matriks", perm: "hak_akses.lihat" },
    ],
  },
  { label: "Log Audit", icon: FileClock, route: "audit", perm: "audit.lihat" },
  { label: "Pengaturan", icon: Settings, route: "pengaturan", perm: "pengaturan.lihat" },
];
