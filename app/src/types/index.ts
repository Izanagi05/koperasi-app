// Tipe bersama untuk service, store, dan mock BE. Bentuk mengikuti server/data/*.json.

export type Id = number;
export type Payload<T> = Partial<T>;

/** Baris generik untuk util lintas-tabel (format, refs, CSV). */
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export type Row = Record<string, any>;

/** Bentuk respons BE: { success: true, data } */
export interface ApiResponse<T> {
  success: boolean;
  data: T;
  message?: string;
}

/** State standar untuk setiap slice tabel. */
export interface TableState<T> {
  allItems: T[];
  loadingAll: boolean;
  error: string | null;
}

export interface Peran {
  id_peran: Id;
  nama: string;
  deskripsi: string | null;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface HakAkses {
  id_hak_akses: Id;
  kode: string;
  nama: string;
  modul: string;
  aksi: string;
  dibuat_pada: string;
}
export interface PeranHakAkses {
  id_peran: Id;
  id_hak_akses: Id;
}
export interface Pengguna {
  id_pengguna: Id;
  nama_pengguna: string;
  email: string;
  kata_sandi?: string; // tidak pernah dikirim BE ke klien; hanya dipakai saat tambah/ubah
  id_peran: Id;
  status_aktif: boolean;
  terakhir_login_pada: string | null;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface Anggota {
  id_anggota: Id;
  id_pengguna: Id | null;
  nomor_anggota: string;
  nama_lengkap: string;
  nik: string;
  tempat_lahir: string;
  tanggal_lahir: string;
  jenis_kelamin: string;
  alamat: string;
  nomor_telepon: string;
  email: string | null;
  pekerjaan: string;
  nama_perusahaan: string | null;
  jabatan: string | null;
  alamat_pekerjaan: string | null;
  status_keanggotaan: string;
  diaktifkan_pada: string | null;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface Simpanan {
  id_simpanan: Id;
  id_anggota: Id;
  jenis: string;
  nominal: number;
  status: string;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface TransaksiSimpanan {
  id_transaksi_simpanan: Id;
  id_simpanan: Id;
  id_anggota: Id;
  nominal: number;
  tanggal_pembayaran: string;
  metode_pembayaran: string;
  status: string;
  periode: string | null;
  dicatat_oleh: Id;
  catatan: string | null;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface Pinjaman {
  id_pinjaman: Id;
  id_anggota: Id;
  diubah_oleh: Id | null;
  nomor_pengajuan: string;
  jumlah_pokok: number;
  tenor_bulan: number | null;
  tujuan: string;
  status: string;
  biaya_administrasi: number;
  total_kewajiban: number;
  sisa_pinjaman: number;
  tanggal_pengajuan: string;
  diajukan_pada: string;
  disetujui_pada: string | null;
  dicairkan_pada: string | null;
  dilunasi_pada: string | null;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface PersetujuanPinjaman {
  id_persetujuan: Id;
  id_pinjaman: Id;
  tahap: number;
  id_penyetuju: Id;
  keputusan: string;
  catatan: string | null;
  disetujui_pada: string;
}
export interface PencairanPinjaman {
  id_pencairan: Id;
  id_pinjaman: Id;
  nominal: number;
  tanggal_pencairan: string;
  metode_pembayaran: string;
  nomor_referensi: string | null;
  status: string;
  id_transaksi_keuangan: Id | null;
  diproses_oleh: Id;
  catatan: string | null;
  dibuat_pada: string;
}
export interface PeriodePinjaman {
  id_periode_pinjaman: Id;
  id_pinjaman: Id;
  nomor_periode: number;
  tanggal_mulai: string;
  tanggal_selesai: string;
  saldo_awal: number;
  biaya_administrasi: number;
  saldo_akhir: number;
  status: string;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface AngsuranPinjaman {
  id_angsuran: Id;
  id_periode_pinjaman: Id;
  nomor_angsuran: number;
  tanggal_jatuh_tempo: string;
  jumlah_pokok: number;
  jumlah_bunga: number;
  total_tagihan: number;
  jumlah_dibayar: number;
  sisa_tagihan: number;
  status: string;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface PembayaranPinjaman {
  id_pembayaran_pinjaman: Id;
  id_angsuran: Id;
  id_pinjaman: Id;
  nominal: number;
  tanggal_pembayaran: string;
  metode_pembayaran: string;
  nomor_kwitansi: string;
  status: string;
  dicatat_oleh: Id;
  catatan: string | null;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface JenisTransaksiKeuangan {
  id_jenis_transaksi: Id;
  kode: string;
  nama: string;
  arah_transaksi: string;
  mempengaruhi_kas: boolean;
  deskripsi: string | null;
}
export interface TransaksiKeuangan {
  id_transaksi_keuangan: Id;
  id_jenis_transaksi: Id;
  nominal: number;
  tanggal_transaksi: string;
  deskripsi: string | null;
  jenis_referensi: string | null;
  id_referensi: Id | null;
  dicatat_oleh: Id;
  status: string;
  dibuat_pada: string;
  diperbarui_pada: string;
}
export interface TransaksiKas {
  id_transaksi_kas: Id;
  id_transaksi_keuangan: Id;
  jenis: string;
  nominal: number;
  tanggal_transaksi: string;
  catatan: string | null;
}
export interface LogAudit {
  id_log_audit: Id;
  id_pengguna: Id | null;
  id_peran: Id | null;
  aksi: string;
  modul: string;
  nama_tabel: string;
  id_data: Id | null;
  deskripsi: string;
  data_sebelumnya: string | null;
  data_sesudahnya: string | null;
  alamat_ip: string;
  agen_pengguna: string;
  dibuat_pada: string;
}
export interface PengaturanSistem {
  id_pengaturan: Id;
  kunci_pengaturan: string;
  nilai_pengaturan: string;
  tipe_nilai: string;
  deskripsi: string | null;
  diperbarui_oleh: Id | null;
  diperbarui_pada: string;
}

/** Pengguna yang login (dari /auth/login atau /auth/me). */
export type AuthUser = Omit<Pengguna, "kata_sandi"> & { nama_peran: string };

export interface DashboardSummary {
  anggotaAktif: number;
  totalSimpanan: number;
  simpananPerJenis: { jenis: string; nominal: number }[];
  pinjamanBerjalan: { jumlah: number; sisa: number };
  saldoKas: number;
  menungguPersetujuan: number;
  angsuranJatuhTempo: { jumlah: number; total: number };
  pengajuanTerbaru: (Pinjaman & { nama_anggota: string })[];
  aktivitasTerakhir: (LogAudit & { nama_pengguna: string })[];
}

export interface AuthPayload {
  token: string;
  user: AuthUser;
  permissions: string[];
}
export interface AuthState {
  token: string | null;
  user: AuthUser | null;
  permissions: string[];
  loading: boolean; // proses login
  checking: boolean; // sedang memulihkan sesi
  error: string | null;
}
export interface DashboardState {
  summary: DashboardSummary | null;
  loading: boolean;
  error: string | null;
}
