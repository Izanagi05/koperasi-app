import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { addPengguna, updatePengguna, deletePengguna } from "@/services/penggunaService";
import { Download, Plus } from "lucide-react";
import { exportColumns, waktu } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkPeran, ref } from "@/lib/refs";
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
  { name: "nama_pengguna", label: "Nama pengguna", required: true, unique: true, maxLength: 50 },
  { name: "email", label: "Email", type: "email", required: true, unique: true },
  {
    name: "kata_sandi",
    label: "Kata sandi",
    type: "password",
    required: true,
    hint: "Kosongkan saat ubah jika tidak diganti. Simpan sebagai hash di backend.",
  },
  { name: "id_peran", label: "Peran", type: "select", fk: fkPeran, required: true },
  { name: "status_aktif", label: "Akun aktif", type: "checkbox", format: "bool", default: true },
  { name: "terakhir_login_pada", label: "Terakhir login", format: "datetime", hideInForm: true },
  F_DIBUAT,
  F_DIPERBARUI,
];
// ===== Halaman: ubah bebas di sini =====
export default function PenggunaPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.pengguna.loadingAll);
  useLoad(["pengguna", "peran"]);
  const [search, setSearch] = useState("");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.pengguna
    .filter((r: Row) =>
      [r.nama_pengguna, r.email, ref.peran(r.id_peran)]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "nama_pengguna",
      header: "Nama Pengguna",
      render: (r: Row) => r.nama_pengguna ?? "—",
      text: (r: Row) => String(r.nama_pengguna ?? ""),
    },
    {
      key: "email",
      header: "Email",
      render: (r: Row) => r.email ?? "—",
      text: (r: Row) => String(r.email ?? ""),
    },
    {
      key: "id_peran",
      header: "Peran",
      render: (r: Row) => ref.peran(r.id_peran),
      text: (r: Row) => ref.peran(r.id_peran),
    },
    {
      key: "status_aktif",
      header: "Status",
      render: (r: Row) => <Badge>{r.status_aktif ? "Aktif" : "Nonaktif"}</Badge>,
      text: (r: Row) => (r.status_aktif ? "Aktif" : "Nonaktif"),
    },
    {
      key: "terakhir_login_pada",
      header: "Terakhir Login",
      render: (r: Row) => waktu(r.terakhir_login_pada),
      text: (r: Row) => waktu(r.terakhir_login_pada),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addPengguna({ ...v })).unwrap();
        toast("Pengguna berhasil ditambahkan");
      } else {
        await dispatch(updatePengguna({ id: modal.row.id_pengguna, data: { ...v } })).unwrap();
        toast("Pengguna berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deletePengguna(del.id_pengguna)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Pengguna" desc="Kelola akun pengguna dan akses sistem" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("pengguna.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("pengguna.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Pengguna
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
              onEdit={can("pengguna.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("pengguna.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Pengguna"
          table="pengguna"
          pk="id_pengguna"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete title="Hapus pengguna?" onClose={() => setDel(null)} onConfirm={remove} />
      )}
    </>
  );
}
