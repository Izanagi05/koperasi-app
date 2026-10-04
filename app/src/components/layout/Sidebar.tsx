import { useState } from "react";
import { ChevronDown, Circle, Landmark, LogOut } from "lucide-react";
import { nav } from "@/config/navigation";
import { logoutUser } from "@/services/authService";
import { useAppDispatch, useCan, useUser } from "@/hooks/useApp";
import { initials } from "@/lib/format";

export default function Sidebar({ route, go }: { route: string; go: (r: string) => void }) {
  const dispatch = useAppDispatch();
  const user = useUser();
  const can = useCan();
  const peran = user?.nama_peran;
  const [open, setOpen] = useState<string | null>(nav.find((n) => n.children?.some((c) => c.route === route))?.label ?? null);

  return (
    <aside className="flex w-64 shrink-0 flex-col bg-brand-900 text-brand-100">
      <div className="flex items-center gap-3 px-5 py-5 text-white">
        <span className="grid size-9 place-items-center rounded-xl bg-white/10"><Landmark size={18} /></span>
        <div className="text-xs leading-tight">Koperasi<br /><b className="text-sm">Sejahtera Bersama</b></div>
      </div>
      <nav className="flex-1 space-y-1 overflow-y-auto px-3 py-2">
        {nav.map((item) => {
          const kids = item.children?.filter((c) => can(c.perm));
          if (item.children ? !kids?.length : !can(item.perm!)) return null;
          const active = item.route === route || kids?.some((c) => c.route === route);
          const Icon = item.icon ?? Circle;
          return (
            <div key={item.label}>
              <button onClick={() => (item.route ? go(item.route) : setOpen(open === item.label ? null : item.label))}
                className={`flex w-full items-center gap-3 rounded-lg px-3 py-2 text-sm transition hover:bg-white/10 ${active ? "bg-white/10 text-white" : ""}`}>
                <Icon size={18} /><span className="flex-1 text-left">{item.label}</span>
                {kids && <ChevronDown size={14} className={open === item.label ? "rotate-180" : ""} />}
              </button>
              {kids && open === item.label && (
                <div className="ml-5 mt-1 space-y-0.5 border-l border-white/10 pl-3">
                  {kids.map((c) => (
                    <button key={c.route} onClick={() => go(c.route)} className={`block w-full rounded-md px-3 py-1.5 text-left text-sm hover:text-white ${route === c.route ? "font-medium text-white" : ""}`}>{c.label}</button>
                  ))}
                </div>
              )}
            </div>
          );
        })}
      </nav>
      <div className="flex items-center gap-3 border-t border-white/10 p-4 text-white">
        <span className="grid size-9 place-items-center rounded-full bg-brand-500 text-xs font-semibold">{initials(user?.nama_pengguna ?? "".replace(".", " "))}</span>
        <div className="flex-1 text-sm leading-tight"><strong className="block">{user?.nama_pengguna}</strong><small className="text-brand-100">{peran}</small></div>
        <button title="Keluar" onClick={() => dispatch(logoutUser())} className="rounded-lg p-1.5 hover:bg-white/10"><LogOut size={18} /></button>
      </div>
    </aside>
  );
}
