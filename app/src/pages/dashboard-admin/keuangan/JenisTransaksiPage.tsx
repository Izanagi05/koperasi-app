import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addJenisTransaksi,
  updateJenisTransaksi,
  deleteJenisTransaksi,
} from "@/services/jenisTransaksiService";
import { Download, Plus } from "lucide-react";
import { exportColumns } from "@/lib/format";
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
  { name: "kode", label: "Kode", required: true, unique: true, maxLength: 30 },
  { name: "nama", label: "Nama", required: true },
  {
    name: "arah_transaksi",
    label: "Arah transaksi",
    type: "select",
    options: ["Masuk", "Keluar"],
    format: "badge",
    required: true,
  },
  {
    name: "mempengaruhi_kas",
    label: "Mempengaruhi kas",
    type: "checkbox",
    format: "bool",
    default: true,
  },
  { name: "deskripsi", label: "Deskripsi", type: "textarea" },
];
// ===== Halaman: ubah bebas di sini =====
export default function JenisTransaksiPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.jenis_transaksi_keuangan.loadingAll);
  useLoad(["jenis_transaksi_keuangan"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.jenis_transaksi_keuangan
    .filter((r: Row) => status === "Semua" || r.arah_transaksi === status)
    .filter((r: Row) =>
      [r.kode, r.nama, r.deskripsi].join(" ").toLowerCase().includes(search.toLowerCase()),
    )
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
      key: "arah_transaksi",
      header: "Arah",
      render: (r: Row) => (r.arah_transaksi ? <Badge>{r.arah_transaksi}</Badge> : "—"),
      text: (r: Row) => String(r.arah_transaksi ?? ""),
    },
    {
      key: "mempengaruhi_kas",
      header: "Mempengaruhi Kas",
      render: (r: Row) => <Badge>{r.mempengaruhi_kas ? "Ya" : "Tidak"}</Badge>,
      text: (r: Row) => (r.mempengaruhi_kas ? "Ya" : "Tidak"),
    },
    {
      key: "deskripsi",
      header: "Deskripsi",
      render: (r: Row) => r.deskripsi ?? "—",
      text: (r: Row) => String(r.deskripsi ?? ""),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addJenisTransaksi({ ...v })).unwrap();
        toast("Jenis Transaksi berhasil ditambahkan");
      } else {
        await dispatch(
          updateJenisTransaksi({ id: modal.row.id_jenis_transaksi, data: { ...v } }),
        ).unwrap();
        toast("Jenis Transaksi berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteJenisTransaksi(del.id_jenis_transaksi)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Jenis Transaksi" desc="Kelola klasifikasi transaksi keuangan" />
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
            onClick={() => exportColumns("jenis_transaksi_keuangan.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("jenis_transaksi.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Jenis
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
              onEdit={
                can("jenis_transaksi.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined
              }
              onDelete={can("jenis_transaksi.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Jenis Transaksi"
          table="jenis_transaksi_keuangan"
          pk="id_jenis_transaksi"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete
          title="Hapus jenis transaksi?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
