import { useState, type ReactNode } from "react";
import { ChevronLeft, ChevronRight, Search } from "lucide-react";
import type { Row } from "@/types";

export interface Column {
  key: string;
  header: string;
  render: (row: Row) => ReactNode;
  /** teks polos untuk ekspor CSV */
  text?: (row: Row) => string;
}

export default function DataTable({ columns, rows, actions, pageSize = 8 }:
  { columns: Column[]; rows: Row[]; actions?: (row: Row) => ReactNode; pageSize?: number }) {
  const [page, setPage] = useState(1);
  const pages = Math.max(1, Math.ceil(rows.length / pageSize));
  const cur = Math.min(page, pages);
  const slice = rows.slice((cur - 1) * pageSize, cur * pageSize);

  if (!rows.length)
    return (
      <div className="grid place-items-center gap-1 py-16 text-center">
        <span className="grid size-12 place-items-center rounded-full bg-slate-100 text-slate-400"><Search /></span>
        <strong className="text-slate-700">Belum ada data yang sesuai</strong>
        <p className="text-sm text-slate-500">Coba ubah kata kunci atau filter yang digunakan.</p>
      </div>
    );

  return (
    <>
      <div className="overflow-x-auto">
        <table className="w-full text-left text-sm">
          <thead className="border-y border-slate-200 bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
            <tr>{columns.map((c) => <th key={c.key} className="whitespace-nowrap px-4 py-3 font-medium">{c.header}</th>)}{actions && <th className="px-4 py-3 text-right font-medium">Aksi</th>}</tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {slice.map((r, i) => (
              <tr key={i} className="hover:bg-slate-50/70">
                {columns.map((c, j) => <td key={c.key} className={`px-4 py-3 ${j === 0 ? "font-medium text-slate-900" : "text-slate-600"}`}>{c.render(r)}</td>)}
                {actions && <td className="px-4 py-3 text-right">{actions(r)}</td>}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="flex items-center justify-between px-4 py-3 text-sm text-slate-500">
        <span>Menampilkan {(cur - 1) * pageSize + 1}–{Math.min(cur * pageSize, rows.length)} dari {rows.length} data</span>
        <div className="flex items-center gap-1">
          <button disabled={cur === 1} onClick={() => setPage(cur - 1)} className="rounded-lg p-1.5 hover:bg-slate-100 disabled:opacity-40"><ChevronLeft size={16} /></button>
          <span className="px-2">{cur} / {pages}</span>
          <button disabled={cur === pages} onClick={() => setPage(cur + 1)} className="rounded-lg p-1.5 hover:bg-slate-100 disabled:opacity-40"><ChevronRight size={16} /></button>
        </div>
      </div>
    </>
  );
}
