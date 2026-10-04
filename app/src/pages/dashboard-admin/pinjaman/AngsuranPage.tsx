import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addAngsuranPinjaman,
  updateAngsuranPinjaman,
  deleteAngsuranPinjaman,
} from "@/services/angsuranPinjamanService";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah, tanggal, today } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkPeriode, ref } from "@/lib/refs";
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
    name: "id_periode_pinjaman",
    label: "Periode pinjaman",
    type: "select",
    fk: fkPeriode,
    required: true,
  },
  { name: "nomor_angsuran", label: "Nomor angsuran", type: "number", min: 1, required: true },
  {
    name: "tanggal_jatuh_tempo",
    label: "Jatuh tempo",
    type: "date",
    format: "date",
    required: true,
    default: today,
  },
  {
    name: "jumlah_pokok",
    label: "Jumlah pokok",
    type: "number",
    format: "rupiah",
    min: 0,
    required: true,
  },
  {
    name: "jumlah_bunga",
    label: "Jumlah bunga",
    type: "number",
    format: "rupiah",
    min: 0,
    default: 0,
  },
  {
    name: "total_tagihan",
    label: "Total tagihan",
    type: "number",
    format: "rupiah",
    readOnly: true,
  },
  {
    name: "jumlah_dibayar",
    label: "Jumlah dibayar",
    type: "number",
    format: "rupiah",
    min: 0,
    default: 0,
    readOnly: true,
  },
  { name: "sisa_tagihan", label: "Sisa tagihan", type: "number", format: "rupiah", readOnly: true },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Menunggu", "Sebagian", "Lunas", "Menunggak"],
    format: "badge",
    default: "Menunggu",
    required: true,
  },
  F_DIBUAT,
  F_DIPERBARUI,
];
const compute = (v: Row) => {
  const total = (Number(v.jumlah_pokok) || 0) + (Number(v.jumlah_bunga) || 0);
  return {
    total_tagihan: total,
    sisa_tagihan: Math.max(0, total - (Number(v.jumlah_dibayar) || 0)),
  };
};
// ===== Halaman: ubah bebas di sini =====
export default function AngsuranPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.angsuran_pinjaman.loadingAll);
  useLoad(["angsuran_pinjaman", "periode_pinjaman", "pinjaman"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.angsuran_pinjaman
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [ref.periode(r.id_periode_pinjaman)].join(" ").toLowerCase().includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "id_periode_pinjaman",
      header: "Periode",
      render: (r: Row) => ref.periode(r.id_periode_pinjaman),
      text: (r: Row) => ref.periode(r.id_periode_pinjaman),
    },
    {
      key: "nomor_angsuran",
      header: "Angsuran",
      render: (r: Row) => r.nomor_angsuran ?? "—",
      text: (r: Row) => String(r.nomor_angsuran ?? ""),
    },
    {
      key: "tanggal_jatuh_tempo",
      header: "Jatuh Tempo",
      render: (r: Row) => tanggal(r.tanggal_jatuh_tempo),
      text: (r: Row) => tanggal(r.tanggal_jatuh_tempo),
    },
    {
      key: "total_tagihan",
      header: "Total Tagihan",
      render: (r: Row) => rupiah(r.total_tagihan),
      text: (r: Row) => rupiah(r.total_tagihan),
    },
    {
      key: "jumlah_dibayar",
      header: "Dibayar",
      render: (r: Row) => rupiah(r.jumlah_dibayar),
      text: (r: Row) => rupiah(r.jumlah_dibayar),
    },
    {
      key: "sisa_tagihan",
      header: "Sisa",
      render: (r: Row) => rupiah(r.sisa_tagihan),
      text: (r: Row) => rupiah(r.sisa_tagihan),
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
        await dispatch(addAngsuranPinjaman({ ...v })).unwrap();
        toast("Angsuran Pinjaman berhasil ditambahkan");
      } else {
        await dispatch(
          updateAngsuranPinjaman({ id: modal.row.id_angsuran, data: { ...v } }),
        ).unwrap();
        toast("Angsuran Pinjaman berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteAngsuranPinjaman(del.id_angsuran)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Angsuran Pinjaman" desc="Jadwal dan status tagihan angsuran" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Menunggu", "Sebagian", "Lunas", "Menunggak"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("angsuran_pinjaman.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("angsuran.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Angsuran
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
              onEdit={can("angsuran.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("angsuran.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Angsuran Pinjaman"
          table="angsuran_pinjaman"
          pk="id_angsuran"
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
          title="Hapus angsuran pinjaman?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
