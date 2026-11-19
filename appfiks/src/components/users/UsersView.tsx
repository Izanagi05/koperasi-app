import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { Plus, Edit2, Trash2 } from "lucide-react";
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
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import {
  fetchManagedPengguna,
  createManagedPengguna,
  updateManagedPengguna,
  setManagedPenggunaActive,
  deleteManagedPengguna,
} from "@/store/slices/penggunaSlice";
import { OfficerManagementSkeleton } from "@/components/ui/Skeleton";

const AVAILABLE_ROLES = [
  { value: "admin", label: "Admin Sistem" },
  { value: "ketua", label: "Ketua Koperasi" },
  { value: "bendahara", label: "Bendahara" },
  { value: "sekretaris", label: "Sekretaris" },
  { value: "pengawas", label: "Pengawas" },
  { value: "anggota", label: "Anggota Aktif" },
  { value: "calon_anggota", label: "Calon Anggota" },
];

export default function PenggunaView({ openDetailId, returnTo }: { openDetailId?: string; returnTo?: string }) {
  const { actor, can } = useModules();
  const rawPengguna = useAppSelector((state) => state.pengguna.items);
  // Proteksi mutlak agar pengguna selalu berupa array aman
  const pengguna: ManagedPengguna[] = Array.isArray(rawPengguna) ? rawPengguna : [];
  const loading = useAppSelector((state) => state.pengguna.loading);
  const error = useAppSelector((state) => state.pengguna.error);
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const [notice, notify] = useNotice();
  const [tab, setTab] = useState<"ALL" | "STAFF" | "MEMBER">("ALL");
  const [selectedDetailId, setSelectedDetailId] = useState<string | null>(null);
  const [toggle, setToggle] = useState<ManagedPengguna | null>(null);

  // State untuk Tambah & Edit Pengguna
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [editUser, setEditUser] = useState<ManagedPengguna | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<ManagedPengguna | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  // Form state
  const [formName, setFormName] = useState("");
  const [formEmail, setFormEmail] = useState("");
  const [formPassword, setFormPassword] = useState("");
  const [formRole, setFormRole] = useState("anggota");
  const [formStatus, setFormStatus] = useState<"aktif" | "non-aktif">("aktif");

  useEffect(() => {
    if (pengguna.length === 0) {
      void dispatch(fetchManagedPengguna());
    }
  }, [dispatch, pengguna.length]);

  const detailId = openDetailId ?? selectedDetailId;
  const staff = ["admin", "ketua", "sekretaris", "bendahara", "pengawas"];
  const rows = (pengguna || []).filter((u) => {
    if (!u) return false;
    if (tab === "ALL") return true;
    if (tab === "STAFF") return staff.includes(u.role);
    return !staff.includes(u.role);
  });
  const detail = detailId ? (pengguna || []).find((u) => u?.id === detailId) : undefined;
  const userRole = String(actor?.role || "");
  const canManage = can("users.manage") || userRole === "admin" || userRole === "ketua";

  const close = () => {
    setSelectedDetailId(null);
    if (returnTo) navigate(returnTo, { replace: true });
  };

  const handleRefresh = async () => {
    await dispatch(fetchManagedPengguna());
  };

  const openCreateModal = () => {
    setFormName("");
    setFormEmail("");
    setFormPassword("");
    setFormRole("anggota");
    setFormStatus("aktif");
    setIsAddModalOpen(true);
  };

  const openEditModal = (u: ManagedPengguna) => {
    setEditUser(u);
    setFormName(u.name || "");
    setFormEmail(u.email || "");
    setFormPassword("");
    setFormRole(u.role || "anggota");
    setFormStatus(u.isActive ? "aktif" : "non-aktif");
  };

  const handleCreateSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!formName.trim() || !formEmail.trim() || !formPassword.trim()) {
      notify("Nama, email, dan password wajib diisi.", "error");
      return;
    }

    try {
      setIsSubmitting(true);
      await dispatch(
        createManagedPengguna({
          name: formName.trim(),
          email: formEmail.trim(),
          password: formPassword,
          role: formRole,
          status: formStatus,
        })
      ).unwrap();
      notify("Akun pengguna baru berhasil dibuat!");
      setIsAddModalOpen(false);
      await dispatch(fetchManagedPengguna());
    } catch (err: unknown) {
      notify(typeof err === "string" ? err : "Gagal membuat pengguna.", "error");
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleEditSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editUser) return;
    if (!formName.trim() || !formEmail.trim()) {
      notify("Nama dan email wajib diisi.", "error");
      return;
    }

    try {
      setIsSubmitting(true);
      await dispatch(
        updateManagedPengguna({
          id: editUser.id,
          data: {
            name: formName.trim(),
            email: formEmail.trim(),
            role: formRole,
            status: formStatus,
            isActive: formStatus === "aktif",
            ...(formPassword.trim() ? { password: formPassword.trim() } : {}),
          },
        })
      ).unwrap();
      notify("Data pengguna berhasil diperbarui!");
      setEditUser(null);
      await dispatch(fetchManagedPengguna());
    } catch (err: unknown) {
      notify(typeof err === "string" ? err : "Gagal memperbarui pengguna.", "error");
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDelete = async () => {
    if (!deleteTarget) return;
    try {
      await dispatch(deleteManagedPengguna(deleteTarget.id)).unwrap();
      notify(`Akun ${deleteTarget.name} berhasil dihapus.`);
      setDeleteTarget(null);
      if (selectedDetailId === deleteTarget.id) setSelectedDetailId(null);
      await dispatch(fetchManagedPengguna());
    } catch (err: unknown) {
      return typeof err === "string" ? err : "Gagal menghapus akun pengguna.";
    }
  };

  const columns: Column<ManagedPengguna>[] = [
    {
      key: "n",
      header: "Pengguna",
      render: (u) => (
        <div>
          <div className="font-semibold text-[#17211C]">{u?.name}</div>
          <div className="text-[10px] text-[#7A857F]">
            @{u?.username} • {u?.email}
          </div>
        </div>
      ),
    },
    {
      key: "r",
      header: "Peran",
      render: (u) => (
        <Badge variant="info" size="sm">
          {getRoleBadgeLabel(u?.role || "anggota").label}
        </Badge>
      ),
    },
    {
      key: "s",
      header: "Sumber",
      render: (u) => (u?.source === "DEMO" ? "Akun demo" : "Pendaftaran online / Admin"),
    },
    {
      key: "a",
      header: "Status",
      render: (u) => (
        <Badge variant={u?.isActive ? "success" : "neutral"} size="sm">
          {u?.isActive ? "Aktif" : "Nonaktif"}
        </Badge>
      ),
    },
    ...(canManage
      ? [
          {
            key: "x",
            header: "Aksi",
            align: "right" as const,
            render: (u: ManagedPengguna) => (
              <div className="flex items-center justify-end gap-2" onClick={(e) => e.stopPropagation()}>
                {/* Tombol Edit */}
                <button
                  type="button"
                  title="Edit Pengguna"
                  className="p-1 rounded-lg hover:bg-stone-100 text-stone-600 hover:text-stone-900 transition-colors cursor-pointer"
                  onClick={() => openEditModal(u)}
                >
                  <Edit2 size={14} />
                </button>

                {/* Tombol Toggle Status */}
                {u?.id !== actor?.id && (
                  <button
                    type="button"
                    className={`text-xs font-semibold hover:underline cursor-pointer ${
                      u?.isActive ? "text-rose-700" : "text-[#09A46E]"
                    }`}
                    onClick={() => setToggle(u)}
                  >
                    {u?.isActive ? "Nonaktifkan" : "Aktifkan"}
                  </button>
                )}

                {/* Tombol Hapus */}
                {u?.id !== actor?.id && (
                  <button
                    type="button"
                    title="Hapus Pengguna"
                    className="p-1 rounded-lg hover:bg-rose-50 text-rose-600 hover:text-rose-800 transition-colors cursor-pointer"
                    onClick={() => setDeleteTarget(u)}
                  >
                    <Trash2 size={14} />
                  </button>
                )}
              </div>
            ),
          },
        ]
      : []),
  ];

  if (loading && (pengguna?.length ?? 0) === 0) {
    return <OfficerManagementSkeleton />;
  }

  const totalUsersCount = pengguna?.length ?? 0;
  const staffUsersCount = (pengguna || []).filter((u) => staff.includes(u?.role)).length;
  const memberUsersCount = (pengguna || []).filter((u) => !staff.includes(u?.role)).length;

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <PageHeader
          title="Manajemen Pengguna"
          description="Direktori akun pengguna dan kredensial login yang terhubung ke backend."
        />
        {canManage && (
          <button
            type="button"
            onClick={openCreateModal}
            className="inline-flex items-center gap-2 rounded-xl bg-[#09A46E] px-4 py-2.5 text-xs font-bold text-white shadow-xs hover:bg-[#078559] transition-all cursor-pointer shrink-0"
          >
            <Plus size={16} />
            <span>Tambah Pengguna</span>
          </button>
        )}
      </div>

      {notice}
      {error && (
        <div role="alert" className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-xs text-rose-800">
          {error}
        </div>
      )}

      {/* STAT CARDS */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <StatCard label="Total Akun Pengguna" value={totalUsersCount} />
        <StatCard label="Pengurus & Pengawas" value={staffUsersCount} />
        <StatCard label="Anggota & Calon" value={memberUsersCount} />
      </div>

      {/* DATA TABLE */}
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
          rowKey={(u) => u?.id || Math.random().toString()}
          searchText={(u) => `${u?.name || ""} ${u?.username || ""} ${u?.email || ""}`}
          onRefresh={handleRefresh}
          loading={loading}
          onRowClick={(u) => setSelectedDetailId(u?.id)}
        />
      </Card>

      {/* MODAL DETAIL PENGGUNA */}
      <Modal
        isOpen={!!detail}
        onClose={close}
        title={detail?.name ?? ""}
        subtitle={detail ? getRoleBadgeLabel(detail.role || "anggota").desc : undefined}
        maxWidth="sm"
      >
        {detail && (
          <div className="space-y-4 text-xs">
            <div className="space-y-2">
              {[
                ["Username", detail.username],
                ["Email", detail.email],
                ["Peran", getRoleBadgeLabel(detail.role || "anggota").label],
                ["ID Pengguna", detail.id],
                ["ID Anggota", detail.memberId ?? "-"],
                ["Sumber", detail.source === "DEMO" ? "Akun sampel" : "Pendaftaran online / Admin"],
                ["Status Akun", detail.isActive ? "Aktif" : "Nonaktif"],
              ].map(([k, v]) => (
                <div key={k} className="flex justify-between border-b border-[#F0F3EF] py-1.5">
                  <span className="text-[#7A857F]">{k}</span>
                  <span className="font-semibold text-[#17211C]">{v}</span>
                </div>
              ))}
            </div>

            {canManage && (
              <div className="flex gap-2 pt-2 border-t border-stone-200">
                <button
                  type="button"
                  onClick={() => {
                    close();
                    openEditModal(detail);
                  }}
                  className="flex-1 inline-flex items-center justify-center gap-1.5 py-2 px-3 rounded-xl border border-stone-300 text-stone-700 font-bold hover:bg-stone-50 transition-colors"
                >
                  <Edit2 size={13} />
                  <span>Edit Data</span>
                </button>
                {detail.id !== actor?.id && (
                  <button
                    type="button"
                    onClick={() => {
                      close();
                      setDeleteTarget(detail);
                    }}
                    className="inline-flex items-center justify-center gap-1.5 py-2 px-3 rounded-xl bg-rose-50 text-rose-700 border border-rose-200 font-bold hover:bg-rose-100 transition-colors"
                  >
                    <Trash2 size={13} />
                    <span>Hapus</span>
                  </button>
                )}
              </div>
            )}
          </div>
        )}
      </Modal>

      {/* MODAL TAMBAH PENGGUNA */}
      <Modal
        isOpen={isAddModalOpen}
        onClose={() => setIsAddModalOpen(false)}
        title="Tambah Akun Pengguna Baru"
        subtitle="Buat akun pengguna baru untuk pengurus, pengawas, atau anggota."
        maxWidth="md"
      >
        <form onSubmit={handleCreateSubmit} className="space-y-4">
          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Nama Lengkap</label>
            <input
              type="text"
              required
              value={formName}
              onChange={(e) => setFormName(e.target.value)}
              placeholder="Contoh: Rahmat Hidayat"
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Alamat Email</label>
            <input
              type="email"
              required
              value={formEmail}
              onChange={(e) => setFormEmail(e.target.value)}
              placeholder="rahmat@koperasi.test"
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Password</label>
            <input
              type="password"
              required
              minLength={6}
              value={formPassword}
              onChange={(e) => setFormPassword(e.target.value)}
              placeholder="Minimal 6 karakter"
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">Peran / Hak Akses</label>
              <select
                value={formRole}
                onChange={(e) => setFormRole(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden bg-white"
              >
                {AVAILABLE_ROLES.map((r) => (
                  <option key={r.value} value={r.value}>
                    {r.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">Status Awal</label>
              <select
                value={formStatus}
                onChange={(e) => setFormStatus(e.target.value as "aktif" | "non-aktif")}
                className="w-full rounded-xl border border-stone-300 px-3 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden bg-white"
              >
                <option value="aktif">Aktif</option>
                <option value="non-aktif">Nonaktif</option>
              </select>
            </div>
          </div>

          <div className="flex justify-end gap-2.5 pt-3 border-t border-stone-200">
            <button
              type="button"
              onClick={() => setIsAddModalOpen(false)}
              className="rounded-xl border border-stone-300 px-4 py-2 text-xs font-bold text-stone-600 hover:bg-stone-50 transition-colors"
            >
              Batal
            </button>
            <button
              type="submit"
              disabled={isSubmitting}
              className="rounded-xl bg-[#09A46E] px-4 py-2 text-xs font-bold text-white hover:bg-[#078559] transition-colors disabled:opacity-50 cursor-pointer"
            >
              {isSubmitting ? "Menyimpan..." : "Simpan Pengguna"}
            </button>
          </div>
        </form>
      </Modal>

      {/* MODAL EDIT PENGGUNA */}
      <Modal
        isOpen={!!editUser}
        onClose={() => setEditUser(null)}
        title={`Edit Akun: ${editUser?.name ?? ""}`}
        subtitle="Perbarui data profil, peran, atau ubah password akun."
        maxWidth="md"
      >
        <form onSubmit={handleEditSubmit} className="space-y-4">
          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Nama Lengkap</label>
            <input
              type="text"
              required
              value={formName}
              onChange={(e) => setFormName(e.target.value)}
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Alamat Email</label>
            <input
              type="email"
              required
              value={formEmail}
              onChange={(e) => setFormEmail(e.target.value)}
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">
              Ganti Password <span className="text-[10px] text-stone-500 font-normal">(Kosongkan jika tidak ingin mengubah)</span>
            </label>
            <input
              type="password"
              minLength={6}
              value={formPassword}
              onChange={(e) => setFormPassword(e.target.value)}
              placeholder="Masukkan password baru..."
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">Peran / Hak Akses</label>
              <select
                value={formRole}
                onChange={(e) => setFormRole(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden bg-white"
              >
                {AVAILABLE_ROLES.map((r) => (
                  <option key={r.value} value={r.value}>
                    {r.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">Status Akun</label>
              <select
                value={formStatus}
                onChange={(e) => setFormStatus(e.target.value as "aktif" | "non-aktif")}
                className="w-full rounded-xl border border-stone-300 px-3 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden bg-white"
              >
                <option value="aktif">Aktif</option>
                <option value="non-aktif">Nonaktif</option>
              </select>
            </div>
          </div>

          <div className="flex justify-end gap-2.5 pt-3 border-t border-stone-200">
            <button
              type="button"
              onClick={() => setEditUser(null)}
              className="rounded-xl border border-stone-300 px-4 py-2 text-xs font-bold text-stone-600 hover:bg-stone-50 transition-colors"
            >
              Batal
            </button>
            <button
              type="submit"
              disabled={isSubmitting}
              className="rounded-xl bg-[#09A46E] px-4 py-2 text-xs font-bold text-white hover:bg-[#078559] transition-colors disabled:opacity-50 cursor-pointer"
            >
              {isSubmitting ? "Menyimpan..." : "Simpan Perubahan"}
            </button>
          </div>
        </form>
      </Modal>

      {/* CONFIRM TOGGLE STATUS */}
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
                  : "dapat masuk kembali ke sistem."
              }`
            : ""
        }
        onConfirm={async () => {
          if (!toggle) return;
          try {
            await dispatch(
              setManagedPenggunaActive({ id: toggle.id, isActive: !toggle.isActive })
            ).unwrap();
            notify("Status akun berhasil diperbarui.");
            await dispatch(fetchManagedPengguna());
          } catch (error) {
            return typeof error === "string" ? error : "Gagal memperbarui status akun.";
          }
        }}
      />

      {/* CONFIRM DELETE PENGGUNA */}
      <ConfirmModal
        isOpen={!!deleteTarget}
        onClose={() => setDeleteTarget(null)}
        danger
        title="Hapus Akun Pengguna"
        message={
          deleteTarget
            ? `Apakah Anda yakin ingin menghapus akun ${deleteTarget.name} (${deleteTarget.email})? Tindakan ini permanen dan tidak dapat dibatalkan.`
            : ""
        }
        confirmLabel="Ya, Hapus Akun"
        onConfirm={handleDelete}
      />
    </div>
  );
}
