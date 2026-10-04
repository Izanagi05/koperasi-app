import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addTransaksiKas,
  updateTransaksiKas,
  deleteTransaksiKas,
} from "@/services/transaksiKasService";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah, tanggal, today } from "@/lib/format";
import { fkTransaksiKeuangan, ref } from "@/lib/refs";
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
    name: "id_transaksi_keuangan",
    label: "Transaksi keuangan",
    type: "select",
    fk: fkTransaksiKeuangan,
    required: true,
  },
  {
    name: "jenis",
    label: "Jenis",
    type: "select",
    options: ["Masuk", "Keluar"],
    format: "badge",
    required: true,
  },
  { name: "nominal", label: "Nominal", type: "number", format: "rupiah", min: 1, required: true },
  {
    name: "tanggal_transaksi",
    label: "Tanggal",
    type: "date",
    format: "date",
    default: today,
    required: true,
  },
  { name: "catatan", label: "Catatan", type: "textarea" },
];
// ===== Halaman: ubah bebas di sini =====
export default function KasPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.transaksi_kas.loadingAll);
  useLoad(["transaksi_kas", "transaksi_keuangan"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.transaksi_kas
    .filter((r: Row) => status === "Semua" || r.jenis === status)
    .filter((r: Row) =>
      [ref.trx(r.id_transaksi_keuangan), r.catatan]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "id_transaksi_keuangan",
      header: "Transaksi",
      render: (r: Row) => ref.trx(r.id_transaksi_keuangan),
      text: (r: Row) => ref.trx(r.id_transaksi_keuangan),
    },
    {
      key: "jenis",
      header: "Jenis",
      render: (r: Row) => (r.jenis ? <Badge>{r.jenis}</Badge> : "—"),
      text: (r: Row) => String(r.jenis ?? ""),
    },
    {
      key: "nominal",
      header: "Nominal",
      render: (r: Row) => rupiah(r.nominal),
      text: (r: Row) => rupiah(r.nominal),
    },
    {
      key: "tanggal_transaksi",
      header: "Tanggal",
      render: (r: Row) => tanggal(r.tanggal_transaksi),
      text: (r: Row) => tanggal(r.tanggal_transaksi),
    },
    {
      key: "catatan",
      header: "Catatan",
      render: (r: Row) => r.catatan ?? "—",
      text: (r: Row) => String(r.catatan ?? ""),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addTransaksiKas({ ...v })).unwrap();
        toast("Kas berhasil ditambahkan");
      } else {
        await dispatch(
          updateTransaksiKas({ id: modal.row.id_transaksi_kas, data: { ...v } }),
        ).unwrap();
        toast("Kas berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteTransaksiKas(del.id_transaksi_kas)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Kas" desc="Pantau kas masuk dan kas keluar koperasi" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Masuk", "Keluar"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("transaksi_kas.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("kas.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Transaksi Kas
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
              onEdit={can("kas.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("kas.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Kas"
          table="transaksi_kas"
          pk="id_transaksi_kas"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && <ConfirmDelete title="Hapus kas?" onClose={() => setDel(null)} onConfirm={remove} />}
    </>
  );
}
