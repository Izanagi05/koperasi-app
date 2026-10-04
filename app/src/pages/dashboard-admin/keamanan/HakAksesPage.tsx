import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { addHakAkses, updateHakAkses, deleteHakAkses } from "@/services/hakAksesService";
import { Download, Plus } from "lucide-react";
import { exportColumns } from "@/lib/format";
import { F_DIBUAT } from "@/lib/refs";
import Button from "@/components/ui/Button";
import PageHeader from "@/components/ui/PageHeader";
import SearchBox from "@/components/ui/SearchBox";
import RowActions from "@/components/ui/RowActions";
import DataTable, { type Column } from "@/components/ui/DataTable";
import FormModal from "@/components/ui/FormModal";
import ConfirmDelete from "@/components/ui/ConfirmDelete";
// ===== Config HANYA untuk modal dialog =====
const fields: FieldDef[] = [
  {
    name: "kode",
    label: "Kode",
    required: true,
    unique: true,
    placeholder: "anggota.tambah",
    hint: "Format: modul.aksi",
  },
  { name: "nama", label: "Nama", required: true },
  { name: "modul", label: "Modul", required: true },
  {
    name: "aksi",
    label: "Aksi",
    type: "select",
    options: ["lihat", "tambah", "ubah", "hapus", "setujui", "proses"],
    required: true,
  },
  F_DIBUAT,
];
// ===== Halaman: ubah bebas di sini =====
export default function HakAksesPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.hak_akses.loadingAll);
  useLoad(["hak_akses"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.hak_akses
    .filter((r: Row) => status === "Semua" || r.aksi === status)
    .filter((r: Row) => [r.kode, r.nama, r.modul].join(" ").toLowerCase().includes(search.toLowerCase()))
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "kode",
      header: "Kode",
      render: (r: Row) => r.kode ?? "—",
      text: (r: Row) => String(r.kode ?? ""),
    },
    {
      key: "nama",
      header: "Nama",
      render: (r: Row) => r.nama ?? "—",
      text: (r: Row) => String(r.nama ?? ""),
    },
    {
      key: "modul",
      header: "Modul",
      render: (r: Row) => r.modul ?? "—",
      text: (r: Row) => String(r.modul ?? ""),
    },
    {
      key: "aksi",
      header: "Aksi",
      render: (r: Row) => r.aksi ?? "—",
      text: (r: Row) => String(r.aksi ?? ""),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addHakAkses({ ...v })).unwrap();
        toast("Hak Akses berhasil ditambahkan");
      } else {
        await dispatch(updateHakAkses({ id: modal.row.id_hak_akses, data: { ...v } })).unwrap();
        toast("Hak Akses berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteHakAkses(del.id_hak_akses)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Hak Akses" desc="Daftar izin akses seluruh modul sistem" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["lihat", "tambah", "ubah", "hapus", "setujui", "proses"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("hak_akses.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("hak_akses.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Hak Akses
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
              onEdit={can("hak_akses.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("hak_akses.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Hak Akses"
          table="hak_akses"
          pk="id_hak_akses"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete title="Hapus hak akses?" onClose={() => setDel(null)} onConfirm={remove} />
      )}
    </>
  );
}
