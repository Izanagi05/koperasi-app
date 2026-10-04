// Daftar semua slice. Nama kunci = nama tabel, dipakai oleh store, useTables() dan useLoad().
import { peranReducer, fetchPeran } from "./peranService";
import { hakAksesReducer, fetchHakAkses } from "./hakAksesService";
import { penggunaReducer, fetchPengguna } from "./penggunaService";
import { anggotaReducer, fetchAnggota } from "./anggotaService";
import { simpananReducer, fetchSimpanan } from "./simpananService";
import { transaksiSimpananReducer, fetchTransaksiSimpanan } from "./transaksiSimpananService";
import { pinjamanReducer, fetchPinjaman } from "./pinjamanService";
import { persetujuanPinjamanReducer, fetchPersetujuanPinjaman } from "./persetujuanPinjamanService";
import { pencairanPinjamanReducer, fetchPencairanPinjaman } from "./pencairanPinjamanService";
import { periodePinjamanReducer, fetchPeriodePinjaman } from "./periodePinjamanService";
import { angsuranPinjamanReducer, fetchAngsuranPinjaman } from "./angsuranPinjamanService";
import { pembayaranPinjamanReducer, fetchPembayaranPinjaman } from "./pembayaranPinjamanService";
import { jenisTransaksiReducer, fetchJenisTransaksi } from "./jenisTransaksiService";
import { transaksiKeuanganReducer, fetchTransaksiKeuangan } from "./transaksiKeuanganService";
import { transaksiKasReducer, fetchTransaksiKas } from "./transaksiKasService";
import { logAuditReducer, fetchLogAudit } from "./logAuditService";
import { pengaturanSistemReducer, fetchPengaturanSistem } from "./pengaturanSistemService";
import { peranHakAksesReducer, fetchPeranHakAkses } from "./peranHakAksesService";

export const reducers = {
  peran: peranReducer,
  hak_akses: hakAksesReducer,
  pengguna: penggunaReducer,
  anggota: anggotaReducer,
  simpanan: simpananReducer,
  transaksi_simpanan: transaksiSimpananReducer,
  pinjaman: pinjamanReducer,
  persetujuan_pinjaman: persetujuanPinjamanReducer,
  pencairan_pinjaman: pencairanPinjamanReducer,
  periode_pinjaman: periodePinjamanReducer,
  angsuran_pinjaman: angsuranPinjamanReducer,
  pembayaran_pinjaman: pembayaranPinjamanReducer,
  jenis_transaksi_keuangan: jenisTransaksiReducer,
  transaksi_keuangan: transaksiKeuanganReducer,
  transaksi_kas: transaksiKasReducer,
  log_audit: logAuditReducer,
  pengaturan_sistem: pengaturanSistemReducer,
  peran_hak_akses: peranHakAksesReducer,
};

export const fetchers = {
  peran: fetchPeran,
  hak_akses: fetchHakAkses,
  pengguna: fetchPengguna,
  anggota: fetchAnggota,
  simpanan: fetchSimpanan,
  transaksi_simpanan: fetchTransaksiSimpanan,
  pinjaman: fetchPinjaman,
  persetujuan_pinjaman: fetchPersetujuanPinjaman,
  pencairan_pinjaman: fetchPencairanPinjaman,
  periode_pinjaman: fetchPeriodePinjaman,
  angsuran_pinjaman: fetchAngsuranPinjaman,
  pembayaran_pinjaman: fetchPembayaranPinjaman,
  jenis_transaksi_keuangan: fetchJenisTransaksi,
  transaksi_keuangan: fetchTransaksiKeuangan,
  transaksi_kas: fetchTransaksiKas,
  log_audit: fetchLogAudit,
  pengaturan_sistem: fetchPengaturanSistem,
  peran_hak_akses: fetchPeranHakAkses,
};

export type TableName = keyof typeof reducers;
