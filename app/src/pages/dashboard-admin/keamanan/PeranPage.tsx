import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { addPeran, updatePeran, deletePeran } from "@/services/peranService";
import { Download, Plus } from "lucide-react";
import { exportColumns } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI } from "@/lib/refs";
import Button from "@/components/ui/Button";
import PageHeader from "@/components/ui/PageHeader";
import SearchBox from "@/components/ui/SearchBox";
import RowActions from "@/components/ui/RowActions";
import DataTable, { type Column } from "@/components/ui/DataTable";
import FormModal from "@/components/ui/FormModal";
import ConfirmDelete from "@/components/ui/ConfirmDelete";
// ===== Config HANYA untuk modal dialog =====
const fields: FieldDef[] = [
  { name: "nama", label: "Nama peran", required: true, unique: true, maxLength: 50 },
  { name: "deskripsi", label: "Deskripsi", type: "textarea" },
  F_DIBUAT,
  F_DIPERBARUI,
];
// ===== Halaman: ubah bebas di sini =====
export default function PeranPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.peran.loadingAll);
  useLoad(["peran", "peran_hak_akses"]);
  const [search, setSearch] = useState("");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.peran
    .filter((r: Row) => [r.nama, r.deskripsi].join(" ").toLowerCase().includes(search.toLowerCase()))
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "nama",
      header: "Nama Peran",
      render: (r: Row) => r.nama ?? "—",
      text: (r: Row) => String(r.nama ?? ""),
    },
    {
      key: "deskripsi",
      header: "Deskripsi",
      render: (r: Row) => r.deskripsi ?? "—",
      text: (r: Row) => String(r.deskripsi ?? ""),
    },
    {
      key: "izin",
      header: "Jumlah Izin",
      render: (r: Row) =>
        `${tables.peran_hak_akses.filter((x: Row) => x.id_peran === r.id_peran).length} izin`,
      text: (r: Row) => `${tables.peran_hak_akses.filter((x: Row) => x.id_peran === r.id_peran).length}`,
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addPeran({ ...v })).unwrap();
        toast("Peran berhasil ditambahkan");
      } else {
        await dispatch(updatePeran({ id: modal.row.id_peran, data: { ...v } })).unwrap();
        toast("Peran berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deletePeran(del.id_peran)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Peran" desc="Kelola peran pengguna sistem" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("peran.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("peran.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Peran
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
              onEdit={can("peran.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("peran.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Peran"
          table="peran"
          pk="id_peran"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete title="Hapus peran?" onClose={() => setDel(null)} onConfirm={remove} />
      )}
    </>
  );
}
