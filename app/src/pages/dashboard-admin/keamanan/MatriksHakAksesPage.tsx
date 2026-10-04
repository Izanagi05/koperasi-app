import type { HakAkses, Row } from "@/types";
import { errMsg } from "@/services/api";
import { useMemo, useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch } from "@/hooks/useApp";
import { grantHakAkses, revokeHakAkses } from "@/services/peranHakAksesService";
import { fetchMe } from "@/services/authService";
import PageHeader from "@/components/ui/PageHeader";

/** Mengelola tabel peran_hak_akses (PK komposit id_peran + id_hak_akses). */
export default function MatriksHakAksesPage() {
  const dispatch = useAppDispatch();
  const t = useTables();
  const me = useAuthUser();
  const can = useCan();
  const toast = useToast();
  useLoad(["peran", "hak_akses", "peran_hak_akses"]);

  const [selected, setSelected] = useState<number | null>(null);
  const peran = selected ?? t.peran[0]?.id_peran;
  const editable = can("hak_akses.ubah");
  const has = (idHak: number) => t.peran_hak_akses.some((x: Row) => x.id_peran === peran && x.id_hak_akses === idHak);

  // Kelompokkan hak akses per modul. Nama modul diambil dari nama hak ("Lihat Anggota" -> "Anggota").
  const modules = useMemo(() => {
    const map = new Map<string, { modul: string; nama: string; hak: HakAkses[] }>();
    for (const h of t.hak_akses) {
      if (!map.has(h.modul)) map.set(h.modul, { modul: h.modul, nama: h.nama.slice(h.aksi.length + 1) || h.modul, hak: [] });
      map.get(h.modul)?.hak.push(h);
    }
    return [...map.values()];
  }, [t.hak_akses]);

  const toggle = async (idHak: number) => {
    try {
      const payload = { id_peran: peran, id_hak_akses: idHak };
      if (has(idHak)) await dispatch(revokeHakAkses(payload)).unwrap();
      else await dispatch(grantHakAkses(payload)).unwrap();
      if (peran === me.id_peran) dispatch(fetchMe()); // izin peran sendiri berubah -> segarkan menu
      toast("Hak akses diperbarui");
    } catch (err) {
      toast(errMsg(err), true);
    }
  };

  return (
    <>
      <PageHeader
        title="Matriks Hak Akses"
        desc="Atur izin setiap peran per modul"
        actions={
          <select value={peran ?? ""} onChange={(e) => setSelected(Number(e.target.value))} className="rounded-lg border border-slate-300 px-3 py-2 text-sm">
            {t.peran.map((p: Row) => <option key={p.id_peran} value={p.id_peran}>{p.nama}</option>)}
          </select>
        }
      />
      <section className="overflow-x-auto rounded-xl border border-slate-200 bg-white">
        <table className="w-full text-sm">
          <thead className="border-b border-slate-200 bg-slate-50 text-xs uppercase text-slate-500">
            <tr><th className="px-4 py-3 text-left">Modul</th><th className="px-4 py-3 text-left">Izin</th></tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {modules.map((m) => (
              <tr key={m.modul}>
                <td className="px-4 py-3 font-medium">{m.nama}</td>
                <td className="px-4 py-3">
                  <div className="flex flex-wrap gap-4">
                    {m.hak.map((h) => (
                      <label key={h.id_hak_akses} className="flex items-center gap-2 text-slate-600">
                        <input type="checkbox" disabled={!editable} checked={has(h.id_hak_akses)} onChange={() => toggle(h.id_hak_akses)} className="size-4 accent-brand-600" />
                        {h.aksi}
                      </label>
                    ))}
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </section>
    </>
  );
}
