import { useState } from "react";
import type { Row } from "@/types";
import type { ComputeFn, Field, ModalMode } from "@/types/resource";
import { useDb } from "@/store/db";
import { optionsFor, cellText } from "@/lib/fields";
import Modal from "./Modal";
import Button from "./Button";
import FormField from "./FormField";

interface Props {
  title: string;
  mode: ModalMode;
  row?: Row;
  fields: Field[];
  /** dipakai untuk cek field unique */
  table: string;
  pk: string;
  compute?: ComputeFn;
  onClose: () => void;
  onSubmit: (values: Row) => void;
}

/** Modal form berbasis config `fields`. Menangani tampilan, validasi, dan mode lihat/tambah/ubah. */
export default function FormModal({ title, mode, row, fields: all, table, pk, compute, onClose, onSubmit }: Props) {
  const tables = useDb((s) => s.tables);
  const isNew = mode === "new";
  const fields = all.filter((f) => mode === "view" || !f.hideInForm);

  const [values, setValues] = useState<Row>(() => {
    const v = Object.fromEntries(all.map((f) => {
      if (f.type === "password" && !isNew) return [f.name, ""];
      const def = typeof f.default === "function" ? (f.default as () => unknown)() : f.default;
      return [f.name, row?.[f.name] ?? def ?? (f.type === "checkbox" ? false : "")];
    }));
    return compute ? { ...v, ...compute(v, isNew) } : v;
  });
  const [errors, setErrors] = useState<Record<string, string>>({});

  const set = (f: Field, raw: any) => {
    const val = f.digitsOnly ? String(raw).replace(/\D/g, "") : raw;
    setValues((prev) => { const n = { ...prev, [f.name]: val }; return compute ? { ...n, ...compute(n, isNew) } : n; });
  };

  const validate = () => {
    const err: Record<string, string> = {};
    for (const f of fields) {
      const v = values[f.name];
      const empty = v === "" || v === null || v === undefined;
      if (f.required && empty && !(f.type === "password" && !isNew)) { err[f.name] = `${f.label} wajib diisi.`; continue; }
      if (empty) continue;
      if (f.exactLength && String(v).length !== f.exactLength) err[f.name] = `${f.label} harus ${f.exactLength} karakter.`;
      else if (f.type === "email" && !/^\S+@\S+\.\S+$/.test(v)) err[f.name] = "Format email tidak valid.";
      else if (f.type === "number" && f.min !== undefined && Number(v) < f.min) err[f.name] = `Minimal ${f.min}.`;
      else if (f.unique && (tables[table] ?? []).some((r) => r[pk] !== row?.[pk] && String(r[f.name]).toLowerCase() === String(v).toLowerCase())) err[f.name] = `${f.label} sudah digunakan.`;
    }
    setErrors(err);
    return Object.keys(err).length === 0;
  };

  const submit = () => {
    if (!validate()) return;
    const out: Row = {};
    for (const f of all) {
      if (f.hideInForm) continue;
      const v = values[f.name];
      if (f.type === "password" && !isNew && !v) continue;
      out[f.name] = f.type === "checkbox" ? !!v : v === "" ? null : f.type === "number" || f.fk ? Number(v) : v;
    }
    onSubmit(out);
  };

  let lastSection = "";
  return (
    <Modal wide title={mode === "view" ? `Detail ${title}` : isNew ? `Tambah ${title}` : `Ubah ${title}`} subtitle={mode === "view" ? undefined : "Kolom bertanda * wajib diisi"} onClose={onClose}
      footer={mode === "view" ? <Button variant="secondary" onClick={onClose}>Tutup</Button> : <><Button variant="secondary" onClick={onClose}>Batal</Button><Button onClick={submit}>Simpan</Button></>}>
      <div className="grid grid-cols-2 gap-4">
        {fields.map((f) => {
          const head = f.section && f.section !== lastSection ? (lastSection = f.section) : null;
          return (
            <div key={f.name} className="contents">
              {head && <h3 className="col-span-2 mt-2 border-b border-slate-100 pb-1 text-sm font-semibold text-brand-700">{head}</h3>}
              {mode === "view" ? (
                <div className={f.full || f.type === "textarea" || f.format === "json" ? "col-span-2" : ""}>
                  <p className="text-xs text-slate-500">{f.label}</p>
                  <p className="whitespace-pre-wrap break-all text-sm text-slate-900">{f.type === "password" ? "••••••••" : cellText(f, row ?? {}, tables)}</p>
                </div>
              ) : (
                <FormField field={f} value={values[f.name]} error={errors[f.name]} options={optionsFor(f, tables)} onChange={(v) => set(f, v)} />
              )}
            </div>
          );
        })}
      </div>
    </Modal>
  );
}
