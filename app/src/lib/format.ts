import type { Row } from "@/types";

export const rupiah = (n?: number | string | null) =>
  n === null || n === undefined || n === ""
    ? "—"
    : new Intl.NumberFormat("id-ID", {
        style: "currency",
        currency: "IDR",
        maximumFractionDigits: 0,
      }).format(Number(n));
export const tanggal = (v?: string | null) =>
  v
    ? new Date(v).toLocaleDateString("id-ID", { day: "2-digit", month: "short", year: "numeric" })
    : "—";
export const waktu = (v?: string | null) =>
  v
    ? new Date(v).toLocaleString("id-ID", {
        day: "2-digit",
        month: "short",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
      })
    : "—";
export const now = () => new Date().toISOString();
export const today = () => now().slice(0, 10);
export const initials = (name = "") =>
  name
    .split(" ")
    .map((x) => x[0])
    .slice(0, 2)
    .join("")
    .toUpperCase();
export function downloadCsv(filename: string, header: string[], rows: unknown[][]) {
  const esc = (s: unknown) => `"${String(s).replace(/"/g, '""')}"`;
  const csv = [header, ...rows].map((r) => r.map(esc).join(",")).join("\n");
  const url = URL.createObjectURL(new Blob(["\ufeff" + csv], { type: "text/csv;charset=utf-8" }));
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}
/** Ekspor CSV dari definisi kolom DataTable (memakai col.text). */
export interface CsvColumn {
  header: string;
  text?: (row: Row) => string;
}
export function exportColumns(filename: string, columns: CsvColumn[], rows: Row[]) {
  downloadCsv(
    filename,
    columns.map((c) => c.header),
    rows.map((r) => columns.map((c) => c.text?.(r) ?? "")),
  );
}
