import type { Field, Option } from "@/types/resource";

const base = "w-full rounded-lg border bg-white px-3 py-2 text-sm outline-none transition focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20 disabled:bg-slate-100 disabled:text-slate-500";

export default function FormField({ field: f, value, onChange, error, disabled, options }:
  { field: Field; value: any; onChange: (v: any) => void; error?: string; disabled?: boolean; options: Option[] }) {
  const cls = `${base} ${error ? "border-red-400" : "border-slate-300"}`;
  const type = f.type ?? "text";
  const common = { disabled: disabled || f.readOnly, className: cls };
  return (
    <label className={`block ${f.full || type === "textarea" ? "col-span-2" : ""}`}>
      {type !== "checkbox" && <span className="mb-1 block text-sm font-medium text-slate-700">{f.label}{f.required && <b className="text-red-500"> *</b>}</span>}
      {type === "textarea" ? <textarea rows={3} {...common} value={value ?? ""} placeholder={f.placeholder} onChange={(e) => onChange(e.target.value)} />
        : type === "select" ? (
          <select {...common} value={value ?? ""} onChange={(e) => onChange(e.target.value)}>
            <option value="">Pilih...</option>
            {options.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
          </select>)
        : type === "checkbox" ? (
          <span className="flex items-center gap-2 pt-6 text-sm text-slate-700">
            <input type="checkbox" disabled={common.disabled} checked={!!value} onChange={(e) => onChange(e.target.checked)} className="size-4 accent-brand-600" />{f.label}
          </span>)
        : <input {...common} type={type} value={value ?? ""} placeholder={f.placeholder} maxLength={f.maxLength ?? f.exactLength} min={f.min} onChange={(e) => onChange(e.target.value)} />}
      {f.hint && !error && <small className="mt-1 block text-xs text-slate-500">{f.hint}</small>}
      {error && <small className="mt-1 block text-xs text-red-600">{error}</small>}
    </label>
  );
}
