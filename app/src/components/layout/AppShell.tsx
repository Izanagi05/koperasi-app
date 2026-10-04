import type { ReactNode } from "react";
import { ChevronRight } from "lucide-react";
import Sidebar from "./Sidebar";
import Toaster from "../ui/Toaster";

export default function AppShell({ route, go, title, children }: { route: string; go: (r: string) => void; title: string; children: ReactNode }) {
  return (
    <div className="flex h-screen">
      <Sidebar route={route} go={go} />
      <main className="flex-1 overflow-y-auto">
        <header className="sticky top-0 z-10 flex h-14 items-center gap-1 border-b border-slate-200 bg-white/90 px-8 text-sm text-slate-500 backdrop-blur">
          Sistem Informasi <ChevronRight size={14} /> <span className="font-medium text-slate-900">{title}</span>
        </header>
        <div className="mx-auto max-w-7xl p-8">{children}</div>
      </main>
      <Toaster />
    </div>
  );
}
