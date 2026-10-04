import { store } from "@/store";
import { fetchers, type TableName } from "@/services";
import type { FieldDef, FkDef } from "./fields";
import type { Id, Row } from "@/types";
/** Baca satu tabel langsung dari store redux (dipakai di luar komponen: label relasi, compute, nomor otomatis). */
export const getTable = (name: TableName): Row[] => store.getState()[name]?.allItems ?? [];
/** Semua tabel sekaligus: { anggota: [...], pinjaman: [...], ... } */
export const getTables = () =>
  Object.fromEntries((Object.keys(fetchers) as TableName[]).map((k) => [k, getTable(k)])) as Record<TableName, Row[]>;
/** Definisi relasi (FK) yang dipakai ulang di banyak resource. */
export const fkAnggota: FkDef = {
  table: "anggota",
  pk: "id_anggota",
  label: (r) => `${r.nomor_anggota} — ${r.nama_lengkap}`,
};
export const fkPengguna: FkDef = { table: "pengguna", pk: "id_pengguna", label: "nama_pengguna" };
export const fkPeran: FkDef = { table: "peran", pk: "id_peran", label: "nama" };
export const fkSimpanan: FkDef = {
  table: "simpanan",
  pk: "id_simpanan",
  label: (r) => {
    const a = getTable("anggota").find((x) => x.id_anggota === r.id_anggota);
    return `${a?.nama_lengkap ?? "?"} — Simpanan ${r.jenis}`;
  },
};
export const fkPinjaman: FkDef = { table: "pinjaman", pk: "id_pinjaman", label: "nomor_pengajuan" };
export const fkPeriode: FkDef = {
  table: "periode_pinjaman",
  pk: "id_periode_pinjaman",
  label: (r) => {
    const p = getTable("pinjaman").find((x) => x.id_pinjaman === r.id_pinjaman);
    return `${p?.nomor_pengajuan ?? "?"} · Periode ${r.nomor_periode}`;
  },
};
export const fkAngsuran: FkDef = {
  table: "angsuran_pinjaman",
  pk: "id_angsuran",
  label: (r) => {
    const t = getTables();
    const per = t.periode_pinjaman.find((x) => x.id_periode_pinjaman === r.id_periode_pinjaman);
    const p = t.pinjaman.find((x) => x.id_pinjaman === per?.id_pinjaman);
    return `${p?.nomor_pengajuan ?? "?"} · Angsuran ${r.nomor_angsuran}`;
  },
};
export const fkJenis: FkDef = {
  table: "jenis_transaksi_keuangan",
  pk: "id_jenis_transaksi",
  label: (r) => `${r.kode} — ${r.nama}`,
};
export const fkTransaksiKeuangan: FkDef = {
  table: "transaksi_keuangan",
  pk: "id_transaksi_keuangan",
  label: (r) => `#${r.id_transaksi_keuangan} ${r.deskripsi ?? ""}`,
};
export const METODE = ["Tunai", "Transfer Bank"];
/** Nomor otomatis, mis. AGT-2026-001 */
export function nextNumber(prefix: string, table: TableName, field: string) {
  const year = new Date().getFullYear();
  const re = new RegExp(`^${prefix}-${year}-(\\d+)$`);
  const max = getTable(table).reduce(
    (m, r) => Math.max(m, Number(re.exec(String(r[field]))?.[1] ?? 0)),
    0,
  );
  return `${prefix}-${year}-${String(max + 1).padStart(3, "0")}`;
}
export const F_DIBUAT: FieldDef = {
  name: "dibuat_pada",
  label: "Dibuat pada",
  format: "datetime",
  hideInForm: true,
  hideInTable: true,
};
export const F_DIPERBARUI: FieldDef = {
  name: "diperbarui_pada",
  label: "Diperbarui pada",
  format: "datetime",
  hideInForm: true,
  hideInTable: true,
};
// ---- Lookup label relasi untuk kolom tabel: ref.anggota(r.id_anggota) ----
const find = (t: TableName, pk: string, id?: Id | null) => getTable(t).find((r) => r[pk] === id);
const lbl = (t: TableName, pk: string, id: Id | null | undefined, f: (row: Row) => string) => {
  const r = find(t, pk, id);
  return r ? f(r) : "—";
};
type Lookup = (id?: Id | null) => string;
export const ref: Record<
  "anggota" | "pengguna" | "peran" | "pinjaman" | "simpanan" | "periode" | "angsuran" | "jenis" | "trx",
  Lookup
> = {
  anggota: (id) => lbl("anggota", "id_anggota", id, (r) => r.nama_lengkap),
  pengguna: (id) => lbl("pengguna", "id_pengguna", id, (r) => r.nama_pengguna),
  peran: (id) => lbl("peran", "id_peran", id, (r) => r.nama),
  pinjaman: (id) => lbl("pinjaman", "id_pinjaman", id, (r) => r.nomor_pengajuan),
  simpanan: (id) => lbl("simpanan", "id_simpanan", id, fkSimpanan.label as (r: Row) => string),
  periode: (id) => lbl("periode_pinjaman", "id_periode_pinjaman", id, fkPeriode.label as (r: Row) => string),
  angsuran: (id) => lbl("angsuran_pinjaman", "id_angsuran", id, fkAngsuran.label as (r: Row) => string),
  jenis: (id) => lbl("jenis_transaksi_keuangan", "id_jenis_transaksi", id, fkJenis.label as (r: Row) => string),
  trx: (id) => lbl("transaksi_keuangan", "id_transaksi_keuangan", id, fkTransaksiKeuangan.label as (r: Row) => string),
};
