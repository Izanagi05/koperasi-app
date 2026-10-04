import { Search } from "lucide-react";

export default function SearchBox({ value, onChange, placeholder = "Cari data..." }: { value: string; onChange: (v: string) => void; placeholder?: string }) {
  return (
    <label className="relative">
      <Search size={16} className="absolute left-3 top-1/2 -translate-y-1/2 text-slate-400" />
      <input value={value} onChange={(e) => onChange(e.target.value)} placeholder={placeholder}
        className="w-64 rounded-lg border border-slate-300 py-2 pl-9 pr-3 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20" />
    </label>
  );
}
