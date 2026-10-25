import type { MemberStatus } from "@/types/auth";
import { ROUTES } from "./routes";

export type NavItem = { label: string; to: string };

export const ADMIN_MENU: NavItem[] = [
  { label: "Dashboard", to: ROUTES.admin.dashboard.root },
  { label: "Keanggotaan", to: ROUTES.admin.keanggotaan.root },
  { label: "Simpanan", to: ROUTES.admin.simpanan.root },
  { label: "Pinjaman", to: ROUTES.admin.pinjaman.root },
  { label: "Keuangan", to: ROUTES.admin.keuangan.root },
  { label: "Persediaan", to: ROUTES.admin.persediaan.root },
  { label: "Inventaris Kantor", to: ROUTES.admin.inventarisKantor.root },
  { label: "Akuntansi", to: ROUTES.admin.akuntansi.root },
  { label: "Laporan", to: ROUTES.admin.laporan.root },
  { label: "SHU", to: ROUTES.admin.shu.root },
  { label: "Konten", to: ROUTES.admin.konten.root },
  { label: "Pengguna", to: ROUTES.admin.pengguna.root },
  { label: "Peran", to: ROUTES.admin.peran },
  { label: "Hak Akses", to: ROUTES.admin.hakAkses },
  { label: "Audit Log", to: ROUTES.admin.auditLog },
  { label: "Pengaturan", to: ROUTES.admin.pengaturan },
];

export const MEMBER_MENU: Record<MemberStatus, NavItem[]> = {
  calon: [
    { label: "Dashboard", to: ROUTES.calonAnggota.dashboard },
    { label: "Profil", to: ROUTES.calonAnggota.profil },
    { label: "Status Pendaftaran", to: ROUTES.calonAnggota.statusPendaftaran },
    { label: "Dokumen", to: ROUTES.calonAnggota.dokumen },
    { label: "Simpanan Pokok", to: ROUTES.calonAnggota.simpananPokok.root },
    { label: "Riwayat Pembayaran", to: ROUTES.calonAnggota.riwayatPembayaran },
  ],
  anggota: [
    { label: "Dashboard", to: ROUTES.anggota.dashboard },
    { label: "Profil", to: ROUTES.anggota.profil },
    { label: "Simpanan", to: ROUTES.anggota.simpanan.root },
    { label: "Pinjaman", to: ROUTES.anggota.pinjaman.root },
    { label: "Riwayat Transaksi", to: ROUTES.anggota.riwayatTransaksi },
    { label: "SHU", to: ROUTES.anggota.shu.root },
  ],
};
