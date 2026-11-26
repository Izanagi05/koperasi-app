import type { Anggota } from "@/types";
import { KeyRound } from "lucide-react";

import { Badge } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";

import {
  BaseTable,
  type BaseTableColumn,
  type BaseTableFilter,
} from "@/components/ui/BaseTable";

import {
  IconPenggunaCheck,
  IconAnggota,
  IconShield,
} from "@/components/ui/Icons";
import PenggunaView from "@/components/users/UsersView";

/* =========================================================
   TYPES
========================================================= */

interface SavingsSummary {
  pokok: number;
  wajib: number;
  total: number;
}

export type KeanggotaanMainTab = "calon" | "aktif" | "akun";

interface MemberManagementTablesProps {
  activeTab: KeanggotaanMainTab;
  onActiveTabChange: (tab: KeanggotaanMainTab) => void;

  calonList: Anggota[];
  activeList: Anggota[];

  getCurrentStatus: (anggota: Anggota) => string;

  getStatusLabel: (status: string) => string;

  getStatusVariant: (
    status: string,
  ) => "success" | "warning" | "info";

  getSavingsSummary: (
    anggotaId: string,
  ) => SavingsSummary;

  canManageMembers: boolean;

  onOpenAnggota: (anggotaId: string) => void;
  onManageAccount?: (anggota: Anggota) => void;
  onDeleteAnggota?: (anggota: Anggota) => void;
  onOpenActionModal: () => void;
  onRefresh?: () => void | Promise<void>;
  loading?: boolean;
}

/* =========================================================
   CONSTANTS
========================================================= */

const CALON_STATUS_FILTERS = [
  {
    value: "menunggu_verifikasi",
    label: "Verifikasi",
  },
  {
    value: "menunggu_revisi",
    label: "Revisi",
  },
  {
    value: "menunggu_sp",
    label: "Simpanan Pokok",
  },
];

/* =========================================================
   HELPERS
========================================================= */

const formatRupiah = (value: number) =>
  `Rp${Number(value || 0).toLocaleString("id-ID")}`;

const formatDate = (value?: string | null) => {
  if (!value) return "-";

  const date = new Date(value);

  if (Number.isNaN(date.getTime())) {
    return value;
  }

  return date.toLocaleDateString("id-ID", {
    day: "numeric",
    month: "short",
    year: "numeric",
  });
};

function getLinkedUser(anggota: Anggota): {
  id?: number | string;
  email?: string;
  status?: string;
  roleName?: string;
} | null {
  const raw = anggota as any;
  const user = raw.pengguna || raw.user;
  if (!user && !raw.email) return null;
  return {
    id: user?.id ?? raw.id_pengguna ?? raw.userId,
    email: user?.email ?? raw.email,
    status: user?.status ?? "aktif",
    roleName: user?.peran?.nama ?? user?.role ?? (raw.status_keanggotaan === "aktif" ? "anggota" : "calon_anggota"),
  };
}

/* =========================================================
   COMPONENT
========================================================= */

export default function MemberManagementTables({
  activeTab,
  onActiveTabChange,

  calonList,
  activeList,

  getCurrentStatus,
  getStatusLabel,
  getStatusVariant,

  getSavingsSummary,

  canManageMembers,

  onOpenAnggota,
  onManageAccount,
  onDeleteAnggota,
  onOpenActionModal,
  onRefresh,
  loading = false,
}: MemberManagementTablesProps) {
  /* =======================================================
     CALON MEMBER FILTERS
  ======================================================= */

  const calonFilters: BaseTableFilter[] = [
    {
      value: "ALL",
      label: "Semua",
      count: calonList.length,
      all: true,
    },

    ...CALON_STATUS_FILTERS.map((filter) => ({
      ...filter,
      count: calonList.filter(
        (anggota) =>
          getCurrentStatus(anggota) === filter.value,
      ).length,
    })),
  ];

  /* =======================================================
     CALON MEMBER COLUMNS
  ======================================================= */

  const calonColumns: BaseTableColumn<Anggota>[] = [
    {
      key: "nomor_anggota",
      header: "No. Registrasi",
      className:
        "font-mono text-xs text-[#075D20] font-bold whitespace-nowrap",
      render: (anggota) =>
        anggota.nomor_anggota || "-",
    },

    {
      key: "nama_lengkap",
      header: "Nama Calon",
      className: "min-w-[180px]",
      render: (anggota) => (
        <div>
          <div className="font-bold text-[#17211C] whitespace-nowrap">
            {anggota.nama_lengkap}
          </div>

          <div className="text-xs text-[#7A857F] mt-0.5">
            {anggota.pekerjaan || "-"}
            {anggota.jenis_kelamin
              ? ` • ${anggota.jenis_kelamin}`
              : ""}
          </div>
        </div>
      ),
    },

    {
      key: "nik",
      header: "NIK & KTP",
      className:
        "font-mono text-xs text-[#526158] whitespace-nowrap",
      render: (anggota) => (
        <div>
          <div>{anggota.nik || "-"}</div>

          {anggota.foto_ktp ? (
            <span className="text-[11px] text-[#075D20] font-bold mt-1 block">
              Dokumen tersedia
            </span>
          ) : (
            <span className="text-[10px] text-[#7A857F] mt-1 block">
              KTP fisik
            </span>
          )}
        </div>
      ),
    },

    {
      key: "akun",
      header: "Akun Login",
      className: "min-w-[170px]",
      render: (anggota) => {
        const acc = getLinkedUser(anggota);
        if (!acc?.email) {
          return <span className="text-xs text-[#7A857F]">Belum ada akun</span>;
        }
        const isAktif = String(acc.status || "aktif").toLowerCase() === "aktif";
        return (
          <div>
            <div className="text-xs font-medium text-[#17211C] truncate max-w-[180px]">
              {acc.email}
            </div>
            <div className="flex items-center gap-1.5 mt-0.5">
              <Badge variant={isAktif ? "success" : "neutral"} size="sm">
                {isAktif ? "Akun Aktif" : "Nonaktif"}
              </Badge>
            </div>
          </div>
        );
      },
    },

    {
      key: "status",
      header: "Status Berkas",
      className: "min-w-[160px]",
      render: (anggota) => {
        const status = getCurrentStatus(anggota);

        return (
          <Badge
            variant={getStatusVariant(status)}
            size="sm"
          >
            {getStatusLabel(status)}
          </Badge>
        );
      },
    },

    {
      key: "aksi",
      header: "Aksi Verifikasi & Akun",
      align: "right",
      className: "min-w-[230px]",
      render: (anggota) => {
        const status = getCurrentStatus(anggota);

        return (
          <div className="flex items-center justify-end gap-1.5" onClick={(e) => e.stopPropagation()}>
            {canManageMembers && onManageAccount && (
              <Button
                variant="ghost"
                size="sm"
                onClick={() => onManageAccount(anggota)}
                className="text-xs font-semibold whitespace-nowrap text-[#526158] hover:text-[#17211C]"
                title="Reset Password / Kelola Akun Login"
              >
                <KeyRound size={13} className="mr-1" />
                Akun
              </Button>
            )}
            <Button
              variant="outline"
              size="sm"
              onClick={() =>
                onOpenAnggota(
                  String(anggota.id_anggota),
                )
              }
              className="flex items-center gap-1.5 text-xs font-bold whitespace-nowrap"
            >
              <IconShield size={14} />
              {status === "menunggu_sp"
                ? "Proses Simpanan"
                : "Proses Verifikasi"}
            </Button>
          </div>
        );
      },
    },
  ];

  /* =======================================================
     ACTIVE MEMBER COLUMNS
  ======================================================= */

  const activeColumns: BaseTableColumn<Anggota>[] = [
    {
      key: "nomor_anggota",
      header: "No. Anggota",
      className:
        "font-mono text-xs text-[#075D20] font-bold whitespace-nowrap",
      render: (anggota) =>
        anggota.nomor_anggota || "-",
    },

    {
      key: "nama_lengkap",
      header: "Nama Lengkap",
      className: "min-w-[180px]",
      render: (anggota) => (
        <div>
          <div className="font-bold text-[#17211C] whitespace-nowrap">
            {anggota.nama_lengkap}
          </div>

          <div className="text-xs text-[#526158] mt-0.5">
            {anggota.nomor_telepon || "-"}
          </div>
        </div>
      ),
    },

    {
      key: "nik",
      header: "NIK",
      className:
        "font-mono text-xs text-[#526158] whitespace-nowrap",
      render: (anggota) =>
        anggota.nik || "-",
    },

    {
      key: "akun_login",
      header: "Akun & Status Login",
      className: "min-w-[180px]",
      render: (anggota) => {
        const acc = getLinkedUser(anggota);
        if (!acc?.email) {
          return <span className="text-xs text-[#7A857F]">Tanpa Akun Login</span>;
        }
        const isAktif = String(acc.status || "aktif").toLowerCase() === "aktif";
        return (
          <div>
            <div className="text-xs font-medium text-[#17211C] truncate max-w-[190px]">
              {acc.email}
            </div>
            <div className="flex items-center gap-1.5 mt-0.5">
              <Badge variant={isAktif ? "success" : "neutral"} size="sm">
                {isAktif ? "Login Aktif" : "Login Nonaktif"}
              </Badge>
              {acc.roleName && (
                <span className="text-[10px] font-mono text-[#7A857F] uppercase">
                  {acc.roleName}
                </span>
              )}
            </div>
          </div>
        );
      },
    },

    {
      key: "grand_total_simpanan",
      header: "Total Simpanan",
      align: "right",
      className:
        "font-bold text-[#17211C] tabular-nums whitespace-nowrap",
      render: (anggota) => {
        return formatRupiah(anggota.grand_total_simpanan);
      },
    },

    {
      key: "tanggal_aktif",
      header: "Tgl Aktif",
      className:
        "text-xs text-[#526158] whitespace-nowrap",
      render: (anggota) => {
        const data = anggota as Anggota & {
          diaktifkan_pada?: string | null;
        };

        return formatDate(
          data.diaktifkan_pada ||
            anggota.created_at,
        );
      },
    },

    {
      key: "aksi",
      header: "Aksi Anggota & Akun",
      align: "right",
      className: "min-w-[260px]",
      render: (anggota) => (
        <div className="flex items-center justify-end gap-1.5" onClick={(e) => e.stopPropagation()}>
          <Button
            variant="ghost"
            size="sm"
            onClick={() =>
              onOpenAnggota(
                String(anggota.id_anggota),
              )
            }
            className="text-xs font-bold whitespace-nowrap"
          >
            Profil
          </Button>
          {canManageMembers && onManageAccount && (
            <Button
              variant="outline"
              size="sm"
              onClick={() => onManageAccount(anggota)}
              className="text-xs font-bold whitespace-nowrap flex items-center gap-1"
              title="Reset Password, Ubah Peran, atau Nonaktifkan Akun Login"
            >
              <KeyRound size={13} />
              Kelola Akun
            </Button>
          )}
          {canManageMembers && onDeleteAnggota && (
            <Button
              variant="danger"
              size="sm"
              onClick={() => onDeleteAnggota(anggota)}
              className="text-xs font-bold whitespace-nowrap"
            >
              Keluarkan
            </Button>
          )}
        </div>
      ),
    },
  ];

  /* =======================================================
     SEARCHABLE TEXT
  ======================================================= */

  const searchableCalonText = (
    anggota: Anggota,
  ) =>
    [
      anggota.nomor_anggota,
      anggota.nama_lengkap,
      anggota.nik,
      anggota.nomor_telepon,
      anggota.email,
      (anggota as any).pengguna?.email,
      anggota.alamat,
      anggota.pekerjaan,
      getStatusLabel(getCurrentStatus(anggota)),
    ].join(" ");

  const searchableActiveText = (
    anggota: Anggota,
  ) => {
    const summary = getSavingsSummary(
      String(anggota.id_anggota),
    );

    return [
      anggota.nomor_anggota,
      anggota.nama_lengkap,
      anggota.nik,
      anggota.nomor_telepon,
      anggota.email,
      (anggota as any).pengguna?.email,
      anggota.alamat,
      formatRupiah(summary.pokok),
      formatRupiah(summary.total),
    ].join(" ");
  };

  /* =======================================================
     RENDER
  ======================================================= */

  return (
    <div className="space-y-6">
      {/* HEADER */}

      <div className="flex flex-col md:flex-row md:items-center justify-between gap-5 bg-white p-6 sm:p-7 rounded-3xl border border-[#DCE3DE] shadow-xs">
        <div>
          <h1 className="text-2xl font-black text-[#17211C] tracking-tight">
            Manajemen Anggota & Akun Koperasi
          </h1>

          <p className="text-xs sm:text-sm text-[#526158] mt-1">
            Verifikasi calon pendaftar, aktivasi Simpanan Pokok, pengelolaan anggota aktif, serta pengaturan akun login (reset password & status akun) terpadu.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          {canManageMembers && activeTab !== "akun" && (
            <Button
              variant="outline"
              size="sm"
              onClick={onOpenActionModal}
              className="flex items-center gap-1.5 border-[#075D20] text-[#075D20] hover:bg-[#F0F7F4] h-9 px-3.5 font-bold text-xs shadow-2xs"
            >
              <span className="text-base leading-none">
                +
              </span>

              <span>Input Anggota</span>
            </Button>
          )}

          <div className="flex items-center gap-1.5 bg-[#F8FAF7] p-1 rounded-xl border border-[#DCE3DE] text-xs font-bold overflow-x-auto">
            <button
              type="button"
              onClick={() =>
                onActiveTabChange("calon")
              }
              className={`px-3.5 py-1.5 rounded-lg font-bold cursor-pointer transition-all whitespace-nowrap ${
                activeTab === "calon"
                  ? "bg-white text-[#17211C] shadow-xs"
                  : "text-[#526158] hover:text-[#17211C]"
              }`}
            >
              Calon Anggota ({calonList.length})
            </button>

            <button
              type="button"
              onClick={() =>
                onActiveTabChange("aktif")
              }
              className={`px-3.5 py-1.5 rounded-lg font-bold cursor-pointer transition-all whitespace-nowrap ${
                activeTab === "aktif"
                  ? "bg-white text-[#17211C] shadow-xs"
                  : "text-[#526158] hover:text-[#17211C]"
              }`}
            >
              Anggota Aktif ({activeList.length})
            </button>

            <button
              type="button"
              onClick={() =>
                onActiveTabChange("akun")
              }
              className={`px-3.5 py-1.5 rounded-lg font-bold cursor-pointer transition-all whitespace-nowrap flex items-center gap-1.5 ${
                activeTab === "akun"
                  ? "bg-white text-[#075D20] shadow-xs"
                  : "text-[#526158] hover:text-[#17211C]"
              }`}
            >
              <KeyRound size={13} />
              <span>Akun & Pengurus</span>
            </button>
          </div>
        </div>
      </div>

      {/* TAB CALON ANGGOTA */}

      {activeTab === "calon" && (
        <BaseTable<Anggota>
          title="Antrean Verifikasi Fisik & Aktivasi Simpanan Pokok"
          description="Alur SOP: Validasi identitas fisik oleh Sekretaris, kemudian proses Simpanan Pokok oleh Bendahara sesuai ketentuan koperasi."
          data={calonList}
          columns={calonColumns}
          rowKey={(anggota) =>
            String(anggota.id_anggota)
          }

          searchableText={searchableCalonText}
          searchPlaceholder="Cari nama, NIK, email akun, atau nomor registrasi..."

          filters={calonFilters}
          getFilterValue={(anggota) =>
            getCurrentStatus(anggota)
          }
          defaultFilterValue="ALL"

          toolbarLayout="inline"
          showFilterCount={false}
          showTotalCount={true}

          emptyTitle="Tidak Ada Calon Anggota dalam Antrean"
          emptyDescription="Tidak ada calon anggota yang sedang menunggu verifikasi atau proses Simpanan Pokok."
          emptyIcon={
            <IconPenggunaCheck size={28} />
          }

          pageSizeOptions={[10, 25, 50]}
          defaultPageSize={10}
          onRefresh={onRefresh}
          loading={loading}
          className="rounded-3xl"
        />
      )}

      {/* TAB ANGGOTA AKTIF */}

      {activeTab === "aktif" && (
        <BaseTable<Anggota>
          title="Daftar Anggota Aktif & Status Akun"
          description="Daftar anggota resmi beserta status akun login. Klik 'Kelola Akun' untuk reset password, ubah peran, atau nonaktifkan akun."
          data={activeList}
          columns={activeColumns}
          rowKey={(anggota) =>
            String(anggota.id_anggota)
          }

          searchableText={searchableActiveText}
          searchPlaceholder="Cari nama, NIK, email akun, atau nomor anggota..."

          toolbarLayout="inline"
          showTotalCount={true}

          emptyTitle="Tidak Ditemukan Anggota"
          emptyDescription="Belum ada data anggota aktif atau tidak ada anggota yang sesuai dengan pencarian."
          emptyIcon={
            <IconAnggota size={28} />
          }

          pageSizeOptions={[10, 25, 50]}
          defaultPageSize={10}
          onRefresh={onRefresh}
          loading={loading}
          className="rounded-3xl"
        />
      )}

      {/* TAB AKUN & PENGURUS */}
      {activeTab === "akun" && <PenggunaView />}
    </div>
  );
}
