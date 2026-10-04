import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import {
  addTransaksiSimpanan,
  updateTransaksiSimpanan,
  deleteTransaksiSimpanan,
} from "@/services/transaksiSimpananService";
import { getTable } from "@/lib/refs";
import { Download, Plus } from "lucide-react";
import { exportColumns, rupiah, tanggal, today } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, METODE, fkAnggota, fkPengguna, fkSimpanan, ref } from "@/lib/refs";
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
  { name: "id_simpanan", label: "Simpanan", type: "select", fk: fkSimpanan, required: true },
  {
    name: "id_anggota",
    label: "Anggota",
    type: "select",
    fk: fkAnggota,
    required: true,
    readOnly: true,
    hint: "Terisi otomatis dari simpanan",
  },
  { name: "nominal", label: "Nominal", type: "number", format: "rupiah", min: 1, required: true },
  {
    name: "tanggal_pembayaran",
    label: "Tanggal pembayaran",
    type: "date",
    format: "date",
    default: today,
    required: true,
  },
  {
    name: "metode_pembayaran",
    label: "Metode pembayaran",
    type: "select",
    options: METODE,
    required: true,
    default: "Tunai",
  },
  { name: "periode", label: "Periode", placeholder: "Mis. Juni 2025", hint: "Bebas diisi" },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Selesai", "Menunggu", "Dibatalkan"],
    format: "badge",
    default: "Selesai",
    required: true,
  },
  { name: "dicatat_oleh", label: "Dicatat oleh", type: "select", fk: fkPengguna, hideInForm: true },
  { name: "catatan", label: "Catatan", type: "textarea" },
  F_DIBUAT,
  F_DIPERBARUI,
];
const compute = (v: Row) => {
  const s = getTable("simpanan").find((x: Row) => String(x.id_simpanan) === String(v.id_simpanan));
  return s ? { id_anggota: s.id_anggota } : {};
};
// ===== Halaman: ubah bebas di sini =====
export default function TransaksiSimpananPage() {
  const tables = useTables();
  const user = useAuthUser();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.transaksi_simpanan.loadingAll);
  useLoad(["transaksi_simpanan", "anggota", "pengguna", "simpanan"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.transaksi_simpanan
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [ref.anggota(r.id_anggota), r.periode, r.metode_pembayaran]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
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
      key: "nominal",
      header: "Nominal",
      render: (r: Row) => rupiah(r.nominal),
      text: (r: Row) => rupiah(r.nominal),
    },
    {
      key: "tanggal_pembayaran",
      header: "Tanggal",
      render: (r: Row) => tanggal(r.tanggal_pembayaran),
      text: (r: Row) => tanggal(r.tanggal_pembayaran),
    },
    {
      key: "metode_pembayaran",
      header: "Metode",
      render: (r: Row) => r.metode_pembayaran ?? "—",
      text: (r: Row) => String(r.metode_pembayaran ?? ""),
    },
    {
      key: "periode",
      header: "Periode",
      render: (r: Row) => r.periode ?? "—",
      text: (r: Row) => String(r.periode ?? ""),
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
        await dispatch(addTransaksiSimpanan({ ...v, dicatat_oleh: user.id_pengguna })).unwrap();
        toast("Transaksi Simpanan berhasil ditambahkan");
      } else {
        await dispatch(
          updateTransaksiSimpanan({ id: modal.row.id_transaksi_simpanan, data: { ...v } }),
        ).unwrap();
        toast("Transaksi Simpanan berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteTransaksiSimpanan(del.id_transaksi_simpanan)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Transaksi Simpanan" desc="Catat dan pantau seluruh transaksi simpanan" />
      <div className="mb-4 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-800">
        <b>Aturan tagihan menunggu konfirmasi mitra.</b> Nominal dan periode dibuat fleksibel (tanpa
        patokan tetap).
      </div>
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Selesai", "Menunggu", "Dibatalkan"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("transaksi_simpanan.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("transaksi_simpanan.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Catat Transaksi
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
                can("transaksi_simpanan.ubah")
                  ? () => setModal({ mode: "edit", row: r })
                  : undefined
              }
              onDelete={can("transaksi_simpanan.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Transaksi Simpanan"
          table="transaksi_simpanan"
          pk="id_transaksi_simpanan"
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
          title="Hapus transaksi simpanan?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
