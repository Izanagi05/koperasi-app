import type { Row } from "@/types";
import type { ModalState } from "@/types/resource";
import type { FieldDef } from "@/lib/fields";
import { useState } from "react";
import { useTables, useLoad, useAppSelector } from "@/hooks/useApp";
import { Download } from "lucide-react";
import { exportColumns, waktu } from "@/lib/format";
import { fkPengguna, fkPeran, ref } from "@/lib/refs";
import Button from "@/components/ui/Button";
import Badge from "@/components/ui/Badge";
import PageHeader from "@/components/ui/PageHeader";
import SearchBox from "@/components/ui/SearchBox";
import RowActions from "@/components/ui/RowActions";
import DataTable, { type Column } from "@/components/ui/DataTable";
import FormModal from "@/components/ui/FormModal";
// ===== Config HANYA untuk modal dialog =====
const fields: FieldDef[] = [
  { name: "dibuat_pada", label: "Waktu", format: "datetime" },
  { name: "id_pengguna", label: "Pengguna", fk: fkPengguna },
  { name: "id_peran", label: "Peran", fk: fkPeran },
  { name: "aksi", label: "Aksi", format: "badge" },
  { name: "modul", label: "Modul" },
  { name: "nama_tabel", label: "Tabel" },
  { name: "id_data", label: "ID data" },
  { name: "deskripsi", label: "Deskripsi" },
  { name: "data_sebelumnya", label: "Data sebelumnya", format: "json", full: true },
  { name: "data_sesudahnya", label: "Data sesudahnya", format: "json", full: true },
  { name: "alamat_ip", label: "Alamat IP" },
  { name: "agen_pengguna", label: "Agen pengguna", full: true },
];
// ===== Halaman: ubah bebas di sini =====
export default function LogAuditPage() {
  const tables = useTables();
  const loading = useAppSelector((s) => s.log_audit.loadingAll);
  useLoad(["log_audit", "pengguna", "peran"]);
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("Semua");
  const [modal, setModal] = useState<ModalState | null>(null);
  const rows = tables.log_audit
    .filter((r: Row) => status === "Semua" || r.aksi === status)
    .filter((r: Row) =>
      [r.deskripsi, r.modul, ref.pengguna(r.id_pengguna), r.alamat_ip]
        .join(" ")
        .toLowerCase()
        .includes(search.toLowerCase()),
    )
    .slice()
    .reverse();
  const columns: Column[] = [
    {
      key: "dibuat_pada",
      header: "Waktu",
      render: (r: Row) => waktu(r.dibuat_pada),
      text: (r: Row) => waktu(r.dibuat_pada),
    },
    {
      key: "id_pengguna",
      header: "Pengguna",
      render: (r: Row) => ref.pengguna(r.id_pengguna),
      text: (r: Row) => ref.pengguna(r.id_pengguna),
    },
    {
      key: "id_peran",
      header: "Peran",
      render: (r: Row) => ref.peran(r.id_peran),
      text: (r: Row) => ref.peran(r.id_peran),
    },
    {
      key: "aksi",
      header: "Aksi",
      render: (r: Row) => (r.aksi ? <Badge>{r.aksi}</Badge> : "—"),
      text: (r: Row) => String(r.aksi ?? ""),
    },
    {
      key: "modul",
      header: "Modul",
      render: (r: Row) => r.modul ?? "—",
      text: (r: Row) => String(r.modul ?? ""),
    },
    {
      key: "deskripsi",
      header: "Deskripsi",
      render: (r: Row) => r.deskripsi ?? "—",
      text: (r: Row) => String(r.deskripsi ?? ""),
    },
    {
      key: "alamat_ip",
      header: "IP",
      render: (r: Row) => r.alamat_ip ?? "—",
      text: (r: Row) => String(r.alamat_ip ?? ""),
    },
  ];
  return (
    <>
      <PageHeader title="Log Audit" desc="Pantau setiap aktivitas dan perubahan data sistem" />
      <section className="rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center gap-3 p-4">
          <SearchBox value={search} onChange={setSearch} />
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            <option>Semua</option>
            {["Tambah", "Ubah", "Hapus"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          <div className="flex-1" />
          <Button
            variant="secondary"
            icon={Download}
            onClick={() => exportColumns("log_audit.csv", columns, rows)}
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
              onEdit={undefined}
              onDelete={undefined}
            />
          )}
        />
      </section>

      {modal && (
        <FormModal
          title="Log Audit"
          table="log_audit"
          pk="id_log_audit"
          fields={fields}
          mode={modal.mode}
          row={modal.row}
          onClose={() => setModal(null)}
          onSubmit={() => setModal(null)}
        />
      )}
    </>
  );
}
