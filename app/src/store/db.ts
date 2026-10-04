import { create } from "zustand";
import type { Row } from "@/types";
import { seed } from "@/data/seed";
import { useAuth } from "./auth";

interface DbState {
  tables: Record<string, Row[]>;
  insert: (table: string, pk: string, row: Row) => Row;
  update: (table: string, pk: string, id: number, patch: Row) => void;
  remove: (table: string, pk: string, id: number) => void;
  replace: (table: string, rows: Row[]) => void;
}

/** Penyimpanan data sementara di memori. Ganti isi aksi ini dengan pemanggilan API/backend. */
export const useDb = create<DbState>((set, get) => {
  const audit = (aksi: string, table: string, id: number | null, before: Row | null, after: Row | null) => {
    if (table === "log_audit") return;
    const user = useAuth.getState().user;
    const list = get().tables.log_audit;
    const entry: Row = {
      id_log_audit: list.reduce((m, r) => Math.max(m, r.id_log_audit), 0) + 1,
      id_pengguna: user?.id_pengguna ?? null, id_peran: user?.id_peran ?? null,
      aksi, modul: table, nama_tabel: table, id_data: id,
      deskripsi: `${aksi} data pada ${table}${id ? ` (#${id})` : ""}`,
      data_sebelumnya: before ? JSON.stringify(before) : null,
      data_sesudahnya: after ? JSON.stringify(after) : null,
      alamat_ip: "127.0.0.1", agen_pengguna: navigator.userAgent, dibuat_pada: new Date().toISOString(),
    };
    set((s) => ({ tables: { ...s.tables, log_audit: [...s.tables.log_audit, entry] } }));
  };

  return {
    tables: seed,
    insert: (table, pk, row) => {
      const list = get().tables[table] ?? [];
      const id = row[pk] ?? list.reduce((m, r) => Math.max(m, Number(r[pk]) || 0), 0) + 1;
      const rec = { ...row, [pk]: id };
      set((s) => ({ tables: { ...s.tables, [table]: [...(s.tables[table] ?? []), rec] } }));
      audit("Tambah", table, id, null, rec);
      return rec;
    },
    update: (table, pk, id, patch) => {
      const before = get().tables[table].find((r) => r[pk] === id) ?? null;
      const after = before ? { ...before, ...patch } : null;
      set((s) => ({ tables: { ...s.tables, [table]: s.tables[table].map((r) => (r[pk] === id ? { ...r, ...patch } : r)) } }));
      audit("Ubah", table, id, before, after);
    },
    remove: (table, pk, id) => {
      const before = get().tables[table].find((r) => r[pk] === id) ?? null;
      set((s) => ({ tables: { ...s.tables, [table]: s.tables[table].filter((r) => r[pk] !== id) } }));
      audit("Hapus", table, id, before, null);
    },
    replace: (table, rows) => set((s) => ({ tables: { ...s.tables, [table]: rows } })),
  };
});
