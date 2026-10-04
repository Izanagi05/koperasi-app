import type { ReactElement } from "react";
import Dashboard from "@/pages/dashboard-admin/Dashboard";
import AnggotaPage from "@/pages/dashboard-admin/anggota/AnggotaPage";
import SimpananPage from "@/pages/dashboard-admin/simpanan/SimpananPage";
import TransaksiSimpananPage from "@/pages/dashboard-admin/simpanan/TransaksiSimpananPage";
import PengajuanPage from "@/pages/dashboard-admin/pinjaman/PengajuanPage";
import PersetujuanPage from "@/pages/dashboard-admin/pinjaman/PersetujuanPage";
import PencairanPage from "@/pages/dashboard-admin/pinjaman/PencairanPage";
import PeriodePage from "@/pages/dashboard-admin/pinjaman/PeriodePage";
import AngsuranPage from "@/pages/dashboard-admin/pinjaman/AngsuranPage";
import PembayaranPage from "@/pages/dashboard-admin/pinjaman/PembayaranPage";
import TransaksiKeuanganPage from "@/pages/dashboard-admin/keuangan/TransaksiKeuanganPage";
import KasPage from "@/pages/dashboard-admin/keuangan/KasPage";
import JenisTransaksiPage from "@/pages/dashboard-admin/keuangan/JenisTransaksiPage";
import PenggunaPage from "@/pages/dashboard-admin/keamanan/PenggunaPage";
import PeranPage from "@/pages/dashboard-admin/keamanan/PeranPage";
import HakAksesPage from "@/pages/dashboard-admin/keamanan/HakAksesPage";
import MatriksHakAksesPage from "@/pages/dashboard-admin/keamanan/MatriksHakAksesPage";
import LogAuditPage from "@/pages/dashboard-admin/sistem/LogAuditPage";
import PengaturanPage from "@/pages/dashboard-admin/sistem/PengaturanPage";

export interface AppRoute {
  title: string;
  element: ReactElement;
}

/** Kunci = hash route (sesuai src/config/navigation.ts). */
export const routes: Record<string, AppRoute> = {
  dashboard: { title: "Dashboard", element: <Dashboard /> },
  anggota: { title: "Anggota", element: <AnggotaPage /> },
  simpanan: { title: "Data Simpanan", element: <SimpananPage /> },
  "transaksi-simpanan": { title: "Transaksi Simpanan", element: <TransaksiSimpananPage /> },
  pengajuan: { title: "Pengajuan Pinjaman", element: <PengajuanPage /> },
  persetujuan: { title: "Persetujuan Pinjaman", element: <PersetujuanPage /> },
  pencairan: { title: "Pencairan Pinjaman", element: <PencairanPage /> },
  periode: { title: "Periode Pinjaman", element: <PeriodePage /> },
  angsuran: { title: "Angsuran Pinjaman", element: <AngsuranPage /> },
  pembayaran: { title: "Pembayaran Pinjaman", element: <PembayaranPage /> },
  keuangan: { title: "Transaksi Keuangan", element: <TransaksiKeuanganPage /> },
  kas: { title: "Kas", element: <KasPage /> },
  "jenis-transaksi": { title: "Jenis Transaksi", element: <JenisTransaksiPage /> },
  pengguna: { title: "Pengguna", element: <PenggunaPage /> },
  peran: { title: "Peran", element: <PeranPage /> },
  "hak-akses": { title: "Hak Akses", element: <HakAksesPage /> },
  matriks: { title: "Matriks Peran", element: <MatriksHakAksesPage /> },
  audit: { title: "Log Audit", element: <LogAuditPage /> },
  pengaturan: { title: "Pengaturan Sistem", element: <PengaturanPage /> },
};
