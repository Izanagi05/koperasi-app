import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { Plus, Edit2, Trash2, RefreshCw } from "lucide-react";
import type { ManagedPengguna } from "@/types/cooperative-extra";
import type { PenggunaRole } from "@/types";
import { getRoleBadgeLabel } from "@/services/rbac";
import PageHeader from "@/components/common/PageHeader";
import { Badge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import ConfirmModal from "@/components/common/ConfirmModal";
import { useNotice } from "@/hooks/useNotice";
import DataTable, { type Column } from "@/components/common/DataTable";
import { useModules } from "@/context/ModulesContext";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import {
  fetchManagedPengguna,
  createManagedPengguna,
  updateManagedPengguna,
  setManagedPenggunaActive,
  setManagedPenggunaRole,
  deleteManagedPengguna,
} from "@/store/slices/penggunaSlice";
import { OfficerManagementSkeleton } from "@/components/ui/Skeleton";

const ROLE_OPTIONS: { value: PenggunaRole; label: string }[] = [
  { value: "admin", label: "Admin Sistem" },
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
  const pengguna: ManagedPengguna[] = Array.isArray(rawPengguna) ? rawPengguna : [];
  const loading = useAppSelector((state) => state.pengguna.loading);
  const error = useAppSelector((state) => state.pengguna.error);
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const [tab, setTab] = useState<"ALL" | "STAFF" | "MEMBERS">("ALL");
  const [notice, notify] = useNotice();
  const [selectedDetailId, setSelectedDetailId] = useState<string | null>(null);
  const [toggle, setToggle] = useState<ManagedPengguna | null>(null);
  const [changingRole, setChangingRole] = useState(false);

  // State untuk Tambah & Edit Pengguna
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [editUser, setEditUser] = useState<ManagedPengguna | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<ManagedPengguna | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  // Form state
  const [formName, setFormName] = useState("");
  const [formEmail, setFormEmail] = useState("");
  const [formPassword, setFormPassword] = useState("");
  const [formRole, setFormRole] = useState<string>("anggota");
  const [formStatus, setFormStatus] = useState<"aktif" | "non-aktif">("aktif");

  useEffect(() => {
    if (pengguna.length === 0) {
      void dispatch(fetchManagedPengguna());
    }
  }, [dispatch]);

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
    if (!formName.trim() || !formEmail.trim()) {
      notify("Nama dan email wajib diisi.", "error");
      return;
    }

    try {
      setIsSubmitting(true);
      await dispatch(
        createManagedPengguna({
          name: formName.trim(),
          email: formEmail.trim(),
          password: formPassword || "koperasi123",
          role: formRole,
          status: formStatus,
        })
      ).unwrap();

      notify("Akun pengguna berhasil ditambahkan.");
      setIsAddModalOpen(false);
      await dispatch(fetchManagedPengguna());
    } catch (err: unknown) {
      notify(typeof err === "string" ? err : "Gagal menambahkan pengguna.", "error");
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleEditSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editUser) return;

    try {
      setIsSubmitting(true);
      await dispatch(
        updateManagedPengguna({
          id: editUser.id,
          data: {
            name: formName.trim(),
            email: formEmail.trim(),
            password: formPassword ? formPassword : undefined,
            role: formRole,
            status: formStatus,
            isActive: formStatus === "aktif",
          },
        })
      ).unwrap();

      notify("Data pengguna berhasil diperbarui.");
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

  const handleRoleChange = async (userId: string, newRole: PenggunaRole) => {
    setChangingRole(true);
    try {
      await dispatch(
        setManagedPenggunaRole({ id: userId, role: newRole })
      ).unwrap();
      notify("Peran akun pengguna berhasil diperbarui.");
      await dispatch(fetchManagedPengguna());
    } catch (err) {
      notify(typeof err === "string" ? err : "Gagal memperbarui peran pengguna.", "error");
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
        <Badge
          variant={
            u?.role === "admin" || u?.role === "ketua"
              ? "emerald"
              : u?.role === "pengawas"
                ? "warning"
                : "neutral"
          }
          size="sm"
        >
          {getRoleBadgeLabel(u?.role || "anggota").label}
        </Badge>
      ),
    },
    {
      key: "s",
      header: "Sumber Akun",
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
            key: "action",
            header: "Aksi",
            align: "right" as const,
            render: (u: ManagedPengguna) => (
              <div className="flex items-center justify-end gap-2" onClick={(e) => e.stopPropagation()}>
                {/* Tombol Edit */}
                <button
                  type="button"
                  onClick={() => openEditModal(u)}
                  className="p-1.5 rounded-lg border border-stone-200 text-stone-600 hover:bg-stone-50 hover:text-stone-900 transition-colors cursor-pointer"
                  title="Edit Data Pengguna"
                >
                  <Edit2 size={13} />
                </button>

                {/* Tombol Toggle Status */}
                <button
                  type="button"
                  onClick={() => setToggle(u)}
                  className={`text-xs font-bold px-2.5 py-1 rounded-lg border transition-colors cursor-pointer ${
                    u?.isActive
                      ? "text-rose-700 bg-rose-50 border-rose-200 hover:bg-rose-100"
                      : "text-emerald-700 bg-emerald-50 border-emerald-200 hover:bg-emerald-100"
                  }`}
                >
                  {u?.isActive ? "Nonaktifkan" : "Aktifkan"}
                </button>

                {/* Tombol Hapus */}
                {u?.id !== String(actor?.id) && (
                  <button
                    type="button"
                    onClick={() => setDeleteTarget(u)}
                    className="p-1.5 rounded-lg border border-rose-200 text-rose-600 hover:bg-rose-50 transition-colors cursor-pointer"
                    title="Hapus Pengguna"
                  >
                    <Trash2 size={13} />
                  </button>
                )}
              </div>
            ),
          },
        ]
      : []),
  ];

  if (loading && pengguna.length === 0) {
    return <OfficerManagementSkeleton />;
  }

  return (
    <div className="space-y-4">
      {notice}

      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <PageHeader
          title="Manajemen Pengguna"
          description="Direktori akun pengguna dan kredensial login yang terhubung ke backend."
        />

        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={() => void handleRefresh()}
            className="inline-flex items-center gap-1.5 px-3 py-2 rounded-xl border border-stone-300 text-xs font-bold text-stone-700 bg-white hover:bg-stone-50 transition-colors cursor-pointer"
          >
            <RefreshCw size={13} />
            <span>Segarkan</span>
          </button>

          {canManage && (
            <button
              type="button"
              onClick={openCreateModal}
              className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-[#09A46E] text-xs font-bold text-white hover:bg-[#078559] transition-colors shadow-2xs cursor-pointer"
            >
              <Plus size={14} />
              <span>Tambah Pengguna</span>
            </button>
          )}
        </div>
      </div>

      <div className="flex flex-wrap items-center justify-between gap-3 bg-white p-3 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div className="flex items-center gap-1 bg-[#F8FAF7] p-1 rounded-xl border border-[#DCE3DE] text-xs">
          {(
            [
              ["ALL", `Semua (${pengguna.length})`],
              ["STAFF", `Pengurus / Staff (${pengguna.filter((u) => staff.includes(u.role)).length})`],
              ["MEMBERS", `Anggota (${pengguna.filter((u) => !staff.includes(u.role)).length})`],
            ] as const
          ).map(([key, label]) => (
            <button
              key={key}
              type="button"
              onClick={() => setTab(key)}
              className={`px-3 py-1.5 rounded-lg font-bold transition-all cursor-pointer ${
                tab === key
                  ? "bg-white text-[#17211C] shadow-2xs"
                  : "text-[#526158] hover:text-[#17211C]"
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <div className="text-xs text-[#526158] font-medium px-2">
          Total: <strong className="text-[#17211C]">{rows.length}</strong> akun ditampilkan
        </div>
      </div>

      {error && (
        <div className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-xs text-rose-800 flex items-center justify-between">
          <span>{error}</span>
          <button
            type="button"
            onClick={() => void handleRefresh()}
            className="text-xs font-bold underline cursor-pointer"
          >
            Coba lagi
          </button>
        </div>
      )}

      <div className="bg-white rounded-2xl border border-[#DCE3DE] shadow-xs overflow-hidden">
        <DataTable
          rows={rows}
          columns={columns}
          rowKey={(u) => u.id}
          onRowClick={(u) => setSelectedDetailId(u.id)}
          emptyTitle="Tidak ada akun pengguna"
          emptyDescription="Belum ada pengguna yang sesuai dengan filter ini."
        />
      </div>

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

            {/* Ubah Peran Cepat */}
            {canManage && detail.id !== String(actor?.id) && (
              <div className="pt-2 border-t border-stone-200 space-y-2">
                <label className="block text-[11px] font-bold text-[#17211C]">
                  Ubah Peran Akun:
                </label>
                <select
                  value={detail.role}
                  disabled={changingRole}
                  onChange={(e) => handleRoleChange(detail.id, e.target.value as PenggunaRole)}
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
                {detail.id !== String(actor?.id) && (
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
              placeholder="nama@email.com"
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">
              Kata Sandi Awal <span className="text-[10px] text-stone-500 font-normal">(Default: koperasi123)</span>
            </label>
            <input
              type="password"
              minLength={6}
              value={formPassword}
              onChange={(e) => setFormPassword(e.target.value)}
              placeholder="Masukkan password atau gunakan default..."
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
                {ROLE_OPTIONS.map((r) => (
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
        title={`Edit Pengguna: ${editUser?.name ?? ""}`}
        subtitle="Perbarui data profil, peran, atau kata sandi pengguna."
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
                {ROLE_OPTIONS.map((r) => (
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
        title={toggle?.isActive ? "Nonaktifkan Pengguna" : "Aktifkan Pengguna"}
        message={
          toggle
            ? `Apakah Anda yakin ingin ${
                toggle.isActive ? "menonaktifkan" : "mengaktifkan"
              } akun ${toggle.name}? Pengguna ${
                toggle.isActive
                  ? "tidak dapat masuk lagi sampai diaktifkan kembali."
                  : "dapat masuk kembali ke sistem."
              }`
            : ""
        }
        confirmLabel={toggle?.isActive ? "Nonaktifkan" : "Aktifkan"}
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
