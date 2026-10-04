import type { Row } from "@/types";
import { useDb } from "@/store/db";
import { now, today } from "./format";

/** Membuat transaksi_keuangan (+ transaksi_kas bila jenisnya mempengaruhi kas). */
export function postFinance(p: { kode: string; nominal: number; deskripsi: string; jenis_referensi: string; id_referensi: number | null; userId: number }) {
  const db = useDb.getState();
  const jenis = db.tables.jenis_transaksi_keuangan.find((j) => j.kode === p.kode);
  if (!jenis) return null;
  const trx = db.insert("transaksi_keuangan", "id_transaksi_keuangan", {
    id_jenis_transaksi: jenis.id_jenis_transaksi, nominal: p.nominal, tanggal_transaksi: today(), deskripsi: p.deskripsi,
    jenis_referensi: p.jenis_referensi, id_referensi: p.id_referensi, dicatat_oleh: p.userId, status: "Selesai", dibuat_pada: now(), diperbarui_pada: now(),
  });
  if (jenis.mempengaruhi_kas) {
    db.insert("transaksi_kas", "id_transaksi_kas", {
      id_transaksi_keuangan: trx.id_transaksi_keuangan, jenis: jenis.arah_transaksi, nominal: p.nominal, tanggal_transaksi: today(), catatan: p.deskripsi,
    });
  }
  return trx;
}

/** Efek samping pembayaran angsuran: update angsuran, sisa pinjaman, dan jurnal keuangan. */
export function applyPayment(rec: Row, ctx: { userId: number }) {
  const db = useDb.getState();
  const ang = db.tables.angsuran_pinjaman.find((a) => a.id_angsuran === rec.id_angsuran);
  if (ang && rec.status === "Selesai") {
    const dibayar = Number(ang.jumlah_dibayar) + Number(rec.nominal);
    const sisa = Math.max(0, Number(ang.total_tagihan) - dibayar);
    db.update("angsuran_pinjaman", "id_angsuran", ang.id_angsuran, { jumlah_dibayar: dibayar, sisa_tagihan: sisa, status: sisa === 0 ? "Lunas" : "Sebagian", diperbarui_pada: now() });
    const pj = db.tables.pinjaman.find((p) => p.id_pinjaman === rec.id_pinjaman);
    if (pj) {
      const sisaPinjaman = Math.max(0, Number(pj.sisa_pinjaman) - Number(rec.nominal));
      db.update("pinjaman", "id_pinjaman", pj.id_pinjaman, {
        sisa_pinjaman: sisaPinjaman, diperbarui_pada: now(),
        ...(sisaPinjaman === 0 ? { status: "Lunas", dilunasi_pada: now() } : {}),
      });
    }
  }
  if (rec.status === "Selesai")
    postFinance({ kode: "PJM-ANG", nominal: Number(rec.nominal), deskripsi: `Pembayaran ${rec.nomor_kwitansi}`, jenis_referensi: "pembayaran_pinjaman", id_referensi: rec.id_pembayaran_pinjaman, userId: ctx.userId });
}
