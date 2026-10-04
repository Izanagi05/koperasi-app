import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useAuthUser, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { addPinjaman, updatePinjaman, deletePinjaman } from "@/services/pinjamanService";
import { getTable } from "@/lib/refs";
import { Download, Plus } from "lucide-react";
import { exportColumns, now, rupiah, tanggal, today } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkAnggota, fkPengguna, nextNumber, ref } from "@/lib/refs";
import Button from "@/components/ui/Button";
import Badge from "@/components/ui/Badge";
import PageHeader from "@/components/ui/PageHeader";
import SearchBox from "@/components/ui/SearchBox";
import RowActions from "@/components/ui/RowActions";
import DataTable, { type Column } from "@/components/ui/DataTable";
import FormModal from "@/components/ui/FormModal";
import ConfirmDelete from "@/components/ui/ConfirmDelete";
const biayaDefault = () =>
  Number(
    getTable("pengaturan_sistem").find((p: Row) => p.kunci_pengaturan === "pinjaman.biaya_administrasi")
      ?.nilai_pengaturan ?? 0,
  );
// ===== Config HANYA untuk modal dialog =====
const fields: FieldDef[] = [
  {
    name: "nomor_pengajuan",
    label: "Nomor pengajuan",
    required: true,
    unique: true,
    default: () => nextNumber("PJM", "pinjaman", "nomor_pengajuan"),
  },
  { name: "id_anggota", label: "Anggota", type: "select", fk: fkAnggota, required: true },
  {
    name: "jumlah_pokok",
    label: "Jumlah pokok",
    type: "number",
    format: "rupiah",
    min: 1,
    required: true,
  },
  {
    name: "tenor_bulan",
    label: "Tenor (bulan)",
    type: "number",
    min: 1,
    hint: "Opsional — belum ada patokan, menunggu konfirmasi mitra",
  },
  { name: "tujuan", label: "Tujuan", type: "textarea", required: true },
  {
    name: "biaya_administrasi",
    label: "Biaya administrasi",
    type: "number",
    format: "rupiah",
    min: 0,
    default: biayaDefault,
  },
  {
    name: "total_kewajiban",
    label: "Total kewajiban",
    type: "number",
    format: "rupiah",
    readOnly: true,
  },
  {
    name: "sisa_pinjaman",
    label: "Sisa pinjaman",
    type: "number",
    format: "rupiah",
    readOnly: true,
  },
  {
    name: "tanggal_pengajuan",
    label: "Tanggal pengajuan",
    type: "date",
    format: "date",
    default: today,
    required: true,
  },
  {
    name: "status",
    label: "Status",
    type: "select",
    options: ["Diproses", "Ditunda", "Disetujui", "Ditolak", "Dicairkan", "Lunas"],
    format: "badge",
    default: "Diproses",
    required: true,
  },
  { name: "diubah_oleh", label: "Diubah oleh", type: "select", fk: fkPengguna, hideInForm: true },
  {
    name: "diajukan_pada",
    label: "Diajukan pada",
    format: "datetime",
    default: now,
    hideInForm: true,
  },
  { name: "disetujui_pada", label: "Disetujui pada", format: "datetime", hideInForm: true },
  { name: "dicairkan_pada", label: "Dicairkan pada", format: "datetime", hideInForm: true },
  { name: "dilunasi_pada", label: "Dilunasi pada", format: "datetime", hideInForm: true },
  F_DIBUAT,
  F_DIPERBARUI,
];
const compute = (v: Row, isNew: boolean) => {
  const total = (Number(v.jumlah_pokok) || 0) + (Number(v.biaya_administrasi) || 0);
  return { total_kewajiban: total, ...(isNew ? { sisa_pinjaman: total } : {}) };
};
// ===== Halaman: ubah bebas di sini =====
export default function PengajuanPage() {
  const tables = useTables();
  const user = useAuthUser();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.pinjaman.loadingAll);
  useLoad(["pinjaman", "anggota", "pengguna", "pengaturan_sistem"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.pinjaman
    .filter((r: Row) => status === "Semua" || r.status === status)
    .filter((r: Row) =>
      [r.nomor_pengajuan, ref.anggota(r.id_anggota), r.tujuan]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "nomor_pengajuan",
      header: "No. Pengajuan",
      render: (r: Row) => r.nomor_pengajuan ?? "—",
      text: (r: Row) => String(r.nomor_pengajuan ?? ""),
    },
    {
      key: "id_anggota",
      header: "Anggota",
      render: (r: Row) => ref.anggota(r.id_anggota),
      text: (r: Row) => ref.anggota(r.id_anggota),
    },
    {
      key: "jumlah_pokok",
      header: "Jumlah Pokok",
      render: (r: Row) => rupiah(r.jumlah_pokok),
      text: (r: Row) => rupiah(r.jumlah_pokok),
    },
    {
      key: "tujuan",
      header: "Tujuan",
      render: (r: Row) => r.tujuan ?? "—",
      text: (r: Row) => String(r.tujuan ?? ""),
    },
    {
      key: "tanggal_pengajuan",
      header: "Tanggal",
      render: (r: Row) => tanggal(r.tanggal_pengajuan),
      text: (r: Row) => tanggal(r.tanggal_pengajuan),
    },
    {
      key: "sisa_pinjaman",
      header: "Sisa",
      render: (r: Row) => rupiah(r.sisa_pinjaman),
      text: (r: Row) => rupiah(r.sisa_pinjaman),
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
        await dispatch(
          addPinjaman({
            ...v,
            diubah_oleh: user.id_pengguna,
            diajukan_pada: new Date().toISOString(),
          }),
        ).unwrap();
        toast("Pengajuan Pinjaman berhasil ditambahkan");
      } else {
        await dispatch(
          updatePinjaman({
            id: modal.row.id_pinjaman,
            data: { ...v, diubah_oleh: user.id_pengguna },
          }),
        ).unwrap();
        toast("Pengajuan Pinjaman berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deletePinjaman(del.id_pinjaman)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Pengajuan Pinjaman" desc="Kelola seluruh pengajuan pinjaman anggota" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Diproses", "Ditunda", "Disetujui", "Ditolak", "Dicairkan", "Lunas"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("pinjaman.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("pinjaman.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Ajukan Pinjaman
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
              onEdit={can("pinjaman.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("pinjaman.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Pengajuan Pinjaman"
          table="pinjaman"
          pk="id_pinjaman"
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
          title="Hapus pengajuan pinjaman?"
          onClose={() => setDel(null)}
          onConfirm={remove}
        />
      )}
    </>
  );
}
