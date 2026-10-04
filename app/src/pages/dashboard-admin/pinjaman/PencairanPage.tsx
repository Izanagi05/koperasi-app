import type { Pinjaman, Row } from "@/types";
import { errMsg } from "@/services/api";
import { useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { processPencairan } from "@/services/pencairanPinjamanService";
import { rupiah, tanggal, today } from "@/lib/format";
import PageHeader from "@/components/ui/PageHeader";
import DataTable from "@/components/ui/DataTable";
import Button from "@/components/ui/Button";
import Modal from "@/components/ui/Modal";
import Badge from "@/components/ui/Badge";
import { METODE, ref } from "@/lib/refs";
const inp =
  "w-full rounded-lg border border-slate-300 px-3 py-2 text-sm outline-none focus:border-brand-500";
export default function PencairanPage() {
  const t = useTables();
  const user = useAuthUser();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.pinjaman.loadingAll || s.pencairan_pinjaman.loadingAll);
  useLoad(["pinjaman", "pencairan_pinjaman", "anggota", "pengguna"]);
  const [loan, setLoan] = useState<Pinjaman | null>(null);
  const [f, setF] = useState({
    nominal: 0,
    tanggal: today(),
    metode: "Transfer Bank",
    ref: "",
    catatan: "",
  });
  const queue = t.pinjaman.filter((p: Row) => p.status === "Disetujui");
  const open = (r: Row) => {
    setLoan(r as Pinjaman);
    setF({
      nominal: r.jumlah_pokok,
      tanggal: today(),
      metode: "Transfer Bank",
      ref: "",
      catatan: "",
    });
  };
  const submit = async () => {
    if (!loan) return;
    if (!f.nominal || f.nominal <= 0) return toast("Nominal wajib diisi", true);
    try {
      await dispatch(processPencairan({ loan, form: f, userId: user.id_pengguna })).unwrap();
      toast("Pencairan dicatat; transaksi keuangan & kas dibuat otomatis");
      setLoan(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  return (
    <>
      <PageHeader
        title="Pencairan Pinjaman"
        desc="Proses pencairan pinjaman yang telah disetujui"
      />
      <section className="rounded-xl border border-slate-200 bg-white">
        <DataTable
          loading={loading}
          rows={queue}
          columns={[
            { key: "n", header: "No. pengajuan", render: (r: Row) => r.nomor_pengajuan },
            {
              key: "a",
              header: "Anggota",
              render: (r: Row) => t.anggota.find((a: Row) => a.id_anggota === r.id_anggota)?.nama_lengkap,
            },
            { key: "j", header: "Jumlah pokok", render: (r: Row) => rupiah(r.jumlah_pokok) },
            { key: "k", header: "Total kewajiban", render: (r: Row) => rupiah(r.total_kewajiban) },
          ]}
          actions={(r: Row) =>
            can("pencairan.proses") && <Button onClick={() => open(r)}>Proses Pencairan</Button>
          }
        />
      </section>
      {loan && (
        <Modal
          title="Catat Pencairan"
          subtitle={loan.nomor_pengajuan}
          onClose={() => setLoan(null)}
          footer={
            <>
              <Button variant="secondary" onClick={() => setLoan(null)}>
                Batal
              </Button>
              <Button onClick={submit}>Catat Pencairan</Button>
            </>
          }
        >
          <div className="grid grid-cols-2 gap-4">
            <label>
              <span className="mb-1 block text-sm font-medium">Nominal</span>
              <input
                className={inp}
                type="number"
                value={f.nominal}
                onChange={(e) => setF({ ...f, nominal: Number(e.target.value) })}
              />
            </label>
            <label>
              <span className="mb-1 block text-sm font-medium">Tanggal</span>
              <input
                className={inp}
                type="date"
                value={f.tanggal}
                onChange={(e) => setF({ ...f, tanggal: e.target.value })}
              />
            </label>
            <label>
              <span className="mb-1 block text-sm font-medium">Metode</span>
              <select
                className={inp}
                value={f.metode}
                onChange={(e) => setF({ ...f, metode: e.target.value })}
              >
                {METODE.map((m) => (
                  <option key={m}>{m}</option>
                ))}
              </select>
            </label>
            <label>
              <span className="mb-1 block text-sm font-medium">Nomor referensi</span>
              <input
                className={inp}
                value={f.ref}
                onChange={(e) => setF({ ...f, ref: e.target.value })}
              />
            </label>
            <label className="col-span-2">
              <span className="mb-1 block text-sm font-medium">Catatan</span>
              <textarea
                className={inp}
                rows={2}
                value={f.catatan}
                onChange={(e) => setF({ ...f, catatan: e.target.value })}
              />
            </label>
          </div>
        </Modal>
      )}

      <h2 className="mb-3 mt-8 text-lg font-semibold text-slate-900">Riwayat Pencairan</h2>
      <section className="rounded-xl border border-slate-200 bg-white">
        <DataTable
          rows={[...t.pencairan_pinjaman].reverse()}
          columns={[
            { key: "p", header: "Pinjaman", render: (r: Row) => ref.pinjaman(r.id_pinjaman) },
            { key: "n", header: "Nominal", render: (r: Row) => rupiah(r.nominal) },
            { key: "d", header: "Tanggal", render: (r: Row) => tanggal(r.tanggal_pencairan) },
            { key: "m", header: "Metode", render: (r: Row) => r.metode_pembayaran },
            { key: "r", header: "No. Referensi", render: (r: Row) => r.nomor_referensi ?? "—" },
            { key: "s", header: "Status", render: (r: Row) => <Badge>{r.status}</Badge> },
            { key: "o", header: "Diproses oleh", render: (r: Row) => ref.pengguna(r.diproses_oleh) },
          ]}
        />
      </section>
    </>
  );
}
