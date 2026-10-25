import type { ReactNode } from 'react'

export function WorkspaceHeader({
  eyebrow = 'Sistem Informasi Koperasi',
  title,
  description,
  actions,
}: {
  eyebrow?: string
  title: string
  description?: string
  actions?: ReactNode
}) {
  return (
    <div className="flex flex-col gap-4 rounded-2xl border border-[#DCE3DE] bg-white p-5 shadow-xs sm:flex-row sm:items-start sm:justify-between sm:p-6">
      <div className="min-w-0">
        <p className="text-[10px] font-bold uppercase tracking-[0.18em] text-emerald-800">{eyebrow}</p>
        <h1 className="mt-1 text-2xl font-extrabold tracking-tight text-[#17211C]">{title}</h1>
        {description && <p className="mt-1.5 max-w-3xl text-sm leading-6 text-[#526158]">{description}</p>}
      </div>
      {actions && <div className="flex shrink-0 flex-wrap items-center gap-2">{actions}</div>}
    </div>
  )
}

export function MetricCard({
  label,
  value,
  note,
  tone = 'green',
}: {
  label: string
  value: string
  note?: string
  tone?: 'green' | 'blue' | 'amber' | 'slate'
}) {
  const tones = {
    green: 'bg-emerald-50 text-emerald-800 border-emerald-100',
    blue: 'bg-sky-50 text-sky-800 border-sky-100',
    amber: 'bg-amber-50 text-amber-800 border-amber-100',
    slate: 'bg-slate-50 text-slate-800 border-slate-200',
  }
  return (
    <div className="rounded-2xl border border-[#DCE3DE] bg-white p-4 shadow-xs sm:p-5">
      <div className="flex items-start justify-between gap-3">
        <p className="text-xs font-semibold text-[#526158]">{label}</p>
        <span className={`rounded-lg border px-2 py-1 text-[9px] font-bold uppercase tracking-wide ${tones[tone]}`}>2026</span>
      </div>
      <p className="mt-3 text-xl font-extrabold tracking-tight text-[#17211C] sm:text-2xl">{value}</p>
      {note && <p className="mt-1.5 text-[11px] leading-5 text-[#7A857F]">{note}</p>}
    </div>
  )
}

export function StatusPill({ status }: { status: string }) {
  const value = status.toLowerCase()
  const tone = value.includes('posted') || value.includes('approved') || value.includes('paid') || value.includes('closed') || value.includes('completed') || value.includes('aktif')
    ? 'bg-emerald-50 text-emerald-800 border-emerald-200'
    : value.includes('cancel') || value.includes('reject') || value.includes('inactive')
      ? 'bg-red-50 text-red-700 border-red-200'
      : value.includes('pending') || value.includes('draft') || value.includes('open') || value.includes('review') || value.includes('partial')
        ? 'bg-amber-50 text-amber-800 border-amber-200'
        : 'bg-slate-50 text-slate-700 border-slate-200'
  const label = status.replaceAll('_', ' ').toLowerCase().replace(/\b\w/g, (character) => character.toUpperCase())
  return <span className={`inline-flex whitespace-nowrap rounded-full border px-2.5 py-1 text-[10px] font-bold ${tone}`}>{label}</span>
}

export function SectionCard({ title, description, children, actions }: { title: string; description?: string; children: ReactNode; actions?: ReactNode }) {
  return (
    <section className="overflow-hidden rounded-2xl border border-[#DCE3DE] bg-white shadow-xs">
      <div className="flex flex-col gap-2 border-b border-[#E8EDE8] px-5 py-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h2 className="text-sm font-extrabold text-[#17211C]">{title}</h2>
          {description && <p className="mt-1 text-xs leading-5 text-[#7A857F]">{description}</p>}
        </div>
        {actions && <div className="flex items-center gap-2">{actions}</div>}
      </div>
      {children}
    </section>
  )
}

export const tableHeadClass = 'px-4 py-3 text-left text-[10px] font-bold uppercase tracking-wider text-[#526158]'
export const tableCellClass = 'px-4 py-3 text-xs text-[#37453C] align-middle'

export function EmptyTableRow({ columns, label = 'Belum ada data untuk ditampilkan.' }: { columns: number; label?: string }) {
  return <tr><td colSpan={columns} className="px-4 py-12 text-center text-xs text-[#7A857F]">{label}</td></tr>
}
