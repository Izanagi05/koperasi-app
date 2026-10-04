import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { updatePengaturanSistem } from "@/services/pengaturanSistemService";
import { Download } from "lucide-react";
import { exportColumns, waktu } from "@/lib/format";
import { fkPengguna, ref } from "@/lib/refs";
import Button from "@/components/ui/Button";
import PageHeader from "@/components/ui/PageHeader";
import SearchBox from "@/components/ui/SearchBox";
import RowActions from "@/components/ui/RowActions";
import DataTable, { type Column } from "@/components/ui/DataTable";
import FormModal from "@/components/ui/FormModal";
// ===== Config HANYA untuk modal dialog =====
const fields: FieldDef[] = [
  { name: "kunci_pengaturan", label: "Kunci", readOnly: true },
  { name: "nilai_pengaturan", label: "Nilai", required: true },
  {
    name: "tipe_nilai",
    label: "Tipe nilai",
    type: "select",
    options: ["teks", "angka", "boolean"],
    readOnly: true,
  },
  { name: "deskripsi", label: "Deskripsi", type: "textarea", readOnly: true },
  { name: "diperbarui_oleh", label: "Diperbarui oleh", fk: fkPengguna, hideInForm: true },
  { name: "diperbarui_pada", label: "Diperbarui pada", format: "datetime", hideInForm: true },
];
// ===== Halaman: ubah bebas di sini =====
export default function PengaturanPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.pengaturan_sistem.loadingAll);
  useLoad(["pengaturan_sistem", "pengguna"]);
  const [search, setSearch] = useState("");
  const [modal, setModal] = useState<ModalState | null>(null);
  const rows = tables.pengaturan_sistem
    .filter((r: Row) =>
      [r.kunci_pengaturan, r.nilai_pengaturan, r.deskripsi]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "kunci_pengaturan",
      header: "Kunci",
      render: (r: Row) => r.kunci_pengaturan ?? "—",
      text: (r: Row) => String(r.kunci_pengaturan ?? ""),
    },
    {
      key: "nilai_pengaturan",
      header: "Nilai",
      render: (r: Row) => r.nilai_pengaturan ?? "—",
      text: (r: Row) => String(r.nilai_pengaturan ?? ""),
    },
    {
      key: "tipe_nilai",
      header: "Tipe",
      render: (r: Row) => r.tipe_nilai ?? "—",
      text: (r: Row) => String(r.tipe_nilai ?? ""),
    },
    {
      key: "deskripsi",
      header: "Deskripsi",
      render: (r: Row) => r.deskripsi ?? "—",
      text: (r: Row) => String(r.deskripsi ?? ""),
    },
    {
      key: "diperbarui_oleh",
      header: "Diperbarui oleh",
      render: (r: Row) => ref.pengguna(r.diperbarui_oleh),
      text: (r: Row) => ref.pengguna(r.diperbarui_oleh),
    },
    {
      key: "diperbarui_pada",
      header: "Waktu",
      render: (r: Row) => waktu(r.diperbarui_pada),
      text: (r: Row) => waktu(r.diperbarui_pada),
    },
  ];
  const save = async (v: Row) => {
    if (!modal?.row) return;
    try {
      await dispatch(updatePengaturanSistem({ id: modal.row.id_pengaturan, data: v })).unwrap();
      toast("Pengaturan Sistem berhasil diperbarui");
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  return (
    <>
      <PageHeader title="Pengaturan Sistem" desc="Konfigurasi umum aplikasi koperasi" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("pengaturan_sistem.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
        </div>
        <DataTable
          loading={loading}
          columns={columns}
          rows={rows}
          actions={(r: Row) => (
            <RowActions
              onView={() => setModal({ mode: "view", row: r })}
              onEdit={can("pengaturan.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Pengaturan Sistem"
          table="pengaturan_sistem"
          pk="id_pengaturan"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
    </>
  );
}
