import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { useModules } from "@/context/ModulesContext";
import { Badge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { StatCard } from "@/components/ui/StatCard";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable, { type Column } from "@/components/common/DataTable";
import Tabs from "@/components/common/Tabs";
import ConfirmModal from "@/components/common/ConfirmModal";
import { useNotice } from "@/hooks/useNotice";
import { getRoleBadgeLabel } from "@/services/rbac";
import type { ManagedPengguna } from "@/types/cooperative-extra";
import type { PenggunaRole } from "@/types";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import {
  fetchManagedPengguna,
  setManagedPenggunaActive,
  setManagedPenggunaRole,
} from "@/store/slices/penggunaSlice";
import { OfficerManagementSkeleton } from "@/components/ui/Skeleton";

const ROLE_OPTIONS: { value: PenggunaRole; label: string }[] = [
  { value: "admin", label: "Administrator Sistem" },
  { value: "ketua", label: "Ketua (Super Admin)" },
  { value: "sekretaris", label: "Sekretaris" },
  { value: "bendahara", label: "Bendahara" },
  { value: "pengawas", label: "Pengawas (Read-Only)" },
  { value: "anggota", label: "Anggota Aktif" },
  { value: "calon_anggota", label: "Calon Anggota" },
];

export default function PenggunaView({
  openDetailId,
  returnTo,
}: {
  openDetailId?: string;
  returnTo?: string;
}) {
  const { actor, can } = useModules();
  const rawPengguna = useAppSelector((state) => state.pengguna.items);
  const pengguna = Array.isArray(rawPengguna) ? rawPengguna : [];
  const loading = useAppSelector((state) => state.pengguna.loading);
  const error = useAppSelector((state) => state.pengguna.error);
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const [notice, notify] = useNotice();
  const [tab, setTab] = useState<"ALL" | "STAFF" | "MEMBER">("ALL");
  const [selectedDetailId, setSelectedDetailId] = useState<string | null>(null);
  const [toggle, setToggle] = useState<ManagedPengguna | null>(null);
  const [changingRole, setChangingRole] = useState(false);

  useEffect(() => {
    if (pengguna.length === 0) {
      void dispatch(fetchManagedPengguna());
    }
  }, [dispatch, pengguna.length]);

  const detailId = openDetailId ?? selectedDetailId;
  const staff = ["admin", "ketua", "sekretaris", "bendahara", "pengawas"];
  const rows = pengguna.filter(
    (u) =>
      tab === "ALL" ||
      (tab === "STAFF" ? staff.includes(u.role) : !staff.includes(u.role)),
  );
  const detail = detailId ? pengguna.find((u) => u.id === detailId) : undefined;
  const canManage = can("users.manage");
  const close = () => {
    setSelectedDetailId(null);
    if (returnTo) navigate(returnTo, { replace: true });
  };

  const handleRefresh = async () => {
    await dispatch(fetchManagedPengguna());
  };

  const handleRoleChange = async (userId: string, newRole: PenggunaRole) => {
    setChangingRole(true);
    try {
      await dispatch(
        setManagedPenggunaRole({ id: userId, role: newRole }),
      ).unwrap();
      notify("Peran akun pengguna berhasil diperbarui.");
    } catch (err) {
      notify(
        typeof err === "string" ? err : "Gagal memperbarui peran pengguna.",
      );
    } finally {
      setChangingRole(false);
    }
  };

  const columns: Column<ManagedPengguna>[] = [
    {
      key: "n",
      header: "Pengguna",
      render: (u) => (
        <div>
          <div className="font-semibold text-[#17211C]">{u.name}</div>
          <div className="text-[10px] text-[#7A857F]">
            @{u.username} • {u.email}
          </div>
        </div>
      ),
    },
    {
      key: "r",
      header: "Peran",
      render: (u) => (
        <Badge variant="info" size="sm">
          {getRoleBadgeLabel(u.role).label}
        </Badge>
      ),
    },
    {
      key: "s",
      header: "Sumber",
      render: (u) =>
        u.source === "DEMO" ? "Akun demo" : "Terdaftar di Sistem",
    },
    {
      key: "a",
      header: "Status",
      render: (u) => (
        <Badge variant={u.isActive ? "success" : "neutral"} size="sm">
          {u.isActive ? "Aktif" : "Nonaktif"}
        </Badge>
      ),
    },
    ...(canManage
      ? [
          {
            key: "x",
            header: "Aksi",
            align: "right" as const,
            render: (u: ManagedPengguna) =>
              u.id !== String(actor.id) ? (
                <button
                  type="button"
                  className={`font-semibold hover:underline cursor-pointer ${
                    u.isActive ? "text-rose-700" : "text-[#09A46E]"
                  }`}
                  onClick={(e) => {
                    e.stopPropagation();
                    setToggle(u);
                  }}
                >
                  {u.isActive ? "Nonaktifkan" : "Aktifkan"}
                </button>
              ) : null,
          },
        ]
      : []),
  ];

  if (loading && pengguna.length === 0) {
    return <OfficerManagementSkeleton />;
  }

  return (
    <div className="space-y-6">
      <PageHeader
        title="Pengguna"
        description="Direktori akun pengurus, pengawas, anggota, dan calon anggota yang dikelola melalui backend."
      />
      {notice}
      {error && (
        <div
          role="alert"
          className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-xs text-rose-800"
        >
          {error}
        </div>
      )}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <StatCard label="Total Akun" value={pengguna.length} />
        <StatCard
          label="Pengurus & Pengawas"
          value={pengguna.filter((u) => staff.includes(u.role)).length}
        />
        <StatCard
          label="Anggota & Calon"
          value={pengguna.filter((u) => !staff.includes(u.role)).length}
        />
      </div>
      <Card
        actions={
          <Tabs
            value={tab}
            onChange={setTab}
            tabs={[
              { id: "ALL", label: "Semua" },
              { id: "STAFF", label: "Pengurus" },
              { id: "MEMBER", label: "Anggota/Calon" },
            ]}
          />
        }
      >
        <DataTable
          rows={rows}
          columns={columns}
          rowKey={(u) => u.id}
          searchText={(u) => `${u.name} ${u.username} ${u.email}`}
          onRefresh={handleRefresh}
          loading={loading}
          onRowClick={(u) => setSelectedDetailId(u.id)}
        />
      </Card>
      <Modal
        isOpen={!!detail}
        onClose={close}
        title={detail?.name ?? ""}
        subtitle={detail ? getRoleBadgeLabel(detail.role).desc : undefined}
        maxWidth="sm"
      >
        {detail && (
          <div className="space-y-3 text-xs">
            <div className="space-y-2">
              {[
                ["Username", detail.username],
                ["Email", detail.email],
                ["Peran Saat Ini", getRoleBadgeLabel(detail.role).label],
                ["ID Pengguna", detail.id],
                ["ID Anggota", detail.memberId ?? "-"],
                ["Status", detail.isActive ? "Aktif" : "Nonaktif"],
              ].map(([k, v]) => (
                <div
                  key={k}
                  className="flex justify-between border-b border-[#F0F3EF] py-1.5"
                >
                  <span className="text-[#7A857F]">{k}</span>
                  <span className="font-semibold text-[#17211C]">{v}</span>
                </div>
              ))}
            </div>

            {canManage && detail.id !== String(actor.id) && (
              <div className="pt-2 space-y-2">
                <label className="block text-[11px] font-bold text-[#17211C]">
                  Ubah Peran Akun
                </label>
                <select
                  value={detail.role}
                  disabled={changingRole}
                  onChange={(e) =>
                    handleRoleChange(detail.id, e.target.value as PenggunaRole)
                  }
                  className="w-full rounded-xl border border-[#DCE3DE] bg-[#F8FAF7] px-3 py-2 text-xs font-semibold text-[#17211C] focus:border-[#09A46E] focus:outline-none"
                >
                  {ROLE_OPTIONS.map((opt) => (
                    <option key={opt.value} value={opt.value}>
                      {opt.label}
                    </option>
                  ))}
                </select>
              </div>
            )}
          </div>
        )}
      </Modal>
      <ConfirmModal
        isOpen={!!toggle}
        onClose={() => setToggle(null)}
        danger={!!toggle?.isActive}
        title={toggle?.isActive ? "Nonaktifkan Akun" : "Aktifkan Akun"}
        message={
          toggle
            ? `${toggle.name} ${
                toggle.isActive
                  ? "tidak dapat masuk lagi sampai diaktifkan kembali."
                  : "dapat masuk kembali."
              }`
            : ""
        }
        onConfirm={async () => {
          if (!toggle) return;
          try {
            await dispatch(
              setManagedPenggunaActive({
                id: toggle.id,
                isActive: !toggle.isActive,
              }),
            ).unwrap();
            notify("Status akun diperbarui.");
          } catch (error) {
            return typeof error === "string"
              ? error
              : "Gagal memperbarui status akun.";
          }
        }}
      />
    </div>
  );
}
