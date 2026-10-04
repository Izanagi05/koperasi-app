import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { addSimpanan, updateSimpanan, deleteSimpanan } from "@/services/simpananService";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkAnggota, ref } from "@/lib/refs";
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
  { name: "id_anggota", label: "Anggota", type: "select", fk: fkAnggota, required: true },
  {
    name: "jenis",
    label: "Jenis simpanan",
    type: "select",
    options: ["Pokok", "Wajib", "Sukarela"],
    required: true,
  },
  { name: "nominal", label: "Nominal", type: "number", format: "rupiah", min: 0, required: true },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Aktif", "Nonaktif"],
    format: "badge",
    default: "Aktif",
    required: true,
  },
  F_DIBUAT,
  F_DIPERBARUI,
];
// ===== Halaman: ubah bebas di sini =====
export default function SimpananPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.simpanan.loadingAll);
  useLoad(["simpanan", "anggota"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.simpanan
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [ref.anggota(r.id_anggota), r.jenis].join(" ").toLowerCase().includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "id_anggota",
      header: "Anggota",
      render: (r: Row) => ref.anggota(r.id_anggota),
      text: (r: Row) => ref.anggota(r.id_anggota),
    },
    {
      key: "jenis",
      header: "Jenis",
      render: (r: Row) => r.jenis ?? "—",
      text: (r: Row) => String(r.jenis ?? ""),
    },
    {
      key: "nominal",
      header: "Nominal",
      render: (r: Row) => rupiah(r.nominal),
      text: (r: Row) => rupiah(r.nominal),
    },
    {
      key: "status",
      header: "Status",
      render: (r: Row) => (r.status ? <Badge>{r.status}</Badge> : "—"),
      text: (r: Row) => String(r.status ?? ""),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addSimpanan({ ...v })).unwrap();
        toast("Simpanan berhasil ditambahkan");
      } else {
        await dispatch(updateSimpanan({ id: modal.row.id_simpanan, data: { ...v } })).unwrap();
        toast("Simpanan berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteSimpanan(del.id_simpanan)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Data Simpanan" desc="Kelola saldo dan jenis simpanan anggota" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Aktif", "Nonaktif"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("simpanan.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("simpanan.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Simpanan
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
              onEdit={can("simpanan.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("simpanan.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Simpanan"
          table="simpanan"
          pk="id_simpanan"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete title="Hapus simpanan?" onClose={() => setDel(null)} onConfirm={remove} />
      )}
    </>
  );
}
