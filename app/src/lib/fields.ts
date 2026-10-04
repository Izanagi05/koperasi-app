import { rupiah, tanggal, waktu } from "./format";
import type { Row } from "@/types";
import type { TableName } from "@/services";
import type { Tables } from "@/hooks/useApp";

/** Relasi (foreign key) ke tabel lain; dipakai untuk opsi select dan label sel. */
export interface FkDef {
  table: TableName;
  pk: string;
  label: string | ((row: Row) => string);
}
export interface Option {
  value: string | number;
  label: string;
}
/** Definisi satu kolom/isian form pada Page (config HANYA untuk modal dialog). */
export interface FieldDef {
  name: string;
  label: string;
  type?: "text" | "number" | "date" | "email" | "tel" | "password" | "select" | "textarea" | "checkbox";
  format?: "badge" | "bool" | "date" | "datetime" | "json" | "rupiah";
  required?: boolean;
  unique?: boolean;
  readOnly?: boolean;
  hideInForm?: boolean;
  hideInTable?: boolean;
  full?: boolean;
  section?: string;
  hint?: string;
  placeholder?: string;
  min?: number;
  maxLength?: number;
  exactLength?: number;
  digitsOnly?: boolean;
  default?: unknown | (() => unknown);
  options?: (string | Option)[];
  fk?: FkDef;
}

export function optionsFor(f: FieldDef, tables: Tables): Option[] {
  if (f.fk) {
    const { table, pk, label } = f.fk;
    return ((tables[table] as Row[] | undefined) ?? []).map((r) => ({
      value: r[pk],
      label: typeof label === "function" ? label(r) : String(r[label]),
    }));
  }
  return (f.options ?? []).map((o) => (typeof o === "string" ? { value: o, label: o } : o));
}
export function cellText(f: FieldDef, row: Row, tables: Tables): string {
  const v = row[f.name];
  if (v === null || v === undefined || v === "") return "—";
  if (f.fk)
    return optionsFor(f, tables).find((o) => String(o.value) === String(v))?.label ?? String(v);
  if (f.format === "rupiah") return rupiah(v);
  if (f.format === "date") return tanggal(v);
  if (f.format === "datetime") return waktu(v);
  if (f.format === "bool") return v ? "Aktif" : "Nonaktif";
  if (f.format === "json") {
    try {
      return JSON.stringify(JSON.parse(v), null, 2);
    } catch {
      return String(v);
    }
  }
  return String(v);
}
