import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addTransaksiKeuangan,
  updateTransaksiKeuangan,
  deleteTransaksiKeuangan,
} from "@/services/transaksiKeuanganService";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah, tanggal, today } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkJenis, fkPengguna, ref } from "@/lib/refs";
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
    name: "id_jenis_transaksi",
    label: "Jenis transaksi",
    type: "select",
    fk: fkJenis,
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
  { name: "deskripsi", label: "Deskripsi", type: "textarea" },
  { name: "jenis_referensi", label: "Jenis referensi", placeholder: "mis. pencairan_pinjaman" },
  { name: "id_referensi", label: "ID referensi", type: "number" },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Selesai", "Draf", "Dibatalkan"],
    format: "badge",
    default: "Selesai",
    required: true,
  },
  { name: "dicatat_oleh", label: "Dicatat oleh", type: "select", fk: fkPengguna, hideInForm: true },
  F_DIBUAT,
  F_DIPERBARUI,
];
// ===== Halaman: ubah bebas di sini =====
export default function TransaksiKeuanganPage() {
  const tables = useTables();
  const user = useAuthUser();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.transaksi_keuangan.loadingAll);
  useLoad(["transaksi_keuangan", "jenis_transaksi_keuangan", "pengguna"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.transaksi_keuangan
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [ref.jenis(r.id_jenis_transaksi), r.deskripsi]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "id_jenis_transaksi",
      header: "Jenis",
      render: (r: Row) => ref.jenis(r.id_jenis_transaksi),
      text: (r: Row) => ref.jenis(r.id_jenis_transaksi),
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
      key: "deskripsi",
      header: "Deskripsi",
      render: (r: Row) => r.deskripsi ?? "—",
      text: (r: Row) => String(r.deskripsi ?? ""),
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
        await dispatch(addTransaksiKeuangan({ ...v, dicatat_oleh: user.id_pengguna })).unwrap();
        toast("Transaksi Keuangan berhasil ditambahkan");
      } else {
        await dispatch(
          updateTransaksiKeuangan({ id: modal.row.id_transaksi_keuangan, data: { ...v } }),
        ).unwrap();
        toast("Transaksi Keuangan berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteTransaksiKeuangan(del.id_transaksi_keuangan)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Transaksi Keuangan" desc="Pusat pencatatan arus transaksi koperasi" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Selesai", "Draf", "Dibatalkan"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("transaksi_keuangan.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("keuangan.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Transaksi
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
              onEdit={can("keuangan.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("keuangan.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Transaksi Keuangan"
          table="transaksi_keuangan"
          pk="id_transaksi_keuangan"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete
          title="Hapus transaksi keuangan?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
