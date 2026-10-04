import type { Id, Pinjaman, Row } from "@/types";
import { errMsg } from "@/services/api";
import { useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { submitPersetujuan } from "@/services/persetujuanPinjamanService";
import { Check, X } from "lucide-react";
import { rupiah, tanggal, waktu } from "@/lib/format";
import PageHeader from "@/components/ui/PageHeader";
import DataTable from "@/components/ui/DataTable";
import Badge from "@/components/ui/Badge";
import Button from "@/components/ui/Button";
import Modal from "@/components/ui/Modal";
import { ref } from "@/lib/refs";
interface Keputusan {
  loan: Pinjaman;
  keputusan: "Disetujui" | "Ditunda" | "Ditolak";
}

export default function PersetujuanPage() {
  const t = useTables();
  const user = useAuthUser();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.persetujuan_pinjaman.loadingAll || s.pinjaman.loadingAll);
  useLoad(["pinjaman", "persetujuan_pinjaman", "anggota", "pengguna"]);
  const [dlg, setDlg] = useState<Keputusan | null>(null);
  const [catatan, setCatatan] = useState("");
  const allowed = can("persetujuan.setujui");
  const queue = t.pinjaman.filter((p: Row) => ["Diproses", "Ditunda"].includes(p.status));
  const nama = (id: Id) => t.anggota.find((a: Row) => a.id_anggota === id)?.nama_lengkap;
  const submit = async () => {
    if (!dlg) return;
    if (!catatan.trim()) return toast("Catatan keputusan wajib diisi", true);
    const { loan, keputusan } = dlg;
    try {
      await dispatch(
        submitPersetujuan({ loan, keputusan, catatan, userId: user.id_pengguna }),
      ).unwrap();
      toast(`Pengajuan ${loan.nomor_pengajuan} ${keputusan.toLowerCase()}`);
      setDlg(null);
      setCatatan("");
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  return (
    <>
      <PageHeader
        title="Persetujuan Pinjaman"
        desc="Tinjau dan berikan keputusan atas pengajuan anggota"
      />
      <div className="mb-4 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-800">
        Apakah pinjaman yang disetujui langsung dicairkan masih menunggu konfirmasi mitra. Saat ini
        pencairan diproses manual di menu Pencairan.
      </div>
      <section className="rounded-xl border border-slate-200 bg-white">
        <DataTable
          loading={loading}
          rows={queue}
          columns={[
            { key: "n", header: "No. pengajuan", render: (r: Row) => r.nomor_pengajuan },
            { key: "a", header: "Anggota", render: (r: Row) => nama(r.id_anggota) },
            { key: "j", header: "Jumlah pokok", render: (r: Row) => rupiah(r.jumlah_pokok) },
            { key: "t", header: "Tujuan", render: (r: Row) => r.tujuan },
            { key: "d", header: "Tanggal", render: (r: Row) => tanggal(r.tanggal_pengajuan) },
            { key: "s", header: "Status", render: (r: Row) => <Badge>{r.status}</Badge> },
          ]}
          actions={(r: Row) =>
            allowed && (
              <div className="inline-flex gap-1">
                <Button icon={Check} onClick={() => setDlg({ loan: r as Pinjaman, keputusan: "Disetujui" })}>
                  Setujui
                </Button>
                <Button
                  variant="secondary"
                  onClick={() => setDlg({ loan: r as Pinjaman, keputusan: "Ditunda" })}
                >
                  Tunda
                </Button>
                <Button
                  variant="danger"
                  icon={X}
                  onClick={() => setDlg({ loan: r as Pinjaman, keputusan: "Ditolak" })}
                >
                  Tolak
                </Button>
              </div>
            )
          }
        />
      </section>
      {dlg && (
        <Modal
          title={`${dlg.keputusan.replace("Disetujui", "Setujui").replace("Ditolak", "Tolak").replace("Ditunda", "Tunda")} Pengajuan`}
          subtitle={`${dlg.loan.nomor_pengajuan} • ${nama(dlg.loan.id_anggota)} • ${rupiah(dlg.loan.jumlah_pokok)}`}
          onClose={() => setDlg(null)}
          footer={
            <>
              <Button variant="secondary" onClick={() => setDlg(null)}>
                Batal
              </Button>
              <Button variant={dlg.keputusan === "Ditolak" ? "danger" : "primary"} onClick={submit}>
                Konfirmasi
              </Button>
            </>
          }
        >
          <label className="block">
            <span className="mb-1 block text-sm font-medium">Catatan keputusan *</span>
            <textarea
              rows={4}
              value={catatan}
              onChange={(e) => setCatatan(e.target.value)}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm outline-none focus:border-brand-500"
            />
          </label>
        </Modal>
      )}

      <h2 className="mb-3 mt-8 text-lg font-semibold text-slate-900">Riwayat Keputusan</h2>
      <section className="rounded-xl border border-slate-200 bg-white">
        <DataTable
          rows={[...t.persetujuan_pinjaman].reverse()}
          columns={[
            { key: "p", header: "Pinjaman", render: (r: Row) => ref.pinjaman(r.id_pinjaman) },
            { key: "t", header: "Tahap", render: (r: Row) => r.tahap },
            { key: "u", header: "Penyetuju", render: (r: Row) => ref.pengguna(r.id_penyetuju) },
            { key: "k", header: "Keputusan", render: (r: Row) => <Badge>{r.keputusan}</Badge> },
            { key: "c", header: "Catatan", render: (r: Row) => r.catatan ?? "—" },
            { key: "w", header: "Waktu", render: (r: Row) => waktu(r.disetujui_pada) },
          ]}
        />
      </section>
    </>
  );
}
