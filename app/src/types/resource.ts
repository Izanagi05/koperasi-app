import type { Row } from "./index";

export type FieldType = "text" | "number" | "date" | "textarea" | "select" | "checkbox" | "password" | "email" | "tel";
export type Format = "rupiah" | "date" | "datetime" | "badge" | "bool" | "json";
export interface Option { value: string | number; label: string }

/** Satu field di modal dialog. Inilah SATU-SATUNYA bagian yang berbasis config. */
export interface Field {
  name: string;
  label: string;
  type?: FieldType;
  options?: string[] | Option[];
  fk?: { table: string; pk: string; label: string | ((r: Row) => string) };
  /** format tampilan di mode "view" */
  format?: Format;
  required?: boolean;
  unique?: boolean;
  readOnly?: boolean;
  /** hanya tampil di mode "view" (mis. dibuat_pada) */
  hideInForm?: boolean;
  maxLength?: number;
  exactLength?: number;
  digitsOnly?: boolean;
  min?: number;
  placeholder?: string;
  hint?: string;
  default?: unknown | (() => unknown);
  full?: boolean;
  section?: string;
}

/** Hitung field turunan (mis. total) setiap isi form berubah. */
export type ComputeFn = (v: Row, isNew: boolean) => Row;
export type ModalMode = "new" | "edit" | "view";
export interface ModalState { mode: ModalMode; row?: Row }
