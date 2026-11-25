// AnggotaStatus import removed - not needed here
import { ROUTES } from "./routes";

export type NavItem = {
  label: string;
  to: string;
  /** Prefix/rute anak untuk menandai menu induk aktif di Navbar */
  matchPrefixes?: string[];
};

export const SYSTEM_NAV_ITEMS: NavItem[] = [
  { label: "Pengguna", to: ROUTES.admin.pengguna.root },
  { label: "Peran", to: ROUTES.admin.peran },
  { label: "Hak Akses", to: ROUTES.admin.hakAkses },
  { label: "Audit Log", to: ROUTES.admin.auditLog },
  { label: "Pengaturan", to: ROUTES.admin.pengaturan },
];

export const ADMIN_MENU: NavItem[] = [
  { label: "Dashboard", to: ROUTES.admin.dashboard.root },
  { label: "Anggota & Akun", to: ROUTES.admin.keanggotaan.root },
  { label: "Simpanan", to: ROUTES.admin.simpanan.root },
  { label: "Pinjaman", to: ROUTES.admin.pinjaman.root },
  { label: "Keuangan", to: ROUTES.admin.keuangan.root },
  { label: "Persediaan", to: ROUTES.admin.persediaan.root },
  { label: "Inventaris", to: ROUTES.admin.inventarisKantor.root },
  { label: "Akuntansi", to: ROUTES.admin.akuntansi.root },
  { label: "Laporan", to: ROUTES.admin.laporan.root },
  { label: "SHU", to: ROUTES.admin.shu.root },
  { label: "Konten", to: ROUTES.admin.konten.root },
<<<<<<< HEAD
  { label: "Sistem", to: ROUTES.admin.sistem },
=======
  {
    label: "Sistem",
    to: ROUTES.admin.pengguna.root,
    matchPrefixes: SYSTEM_NAV_ITEMS.map((item) => item.to),
  },
>>>>>>> ea2b4ec925305239fa1a27ebfff85aaf991b95f7
];

export const MEMBER_MENU: Record<'calon' | 'anggota', NavItem[]> = {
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

/** Sub-menu per bagian admin (ditampilkan sebagai tab di atas halaman, lihat SectionNav). */
export const SECTION_NAV: Array<{ prefix: string; items: NavItem[] }> = [
  {
    prefix: "/admin/keanggotaan",
    items: [
      { label: "Ringkasan & Verifikasi", to: ROUTES.admin.keanggotaan.root },
      { label: "Calon Anggota", to: ROUTES.admin.keanggotaan.calon },
      { label: "Anggota & Akun", to: ROUTES.admin.keanggotaan.anggotaAktif },
    ],
  },
  {
    prefix: "/admin/simpanan",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.simpanan.root },
      { label: "Rekening", to: ROUTES.admin.simpanan.rekening.root },
      { label: "Jenis", to: ROUTES.admin.simpanan.jenis },
      { label: "Aturan", to: ROUTES.admin.simpanan.aturan },
    ],
  },
  {
    prefix: "/admin/pinjaman",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.pinjaman.root },
      { label: "Pencairan", to: ROUTES.admin.pinjaman.pencairan },
      { label: "Angsuran & Pembayaran", to: ROUTES.admin.pinjaman.angsuran },
      { label: "Perpanjangan", to: ROUTES.admin.pinjaman.refinancing },
      { label: "Jenis", to: ROUTES.admin.pinjaman.jenis },
    ],
  },
  {
    prefix: "/admin/keuangan",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.keuangan.root },
      { label: "Transaksi", to: ROUTES.admin.keuangan.transaksi.root },
      { label: "Pemasukan", to: ROUTES.admin.keuangan.pemasukan },
      { label: "Pengeluaran", to: ROUTES.admin.keuangan.pengeluaran.root },
      { label: "Kas & Bank", to: ROUTES.admin.keuangan.kasBank },
      { label: "Kategori", to: ROUTES.admin.keuangan.kategori },
    ],
  },
  {
    prefix: "/admin/persediaan",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.persediaan.root },
      { label: "Barang", to: ROUTES.admin.persediaan.barang.root },
      { label: "Kategori", to: ROUTES.admin.persediaan.kategori },
      { label: "Pembelian", to: ROUTES.admin.persediaan.pembelian.root },
      { label: "Penjualan", to: ROUTES.admin.persediaan.penjualan.root },
      { label: "Mutasi", to: ROUTES.admin.persediaan.mutasi },
      { label: "Rekap", to: ROUTES.admin.persediaan.laporan },
    ],
  },
  {
    prefix: "/admin/inventaris-kantor",
    items: [
      { label: "Daftar", to: ROUTES.admin.inventarisKantor.root },
      { label: "Penyusutan", to: ROUTES.admin.inventarisKantor.penyusutan },
      { label: "Laporan", to: ROUTES.admin.inventarisKantor.laporan },
    ],
  },
  {
    prefix: "/admin/akuntansi",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.akuntansi.root },
      { label: "Akun", to: ROUTES.admin.akuntansi.akun },
      { label: "Periode", to: ROUTES.admin.akuntansi.periode },
      { label: "Saldo Awal", to: ROUTES.admin.akuntansi.saldoAwal },
      { label: "Jurnal", to: ROUTES.admin.akuntansi.jurnal.root },
      { label: "Neraca Saldo", to: ROUTES.admin.akuntansi.neracaSaldo },
    ],
  },
  {
    prefix: "/admin/laporan",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.laporan.root },
      { label: "PHU", to: ROUTES.admin.laporan.phu },
      { label: "Neraca", to: ROUTES.admin.laporan.neraca },
      { label: "Arus Kas", to: ROUTES.admin.laporan.arusKas },
    ],
  },
  {
    prefix: "/admin/shu",
    items: [
      { label: "Ringkasan", to: ROUTES.admin.shu.root },
      { label: "Periode", to: ROUTES.admin.shu.periode },
      { label: "Skema", to: ROUTES.admin.shu.skema.root },
      { label: "Perhitungan", to: ROUTES.admin.shu.perhitungan.root },
      { label: "Penerima", to: ROUTES.admin.shu.penerima },
      { label: "Potongan", to: ROUTES.admin.shu.potongan },
      { label: "Pembayaran", to: ROUTES.admin.shu.pembayaran },
    ],
  },
  
{
  prefix: "/admin/konten",
  items: [
    { label: "Branding", to: ROUTES.admin.konten.root },
    { label: "Hero", to: ROUTES.admin.konten.hero },
    { label: "Tentang & Misi", to: ROUTES.admin.konten.about },
    { label: "Pengurus", to: ROUTES.admin.konten.officers },
    { label: "Layanan", to: ROUTES.admin.konten.services },
    { label: "Galeri", to: ROUTES.admin.konten.gallery },
    { label: "Kontak", to: ROUTES.admin.konten.contact },
    { label: "FAQ", to: ROUTES.admin.konten.faqs },
  ],
},
{
  prefix: "/admin/pengaturan",
  items: [
    { label: "Pengaturan", to: ROUTES.admin.pengaturan },
    { label: "Peran", to: ROUTES.admin.peran },
    { label: "Hak Akses", to: ROUTES.admin.hakAkses },
    { label: "Audit Log", to: ROUTES.admin.auditLog },
  ],
},
{
  prefix: "/admin/peran",
  items: [
    { label: "Pengaturan", to: ROUTES.admin.pengaturan },
    { label: "Peran", to: ROUTES.admin.peran },
    { label: "Hak Akses", to: ROUTES.admin.hakAkses },
    { label: "Audit Log", to: ROUTES.admin.auditLog },
  ],
},
{
  prefix: "/admin/hak-akses",
  items: [
    { label: "Pengaturan", to: ROUTES.admin.pengaturan },
    { label: "Peran", to: ROUTES.admin.peran },
    { label: "Hak Akses", to: ROUTES.admin.hakAkses },
    { label: "Audit Log", to: ROUTES.admin.auditLog },
  ],
},
{
  prefix: "/admin/audit-log",
  items: [
    { label: "Pengaturan", to: ROUTES.admin.pengaturan },
    { label: "Peran", to: ROUTES.admin.peran },
    { label: "Hak Akses", to: ROUTES.admin.hakAkses },
    { label: "Audit Log", to: ROUTES.admin.auditLog },
  ],
},
{
  prefix: "/admin/sistem",
  items: [
    { label: "Pengaturan", to: ROUTES.admin.pengaturan },
    { label: "Peran", to: ROUTES.admin.peran },
    { label: "Hak Akses", to: ROUTES.admin.hakAkses },
    { label: "Audit Log", to: ROUTES.admin.auditLog },
  ],
},
];
