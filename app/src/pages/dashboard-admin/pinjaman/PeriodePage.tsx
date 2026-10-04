import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addPeriodePinjaman,
  updatePeriodePinjaman,
  deletePeriodePinjaman,
} from "@/services/periodePinjamanService";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah, tanggal, today } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkPinjaman, ref } from "@/lib/refs";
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
  { name: "id_pinjaman", label: "Pinjaman", type: "select", fk: fkPinjaman, required: true },
  {
    name: "nomor_periode",
    label: "Nomor periode",
    type: "number",
    min: 1,
    required: true,
    default: 1,
  },
  {
    name: "tanggal_mulai",
    label: "Tanggal mulai",
    type: "date",
    format: "date",
    required: true,
    default: today,
  },
  {
    name: "tanggal_selesai",
    label: "Tanggal selesai",
    type: "date",
    format: "date",
    required: true,
  },
  {
    name: "saldo_awal",
    label: "Saldo awal",
    type: "number",
    format: "rupiah",
    min: 0,
    required: true,
  },
  {
    name: "biaya_administrasi",
    label: "Biaya administrasi",
    type: "number",
    format: "rupiah",
    min: 0,
    default: 0,
  },
  { name: "saldo_akhir", label: "Saldo akhir", type: "number", format: "rupiah", min: 0 },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Draf", "Berjalan", "Selesai"],
    format: "badge",
    default: "Berjalan",
    required: true,
  },
  F_DIBUAT,
  F_DIPERBARUI,
];
// ===== Halaman: ubah bebas di sini =====
export default function PeriodePage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.periode_pinjaman.loadingAll);
  useLoad(["periode_pinjaman", "pinjaman"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.periode_pinjaman
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [ref.pinjaman(r.id_pinjaman)].join(" ").toLowerCase().includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "id_pinjaman",
      header: "Pinjaman",
      render: (r: Row) => ref.pinjaman(r.id_pinjaman),
      text: (r: Row) => ref.pinjaman(r.id_pinjaman),
    },
    {
      key: "nomor_periode",
      header: "Periode",
      render: (r: Row) => r.nomor_periode ?? "—",
      text: (r: Row) => String(r.nomor_periode ?? ""),
    },
    {
      key: "tanggal_mulai",
      header: "Mulai",
      render: (r: Row) => tanggal(r.tanggal_mulai),
      text: (r: Row) => tanggal(r.tanggal_mulai),
    },
    {
      key: "tanggal_selesai",
      header: "Selesai",
      render: (r: Row) => tanggal(r.tanggal_selesai),
      text: (r: Row) => tanggal(r.tanggal_selesai),
    },
    {
      key: "saldo_awal",
      header: "Saldo Awal",
      render: (r: Row) => rupiah(r.saldo_awal),
      text: (r: Row) => rupiah(r.saldo_awal),
    },
    {
      key: "saldo_akhir",
      header: "Saldo Akhir",
      render: (r: Row) => rupiah(r.saldo_akhir),
      text: (r: Row) => rupiah(r.saldo_akhir),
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
        await dispatch(addPeriodePinjaman({ ...v })).unwrap();
        toast("Periode Pinjaman berhasil ditambahkan");
      } else {
        await dispatch(
          updatePeriodePinjaman({ id: modal.row.id_periode_pinjaman, data: { ...v } }),
        ).unwrap();
        toast("Periode Pinjaman berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deletePeriodePinjaman(del.id_periode_pinjaman)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Periode Pinjaman" desc="Periode berjalan setiap pinjaman" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Draf", "Berjalan", "Selesai"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("periode_pinjaman.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("periode_pinjaman.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Periode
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
                can("periode_pinjaman.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined
              }
              onDelete={can("periode_pinjaman.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Periode Pinjaman"
          table="periode_pinjaman"
          pk="id_periode_pinjaman"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete
          title="Hapus periode pinjaman?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
