import type { Row } from "../types";

const T = "2025-06-01T08:00:00.000Z";
const d = (n: number) => new Date(Date.now() + n * 864e5).toISOString().slice(0, 10);
const crud = ["lihat", "tambah", "ubah", "hapus"];

/** Daftar modul & aksi → dipakai membentuk tabel hak_akses. */
export const MODULES: Record<string, { nama: string; aksi: string[] }> = {
  dashboard: { nama: "Dashboard", aksi: ["lihat"] },
  anggota: { nama: "Anggota", aksi: crud },
  simpanan: { nama: "Simpanan", aksi: crud },
  transaksi_simpanan: { nama: "Transaksi Simpanan", aksi: crud },
  pinjaman: { nama: "Pengajuan Pinjaman", aksi: crud },
  persetujuan: { nama: "Persetujuan Pinjaman", aksi: ["lihat", "setujui"] },
  pencairan: { nama: "Pencairan Pinjaman", aksi: ["lihat", "proses"] },
  periode_pinjaman: { nama: "Periode Pinjaman", aksi: crud },
  angsuran: { nama: "Angsuran Pinjaman", aksi: crud },
  pembayaran: { nama: "Pembayaran Pinjaman", aksi: crud },
  keuangan: { nama: "Transaksi Keuangan", aksi: crud },
  kas: { nama: "Transaksi Kas", aksi: crud },
  jenis_transaksi: { nama: "Jenis Transaksi", aksi: crud },
  pengguna: { nama: "Pengguna", aksi: crud },
  peran: { nama: "Peran", aksi: crud },
  hak_akses: { nama: "Hak Akses", aksi: crud },
  audit: { nama: "Log Audit", aksi: ["lihat"] },
  pengaturan: { nama: "Pengaturan Sistem", aksi: ["lihat", "ubah"] },
};

const cap = (s: string) => s[0].toUpperCase() + s.slice(1);
const hak_akses: Row[] = Object.entries(MODULES)
  .flatMap(([m, x]) => x.aksi.map((a) => ({ kode: `${m}.${a}`, nama: `${cap(a)} ${x.nama}`, modul: m, aksi: a, dibuat_pada: T })))
  .map((r, i) => ({ id_hak_akses: i + 1, ...r }));
const all = hak_akses.map((h) => h.kode);
const idOf = (k: string) => hak_akses.find((h) => h.kode === k)!.id_hak_akses;
const grant = (id_peran: number, kodes: string[]) => [...new Set(kodes)].map((k) => ({ id_peran, id_hak_akses: idOf(k) }));
const byMod = (mods: string[]) => all.filter((k) => mods.includes(k.split(".")[0]));

export const seed: Record<string, Row[]> = {
  peran: [
    { id_peran: 1, nama: "Administrator", deskripsi: "Akses penuh seluruh modul", dibuat_pada: T, diperbarui_pada: T },
    { id_peran: 2, nama: "Ketua", deskripsi: "Persetujuan dan pemantauan", dibuat_pada: T, diperbarui_pada: T },
    { id_peran: 3, nama: "Bendahara", deskripsi: "Keuangan, kas, dan pencairan", dibuat_pada: T, diperbarui_pada: T },
    { id_peran: 4, nama: "Petugas", deskripsi: "Operasional harian", dibuat_pada: T, diperbarui_pada: T },
  ],
  hak_akses,
  peran_hak_akses: [
    ...grant(1, all),
    ...grant(2, [...all.filter((k) => k.endsWith(".lihat")), "persetujuan.setujui"]),
    ...grant(3, [...byMod(["simpanan", "transaksi_simpanan", "pencairan", "periode_pinjaman", "angsuran", "pembayaran", "keuangan", "kas", "jenis_transaksi"]), "dashboard.lihat", "anggota.lihat", "pinjaman.lihat"]),
    ...grant(4, [...byMod(["anggota", "simpanan", "transaksi_simpanan", "pembayaran"]), "dashboard.lihat", "pinjaman.lihat", "pinjaman.tambah", "angsuran.lihat"]),
  ],
  pengguna: [
    { id_pengguna: 1, nama_pengguna: "rina.wijaya", email: "rina@koperasi.id", kata_sandi: "admin123", id_peran: 1, status_aktif: true, terakhir_login_pada: T, dibuat_pada: T, diperbarui_pada: T },
    { id_pengguna: 2, nama_pengguna: "agus.setiawan", email: "agus@koperasi.id", kata_sandi: "admin123", id_peran: 3, status_aktif: true, terakhir_login_pada: T, dibuat_pada: T, diperbarui_pada: T },
    { id_pengguna: 3, nama_pengguna: "dian.nuraini", email: "dian@koperasi.id", kata_sandi: "admin123", id_peran: 4, status_aktif: true, terakhir_login_pada: null, dibuat_pada: T, diperbarui_pada: T },
  ],
  anggota: [
    { id_anggota: 1, id_pengguna: null, nomor_anggota: "AGT-2025-001", nama_lengkap: "Budi Santoso", nik: "3273011504850001", tempat_lahir: "Bandung", tanggal_lahir: "1985-04-15", jenis_kelamin: "Laki-laki", alamat: "Jl. Merdeka No. 10", nomor_telepon: "081234567890", email: "budi@email.id", pekerjaan: "Karyawan Swasta", nama_perusahaan: "PT Maju Jaya", jabatan: "Staf", alamat_pekerjaan: "Jl. Industri 5", status_keanggotaan: "Aktif", diaktifkan_pada: "2025-01-10", dibuat_pada: T, diperbarui_pada: T },
    { id_anggota: 2, id_pengguna: null, nomor_anggota: "AGT-2025-002", nama_lengkap: "Siti Rahmawati", nik: "3273024407900003", tempat_lahir: "Cirebon", tanggal_lahir: "1990-07-04", jenis_kelamin: "Perempuan", alamat: "Jl. Melati No. 3", nomor_telepon: "081387542109", email: null, pekerjaan: "Wiraswasta", nama_perusahaan: null, jabatan: null, alamat_pekerjaan: null, status_keanggotaan: "Aktif", diaktifkan_pada: "2025-02-01", dibuat_pada: T, diperbarui_pada: T },
    { id_anggota: 3, id_pengguna: null, nomor_anggota: "AGT-2025-003", nama_lengkap: "Andi Pratama", nik: "3273031208820004", tempat_lahir: "Garut", tanggal_lahir: "1982-08-12", jenis_kelamin: "Laki-laki", alamat: "Jl. Kenanga No. 8", nomor_telepon: "085711223344", email: null, pekerjaan: "Guru", nama_perusahaan: "SMPN 1", jabatan: "Guru", alamat_pekerjaan: "Jl. Pendidikan 1", status_keanggotaan: "Aktif", diaktifkan_pada: "2025-03-05", dibuat_pada: T, diperbarui_pada: T },
    { id_anggota: 4, id_pengguna: null, nomor_anggota: "AGT-2025-004", nama_lengkap: "Dewi Lestari", nik: "3273045901950002", tempat_lahir: "Bogor", tanggal_lahir: "1995-01-19", jenis_kelamin: "Perempuan", alamat: "Jl. Anggrek No. 2", nomor_telepon: "082155667788", email: null, pekerjaan: "Pedagang", nama_perusahaan: null, jabatan: null, alamat_pekerjaan: null, status_keanggotaan: "Nonaktif", diaktifkan_pada: "2025-03-20", dibuat_pada: T, diperbarui_pada: T },
  ],
  simpanan: [
    { id_simpanan: 1, id_anggota: 1, jenis: "Pokok", nominal: 500000, status: "Aktif", dibuat_pada: T, diperbarui_pada: T },
    { id_simpanan: 2, id_anggota: 1, jenis: "Wajib", nominal: 2500000, status: "Aktif", dibuat_pada: T, diperbarui_pada: T },
    { id_simpanan: 3, id_anggota: 2, jenis: "Sukarela", nominal: 12450000, status: "Aktif", dibuat_pada: T, diperbarui_pada: T },
    { id_simpanan: 4, id_anggota: 3, jenis: "Pokok", nominal: 500000, status: "Aktif", dibuat_pada: T, diperbarui_pada: T },
  ],
  transaksi_simpanan: [
    { id_transaksi_simpanan: 1, id_simpanan: 3, id_anggota: 2, nominal: 500000, tanggal_pembayaran: d(-1), metode_pembayaran: "Transfer Bank", status: "Selesai", periode: "Juni 2025", dicatat_oleh: 2, catatan: null, dibuat_pada: T, diperbarui_pada: T },
    { id_transaksi_simpanan: 2, id_simpanan: 2, id_anggota: 1, nominal: 250000, tanggal_pembayaran: d(-2), metode_pembayaran: "Tunai", status: "Selesai", periode: "Juni 2025", dicatat_oleh: 3, catatan: null, dibuat_pada: T, diperbarui_pada: T },
  ],
  pinjaman: [
    { id_pinjaman: 1, id_anggota: 2, diubah_oleh: null, nomor_pengajuan: "PJM-2025-001", jumlah_pokok: 15000000, tenor_bulan: null, tujuan: "Modal usaha katering", status: "Diproses", biaya_administrasi: 150000, total_kewajiban: 15150000, sisa_pinjaman: 15150000, tanggal_pengajuan: d(-4), diajukan_pada: T, disetujui_pada: null, dicairkan_pada: null, dilunasi_pada: null, dibuat_pada: T, diperbarui_pada: T },
    { id_pinjaman: 2, id_anggota: 3, diubah_oleh: null, nomor_pengajuan: "PJM-2025-002", jumlah_pokok: 8000000, tenor_bulan: 12, tujuan: "Biaya pendidikan", status: "Ditunda", biaya_administrasi: 150000, total_kewajiban: 8150000, sisa_pinjaman: 8150000, tanggal_pengajuan: d(-5), diajukan_pada: T, disetujui_pada: null, dicairkan_pada: null, dilunasi_pada: null, dibuat_pada: T, diperbarui_pada: T },
    { id_pinjaman: 3, id_anggota: 1, diubah_oleh: 1, nomor_pengajuan: "PJM-2025-003", jumlah_pokok: 6000000, tenor_bulan: 4, tujuan: "Pembelian laptop", status: "Dicairkan", biaya_administrasi: 150000, total_kewajiban: 6150000, sisa_pinjaman: 4575000, tanggal_pengajuan: d(-40), diajukan_pada: T, disetujui_pada: T, dicairkan_pada: T, dilunasi_pada: null, dibuat_pada: T, diperbarui_pada: T },
    { id_pinjaman: 4, id_anggota: 2, diubah_oleh: 1, nomor_pengajuan: "PJM-2025-004", jumlah_pokok: 12000000, tenor_bulan: null, tujuan: "Renovasi rumah", status: "Disetujui", biaya_administrasi: 150000, total_kewajiban: 12150000, sisa_pinjaman: 12150000, tanggal_pengajuan: d(-3), diajukan_pada: T, disetujui_pada: T, dicairkan_pada: null, dilunasi_pada: null, dibuat_pada: T, diperbarui_pada: T },
  ],
  persetujuan_pinjaman: [
    { id_persetujuan: 1, id_pinjaman: 3, tahap: 1, id_penyetuju: 1, keputusan: "Disetujui", catatan: "Riwayat baik", disetujui_pada: T },
    { id_persetujuan: 2, id_pinjaman: 4, tahap: 1, id_penyetuju: 1, keputusan: "Disetujui", catatan: "Layak", disetujui_pada: T },
  ],
  pencairan_pinjaman: [
    { id_pencairan: 1, id_pinjaman: 3, nominal: 6000000, tanggal_pencairan: d(-30), metode_pembayaran: "Transfer Bank", nomor_referensi: "TRF-0001", status: "Selesai", id_transaksi_keuangan: 2, diproses_oleh: 2, catatan: null, dibuat_pada: T },
  ],
  periode_pinjaman: [
    { id_periode_pinjaman: 1, id_pinjaman: 3, nomor_periode: 1, tanggal_mulai: d(-30), tanggal_selesai: d(90), saldo_awal: 6150000, biaya_administrasi: 0, saldo_akhir: 4575000, status: "Berjalan", dibuat_pada: T, diperbarui_pada: T },
  ],
  angsuran_pinjaman: [
    { id_angsuran: 1, id_periode_pinjaman: 1, nomor_angsuran: 1, tanggal_jatuh_tempo: d(-5), jumlah_pokok: 1500000, jumlah_bunga: 75000, total_tagihan: 1575000, jumlah_dibayar: 1575000, sisa_tagihan: 0, status: "Lunas", dibuat_pada: T, diperbarui_pada: T },
    { id_angsuran: 2, id_periode_pinjaman: 1, nomor_angsuran: 2, tanggal_jatuh_tempo: d(3), jumlah_pokok: 1500000, jumlah_bunga: 75000, total_tagihan: 1575000, jumlah_dibayar: 0, sisa_tagihan: 1575000, status: "Menunggu", dibuat_pada: T, diperbarui_pada: T },
    { id_angsuran: 3, id_periode_pinjaman: 1, nomor_angsuran: 3, tanggal_jatuh_tempo: d(33), jumlah_pokok: 1500000, jumlah_bunga: 75000, total_tagihan: 1575000, jumlah_dibayar: 0, sisa_tagihan: 1575000, status: "Menunggu", dibuat_pada: T, diperbarui_pada: T },
  ],
  pembayaran_pinjaman: [
    { id_pembayaran_pinjaman: 1, id_angsuran: 1, id_pinjaman: 3, nominal: 1575000, tanggal_pembayaran: d(-6), metode_pembayaran: "Tunai", nomor_kwitansi: "KWT-2025-001", status: "Selesai", dicatat_oleh: 3, catatan: null, dibuat_pada: T, diperbarui_pada: T },
  ],
  jenis_transaksi_keuangan: [
    { id_jenis_transaksi: 1, kode: "SMP-SETOR", nama: "Setoran Simpanan", arah_transaksi: "Masuk", mempengaruhi_kas: true, deskripsi: "Setoran simpanan anggota" },
    { id_jenis_transaksi: 2, kode: "PJM-CLR", nama: "Pencairan Pinjaman", arah_transaksi: "Keluar", mempengaruhi_kas: true, deskripsi: "Pencairan pinjaman anggota" },
    { id_jenis_transaksi: 3, kode: "PJM-ANG", nama: "Pembayaran Angsuran", arah_transaksi: "Masuk", mempengaruhi_kas: true, deskripsi: "Pembayaran angsuran pinjaman" },
    { id_jenis_transaksi: 4, kode: "OPS-UMUM", nama: "Biaya Operasional", arah_transaksi: "Keluar", mempengaruhi_kas: true, deskripsi: "Biaya operasional koperasi" },
  ],
  transaksi_keuangan: [
    { id_transaksi_keuangan: 1, id_jenis_transaksi: 1, nominal: 500000, tanggal_transaksi: d(-1), deskripsi: "Setoran simpanan sukarela", jenis_referensi: "transaksi_simpanan", id_referensi: 1, dicatat_oleh: 2, status: "Selesai", dibuat_pada: T, diperbarui_pada: T },
    { id_transaksi_keuangan: 2, id_jenis_transaksi: 2, nominal: 6000000, tanggal_transaksi: d(-30), deskripsi: "Pencairan PJM-2025-003", jenis_referensi: "pencairan_pinjaman", id_referensi: 1, dicatat_oleh: 2, status: "Selesai", dibuat_pada: T, diperbarui_pada: T },
  ],
  transaksi_kas: [
    { id_transaksi_kas: 1, id_transaksi_keuangan: 1, jenis: "Masuk", nominal: 500000, tanggal_transaksi: d(-1), catatan: null },
    { id_transaksi_kas: 2, id_transaksi_keuangan: 2, jenis: "Keluar", nominal: 6000000, tanggal_transaksi: d(-30), catatan: null },
  ],
  log_audit: [],
  pengaturan_sistem: [
    { id_pengaturan: 1, kunci_pengaturan: "koperasi.nama", nilai_pengaturan: "Koperasi Sejahtera Bersama", tipe_nilai: "teks", deskripsi: "Nama resmi koperasi", diperbarui_oleh: 1, diperbarui_pada: T },
    { id_pengaturan: 2, kunci_pengaturan: "pinjaman.biaya_administrasi", nilai_pengaturan: "150000", tipe_nilai: "angka", deskripsi: "Biaya administrasi default pinjaman", diperbarui_oleh: 1, diperbarui_pada: T },
    { id_pengaturan: 3, kunci_pengaturan: "pinjaman.pencairan_langsung", nilai_pengaturan: "false", tipe_nilai: "boolean", deskripsi: "Pencairan langsung setelah disetujui (menunggu konfirmasi mitra)", diperbarui_oleh: 1, diperbarui_pada: T },
  ],
};
