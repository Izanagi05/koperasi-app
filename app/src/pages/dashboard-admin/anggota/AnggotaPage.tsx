import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import { errMsg } from "@/services/api";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useCan, useToast, useLoad, useAppDispatch, useAppSelector } from "@/hooks/useApp";
import { addAnggota, updateAnggota, deleteAnggota } from "@/services/anggotaService";
import { Download, Plus } from "lucide-react";
import { exportColumns, today } from "@/lib/format";
import { F_DIBUAT, F_DIPERBARUI, fkPengguna, nextNumber } from "@/lib/refs";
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
    name: "nomor_anggota",
    label: "Nomor anggota",
    required: true,
    unique: true,
    default: () => nextNumber("AGT", "anggota", "nomor_anggota"),
    section: "Keanggotaan",
  },
  {
    name: "status_keanggotaan",
    label: "Status keanggotaan",
    type: "select",
    options: ["Aktif", "Nonaktif", "Menunggu"],
    format: "badge",
    required: true,
    default: "Aktif",
  },
  {
    name: "diaktifkan_pada",
    label: "Diaktifkan pada",
    type: "date",
    format: "date",
    default: today,
  },
  {
    name: "id_pengguna",
    label: "Tautkan akun pengguna",
    type: "select",
    fk: fkPengguna,
    hint: "Opsional",
  },
  {
    name: "nama_lengkap",
    label: "Nama lengkap",
    required: true,
    maxLength: 100,
    section: "Data Pribadi",
  },
  {
    name: "nik",
    label: "NIK",
    required: true,
    unique: true,
    exactLength: 16,
    digitsOnly: true,
    placeholder: "16 digit",
  },
  { name: "tempat_lahir", label: "Tempat lahir" },
  { name: "tanggal_lahir", label: "Tanggal lahir", type: "date", format: "date" },
  {
    name: "jenis_kelamin",
    label: "Jenis kelamin",
    type: "select",
    options: ["Laki-laki", "Perempuan"],
  },
  { name: "nomor_telepon", label: "Nomor telepon", type: "tel", digitsOnly: true, maxLength: 15 },
  { name: "email", label: "Email", type: "email" },
  { name: "alamat", label: "Alamat", type: "textarea" },
  { name: "pekerjaan", label: "Pekerjaan", section: "Data Pekerjaan" },
  { name: "nama_perusahaan", label: "Nama perusahaan" },
  { name: "jabatan", label: "Jabatan" },
  { name: "alamat_pekerjaan", label: "Alamat pekerjaan" },
  F_DIBUAT,
  F_DIPERBARUI,
];
// ===== Halaman: ubah bebas di sini =====
export default function AnggotaPage() {
  const tables = useTables();
  const can = useCan();
  const toast = useToast();
  const dispatch = useAppDispatch();
  const loading = useAppSelector((s) => s.anggota.loadingAll);
  useLoad(["anggota", "pengguna"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const [del, setDel] = useState<Row | null>(null);
  const rows = tables.anggota
    .filter((r: Row) => status === "Semua" || r.status_keanggotaan === status)
    .filter((r: Row) =>
      [r.nomor_anggota, r.nama_lengkap, r.nik, r.nomor_telepon, r.pekerjaan]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "nomor_anggota",
      header: "No. Anggota",
      render: (r: Row) => r.nomor_anggota ?? "—",
      text: (r: Row) => String(r.nomor_anggota ?? ""),
    },
    {
      key: "nama_lengkap",
      header: "Nama Lengkap",
      render: (r: Row) => r.nama_lengkap ?? "—",
      text: (r: Row) => String(r.nama_lengkap ?? ""),
    },
    { key: "nik", header: "NIK", render: (r: Row) => r.nik ?? "—", text: (r: Row) => String(r.nik ?? "") },
    {
      key: "nomor_telepon",
      header: "No. Telepon",
      render: (r: Row) => r.nomor_telepon ?? "—",
      text: (r: Row) => String(r.nomor_telepon ?? ""),
    },
    {
      key: "pekerjaan",
      header: "Pekerjaan",
      render: (r: Row) => r.pekerjaan ?? "—",
      text: (r: Row) => String(r.pekerjaan ?? ""),
    },
    {
      key: "status_keanggotaan",
      header: "Status",
      render: (r: Row) => (r.status_keanggotaan ? <Badge>{r.status_keanggotaan}</Badge> : "—"),
      text: (r: Row) => String(r.status_keanggotaan ?? ""),
    },
  ];
  const save = async (v: Row) => {
    if (!modal) return;
    try {
      if (modal.mode === "new") {
        await dispatch(addAnggota({ ...v })).unwrap();
        toast("Anggota berhasil ditambahkan");
      } else {
        await dispatch(updateAnggota({ id: modal.row.id_anggota, data: { ...v } })).unwrap();
        toast("Anggota berhasil diperbarui");
      }
      setModal(null);
    } catch (err) {
      toast(errMsg(err), true);
    }
  };
  const remove = async () => {
    if (!del) return;
    try {
      await dispatch(deleteAnggota(del.id_anggota)).unwrap();
      setDel(null);
      toast("Data berhasil dihapus");
    } catch (err) {
      toast(errMsg(err), true);
      setDel(null);
    }
  };
  return (
    <>
      <PageHeader title="Anggota" desc="Kelola data dan status keanggotaan koperasi" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Aktif", "Nonaktif", "Menunggu"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("anggota.csv", columns, rows)}
          >
            Ekspor CSV
          </Button>
          {can("anggota.tambah") && (
            <Button icon={Plus} onClick={() => setModal({ mode: "new" })}>
              Tambah Anggota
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
              onEdit={can("anggota.ubah") ? () => setModal({ mode: "edit", row: r }) : undefined}
              onDelete={can("anggota.hapus") ? () => setDel(r) : undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Anggota"
          table="anggota"
          pk="id_anggota"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={save}
        />
      )}
      {del && (
        <ConfirmDelete title="Hapus anggota?" onClose={() => setDel(null)} onConfirm={remove} />
      )}
    </>
  );
}
