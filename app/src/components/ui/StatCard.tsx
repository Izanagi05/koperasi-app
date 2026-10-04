import type { LucideIcon } from "lucide-react";

const tones = { teal: "bg-brand-50 text-brand-600", blue: "bg-blue-50 text-blue-600", gold: "bg-amber-50 text-amber-600", red: "bg-red-50 text-red-600" };

export default function StatCard({ label, value, meta, icon: Icon, tone = "teal" }:
  { label: string; value: string; meta?: string; icon: LucideIcon; tone?: keyof typeof tones }) {
  return (
    <div className="flex items-center gap-4 rounded-xl border border-slate-200 bg-white p-4">
      <div className={`grid size-11 place-items-center rounded-xl ${tones[tone]}`}><Icon size={20} /></div>
      <div><p className="text-xs text-slate-500">{label}</p><p className="text-xl font-semibold text-slate-900">{value}</p>{meta && <p className="text-xs text-slate-400">{meta}</p>}</div>
    </div>
  );
}
