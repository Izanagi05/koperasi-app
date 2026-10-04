const tone = (t: string) =>
  ["aktif", "lunas", "disetujui", "dicairkan", "selesai", "masuk", "berjalan"].includes(t) ? "bg-emerald-50 text-emerald-700 ring-emerald-600/20"
  : ["diproses", "ditunda", "menunggu", "sebagian", "draf"].includes(t) ? "bg-amber-50 text-amber-700 ring-amber-600/20"
  : ["ditolak", "nonaktif", "menunggak", "dibatalkan", "keluar"].includes(t) ? "bg-red-50 text-red-700 ring-red-600/20"
  : "bg-slate-100 text-slate-600 ring-slate-500/20";

export default function Badge({ children }: { children: string }) {
  return <span className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium ring-1 ring-inset ${tone(children.toLowerCase())}`}>{children}</span>;
}
