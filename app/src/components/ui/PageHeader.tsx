import type { ReactNode } from "react";

export default function PageHeader({ title, desc, actions }: { title: string; desc?: string; actions?: ReactNode }) {
  return (
    <div className="mb-6 flex items-end justify-between gap-4">
      <div><h1 className="text-2xl font-semibold text-slate-900">{title}</h1>{desc && <p className="text-sm text-slate-500">{desc}</p>}</div>
      {actions}
    </div>
  );
}
