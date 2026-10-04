import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addPembayaranPinjaman,
  updatePembayaranPinjaman,
  deletePembayaranPinjaman,
} from "@/services/pembayaranPinjamanService";
import { getTables } from "@/lib/refs";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah, tanggal, today } from "@/lib/format";
import {
  F_DIBUAT,
  F_DIPERBARUI,
  METODE,
  fkAngsuran,
  fkPengguna,
  fkPinjaman,
  nextNumber,
  ref,
} from "@/lib/refs";
import Button from "@/components/ui/Button";
import Badge from "@/components/ui/Badge";
import PageHeader from "@/components/ui/PageHeader";
import SearchBox from "@/components/ui/SearchBox";
import RowActions from "@/components/ui/RowActions";
import DataTable, { type Column } from "@/components/ui/DataTable";
import FormModal from "@/components/ui/FormModal";
import ConfirmDelete from "@/components/ui/ConfirmDelete";
// ===== Config HANYA untuk modal dialog =====
const fields: FieldDef[] = [
  {
    name: "nomor_kwitansi",
    label: "Nomor kwitansi",
    required: true,
    unique: true,
    default: () => nextNumber("KWT", "pembayaran_pinjaman", "nomor_kwitansi"),
  },
  { name: "id_angsuran", label: "Angsuran", type: "select", fk: fkAngsuran, required: true },
  {
    name: "id_pinjaman",
    label: "Pinjaman",
    type: "select",
    fk: fkPinjaman,
    readOnly: true,
    hint: "Terisi otomatis dari angsuran",
  },
  { name: "nominal", label: "Nominal", type: "number", format: "rupiah", min: 1, required: true },
  {
    name: "tanggal_pembayaran",
    label: "Tanggal pembayaran",
    type: "date",
    format: "date",
    default: today,
    required: true,
  },
  {
    name: "metode_pembayaran",
    label: "Metode pembayaran",
    type: "select",
    options: METODE,
    default: "Tunai",
    required: true,
  },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Selesai", "Dibatalkan"],
    format: "badge",
    default: "Selesai",
    required: true,
  },
  { name: "dicatat_oleh", label: "Dicatat oleh", type: "select", fk: fkPengguna, hideInForm: true },
  { name: "catatan", label: "Catatan", type: "textarea" },
  F_DIBUAT,
  F_DIPERBARUI,
];
const compute = (v: Row) => {
  const t = getTables();
  const ang = t.angsuran_pinjaman.find((a: Row) => String(a.id_angsuran) === String(v.id_angsuran));
  const per = t.periode_pinjaman.find((p: Row) => p.id_periode_pinjaman === ang?.id_periode_pinjaman);
  return { id_pinjaman: per?.id_pinjaman ?? "" };
};
// ===== Halaman: ubah bebas di sini =====
export default function PembayaranPage() {
  const tables = useTables();
  const user = useAuthUser();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.pembayaran_pinjaman.loadingAll);
  useLoad(["pembayaran_pinjaman", "angsuran_pinjaman", "periode_pinjaman", "pinjaman", "pengguna"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.pembayaran_pinjaman
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [r.nomor_kwitansi, ref.angsuran(r.id_angsuran)]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "nomor_kwitansi",
      header: "No. Kwitansi",
      render: (r: Row) => r.nomor_kwitansi ?? "—",
      text: (r: Row) => String(r.nomor_kwitansi ?? ""),
    },
    {
      key: "id_angsuran",
      header: "Angsuran",
      render: (r: Row) => ref.angsuran(r.id_angsuran),
      text: (r: Row) => ref.angsuran(r.id_angsuran),
    },
    {
      key: "nominal",
      header: "Nominal",
      render: (r: Row) => rupiah(r.nominal),
      text: (r: Row) => rupiah(r.nominal),
    },
    {
      key: "tanggal_pembayaran",
      header: "Tanggal",
      render: (r: Row) => tanggal(r.tanggal_pembayaran),
      text: (r: Row) => tanggal(r.tanggal_pembayaran),
    },
    {
      key: "metode_pembayaran",
      header: "Metode",
      render: (r: Row) => r.metode_pembayaran ?? "—",
      text: (r: Row) => String(r.metode_pembayaran ?? ""),
    },
    {
      key: "status",
      header: "Status",
      render: (r: Row) => (r.status ? <Badge>{r.status}</Badge> : "—"),
      text: (r: Row) => String(r.status ?? ""),
    },
    {
      key: "dicatat_oleh",
      header: "Dicatat oleh",
      render: (r: Row) => ref.pengguna(r.dicatat_oleh),
      text: (r: Row) => ref.pengguna(r.dicatat_oleh),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addPembayaranPinjaman({ ...v, dicatat_oleh: user.id_pengguna })).unwrap();
        toast("Pembayaran Pinjaman berhasil ditambahkan");
      } else {
        await dispatch(
          updatePembayaranPinjaman({ id: modal.row.id_pembayaran_pinjaman, data: { ...v } }),
        ).unwrap();
        toast("Pembayaran Pinjaman berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deletePembayaranPinjaman(del.id_pembayaran_pinjaman)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Pembayaran Pinjaman" desc="Catat pembayaran angsuran anggota" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Selesai", "Dibatalkan"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("pembayaran_pinjaman.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("pembayaran.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Catat Pembayaran
            </Button>
          )}
        </div>
        <DataTable
          loading={loading}
          columns={columns}
          rows={rows}
          actions={(r: Row) => (
            <RowActions
              onView={() => setModal({ mode: "view", row: r })}
              onEdit={can("pembayaran.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("pembayaran.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Pembayaran Pinjaman"
          table="pembayaran_pinjaman"
          pk="id_pembayaran_pinjaman"
          fields={fields}
          compute={compute}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete
          title="Hapus pembayaran pinjaman?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
