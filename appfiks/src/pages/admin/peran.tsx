import { useEffect, useState } from "react";
import { Plus, Edit2, Trash2, Shield, Users, RefreshCw } from "lucide-react";
import { ROLE_PERMISSIONS, getRoleBadgeLabel } from "@/services/rbac";
import PageHeader, { Card } from "@/components/common/PageHeader";
import { Badge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import ConfirmModal from "@/components/common/ConfirmModal";
import { useNotice } from "@/hooks/useNotice";
import type { PenggunaRole } from "@/types";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { fetchManagedPengguna } from "@/store/slices/penggunaSlice";
import { roleApi, type RoleItem } from "@/services/api/roleApi";
import { useModules } from "@/context/ModulesContext";

const CORE_SYSTEM_ROLES = [
  "admin",
  "ketua",
  "bendahara",
  "sekretaris",
  "pengawas",
  "anggota",
  "calon_anggota",
];

const DEFAULT_FALLBACK_ROLES: RoleItem[] = [
  { id_peran: 1, nama: "admin", deskripsi: "Administrator sistem dan seluruh modul.", users_count: 1 },
  { id_peran: 2, nama: "calon_anggota", deskripsi: "Pengguna yang masih dalam proses keanggotaan.", users_count: 0 },
  { id_peran: 3, nama: "anggota", deskripsi: "Anggota koperasi aktif.", users_count: 0 },
  { id_peran: 4, nama: "ketua", deskripsi: "Ketua koperasi dan pemberi persetujuan.", users_count: 1 },
  { id_peran: 5, nama: "bendahara", deskripsi: "Pengelola transaksi dan kas koperasi.", users_count: 1 },
  { id_peran: 6, nama: "sekretaris", deskripsi: "Pengelola administrasi dan keanggotaan.", users_count: 1 },
  { id_peran: 7, nama: "pengawas", deskripsi: "Pengawas koperasi dan pelaporan.", users_count: 1 },
];

export default function AdminPeranPage() {
  const { actor, can } = useModules();
  const dispatch = useAppDispatch();
  const rawPengguna = useAppSelector((state) => state.pengguna.items);
  // Proteksi mutlak agar pengguna selalu berupa array aman
  const pengguna = Array.isArray(rawPengguna) ? rawPengguna : [];
  const usersLoading = useAppSelector((state) => state.pengguna.loading);

  const [roles, setRoles] = useState<RoleItem[]>(DEFAULT_FALLBACK_ROLES);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [notice, notify] = useNotice();

  // Modals
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [editRole, setEditRole] = useState<RoleItem | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<RoleItem | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  // Form states
  const [formNama, setFormNama] = useState("");
  const [formDeskripsi, setFormDeskripsi] = useState("");

  const userRole = String(actor?.role || "");
  const canManage = can("users.manage") || userRole === "admin" || userRole === "ketua";

  const loadData = async () => {
    try {
      setLoading(true);
      setError(null);
      // Fetch users count in background
      void dispatch(fetchManagedPengguna());

      const data = await roleApi.list();
      if (Array.isArray(data) && data.length > 0) {
        setRoles(data);
      }
    } catch (err: unknown) {
      setError(typeof err === "string" ? err : "Gagal memuat daftar peran dari server.");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void loadData();
    if (pengguna.length === 0) {
      void dispatch(fetchManagedPengguna());
    }
  }, [dispatch]);

  const openCreateModal = () => {
    setFormNama("");
    setFormDeskripsi("");
    setIsAddModalOpen(true);
  };

  const openEditModal = (r: RoleItem) => {
    setEditRole(r);
    setFormNama(r.nama);
    setFormDeskripsi(r.deskripsi || "");
  };

  const handleCreateSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!formNama.trim()) {
      notify("Nama peran wajib diisi.", "error");
      return;
    }

    try {
      setIsSubmitting(true);
      await roleApi.create({
        nama: formNama.trim().toLowerCase(),
        deskripsi: formDeskripsi.trim() || undefined,
      });
      notify("Peran baru berhasil ditambahkan!");
      setIsAddModalOpen(false);
      await loadData();
    } catch (err: unknown) {
      notify(typeof err === "string" ? err : "Gagal menambahkan peran baru.", "error");
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleEditSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editRole) return;

    try {
      setIsSubmitting(true);
      const isCore = CORE_SYSTEM_ROLES.includes(editRole.nama.toLowerCase());
      await roleApi.update(editRole.id_peran, {
        ...(isCore ? {} : { nama: formNama.trim().toLowerCase() }),
        deskripsi: formDeskripsi.trim() || undefined,
      });
      notify("Peran berhasil diperbarui!");
      setEditRole(null);
      await loadData();
    } catch (err: unknown) {
      notify(typeof err === "string" ? err : "Gagal memperbarui peran.", "error");
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDelete = async () => {
    if (!deleteTarget) return;
    try {
      await roleApi.delete(deleteTarget.id_peran);
      notify(`Peran '${deleteTarget.nama}' berhasil dihapus.`);
      setDeleteTarget(null);
      await loadData();
    } catch (err: unknown) {
      return typeof err === "string" ? err : "Gagal menghapus peran.";
    }
  };

  const getAccountCount = (roleName: string, backendCount?: number) => {
    if (typeof backendCount === "number") return backendCount;
    if (!Array.isArray(pengguna)) return 0;
    return (pengguna || []).filter((u) => u?.role?.toLowerCase() === roleName.toLowerCase()).length;
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <PageHeader
          title="Peran & Hak Akses"
          description="Daftar peran sistem, kewenangan operasional, dan direktori pengguna terdaftar."
        />
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={loadData}
            title="Segarkan Data"
            className="p-2.5 rounded-xl border border-stone-200 bg-white hover:bg-stone-50 text-stone-700 transition-colors shadow-xs cursor-pointer"
          >
            <RefreshCw size={15} className={loading ? "animate-spin" : ""} />
          </button>
          {canManage && (
            <button
              type="button"
              onClick={openCreateModal}
              className="inline-flex items-center gap-2 rounded-xl bg-[#09A46E] px-4 py-2.5 text-xs font-bold text-white shadow-xs hover:bg-[#078559] transition-all cursor-pointer shrink-0"
            >
              <Plus size={16} />
              <span>Tambah Peran</span>
            </button>
          )}
        </div>
      </div>

      {notice}
      {error && (
        <div role="alert" className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-xs text-rose-800">
          {error}
        </div>
      )}

      {/* SUMMARY STATS */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="rounded-2xl border border-stone-200/80 bg-white p-5 shadow-xs">
          <div className="text-xs font-medium text-stone-500">Total Definisi Peran</div>
          <div className="mt-1 text-2xl font-black text-stone-900">{roles.length}</div>
          <div className="mt-1 text-[11px] text-stone-400">7 Peran Inti Koperasi + Kustom</div>
        </div>
        <div className="rounded-2xl border border-stone-200/80 bg-white p-5 shadow-xs">
          <div className="text-xs font-medium text-stone-500">Total Akun Terpetakan</div>
          <div className="mt-1 text-2xl font-black text-[#09A46E]">
            {usersLoading ? "..." : (pengguna?.length ?? 0)}
          </div>
          <div className="mt-1 text-[11px] text-stone-400">Akun pengguna aktif di database</div>
        </div>
        <div className="rounded-2xl border border-stone-200/80 bg-white p-5 shadow-xs">
          <div className="text-xs font-medium text-stone-500">Status Otorisasi Server</div>
          <div className="mt-1 flex items-center gap-1.5 text-sm font-bold text-emerald-700">
            <Shield size={16} />
            <span>Terkawal Middleware RBAC</span>
          </div>
          <div className="mt-1 text-[11px] text-stone-400">Enforcement role di level API route</div>
        </div>
      </div>

      {/* CARDS LIST OF ROLES */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {roles.map((r) => {
          const roleKey = r.nama.toLowerCase() as PenggunaRole;
          const badgeInfo = getRoleBadgeLabel(roleKey);
          const isCore = CORE_SYSTEM_ROLES.includes(roleKey);
          const permissions = ROLE_PERMISSIONS[roleKey] || [];
          const accountCount = getAccountCount(r.nama, r.users_count);

          return (
            <Card
              key={r.id_peran || r.nama}
              title={badgeInfo?.label || r.nama}
              description={r.deskripsi || badgeInfo?.desc || "Peran pengguna sistem koperasi."}
              actions={
                <div className="flex items-center gap-2">
                  {isCore ? (
                    <span className="text-[10px] font-mono font-bold px-2 py-0.5 rounded-md bg-[#E8F7F1] text-[#09A46E] border border-[#09A46E]/20">
                      SISTEM INTI
                    </span>
                  ) : (
                    <span className="text-[10px] font-mono font-bold px-2 py-0.5 rounded-md bg-stone-100 text-stone-600 border border-stone-200">
                      KUSTOM
                    </span>
                  )}
                  <Badge variant="neutral" size="sm">
                    {usersLoading ? "Memuat..." : `${accountCount} akun`}
                  </Badge>
                  {canManage && (
                    <div className="flex items-center gap-1">
                      <button
                        type="button"
                        title="Edit Peran"
                        onClick={() => openEditModal(r)}
                        className="p-1.5 rounded-lg hover:bg-stone-100 text-stone-600 hover:text-stone-900 transition-colors cursor-pointer"
                      >
                        <Edit2 size={13} />
                      </button>
                      {!isCore && (
                        <button
                          type="button"
                          title="Hapus Peran"
                          onClick={() => setDeleteTarget(r)}
                          className="p-1.5 rounded-lg hover:bg-rose-50 text-rose-600 hover:text-rose-800 transition-colors cursor-pointer"
                        >
                          <Trash2 size={13} />
                        </button>
                      )}
                    </div>
                  )}
                </div>
              }
            >
              <div className="space-y-3 pt-2">
                <div className="text-xs text-[#526158]">
                  <span className="font-semibold text-stone-700">
                    {permissions.length > 0 ? `${permissions.length} Hak Akses Modul:` : "Kewenangan standar:"}
                  </span>{" "}
                  {permissions.length > 0 ? (
                    <>
                      {permissions.slice(0, 5).join(", ")}
                      {permissions.length > 5 ? ` +${permissions.length - 5} lainnya` : ""}
                    </>
                  ) : (
                    "Mengikuti modul yang diizinkan untuk peran ini."
                  )}
                </div>

                <div className="flex items-center justify-between text-[11px] text-stone-400 pt-2 border-t border-stone-100">
                  <span className="font-mono">Slug: {r.nama}</span>
                  <span className="flex items-center gap-1">
                    <Users size={12} />
                    <span>{accountCount} pengguna aktif</span>
                  </span>
                </div>
              </div>
            </Card>
          );
        })}
      </div>

      {/* MODAL TAMBAH PERAN */}
      <Modal
        isOpen={isAddModalOpen}
        onClose={() => setIsAddModalOpen(false)}
        title="Tambah Peran Pengguna Baru"
        subtitle="Mendefinisikan peran kustom baru ke dalam database koperasi."
        maxWidth="sm"
      >
        <form onSubmit={handleCreateSubmit} className="space-y-4">
          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">
              Nama Peran <span className="text-[10px] text-stone-400 font-normal">(Gunakan huruf kecil tanpa spasi)</span>
            </label>
            <input
              type="text"
              required
              value={formNama}
              onChange={(e) => setFormNama(e.target.value.toLowerCase().replace(/\s+/g, "_"))}
              placeholder="contoh: staf_lapangan"
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden font-mono"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Deskripsi Kewenangan</label>
            <textarea
              rows={3}
              value={formDeskripsi}
              onChange={(e) => setFormDeskripsi(e.target.value)}
              placeholder="Penjelasan ringkas peran ini..."
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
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
              {isSubmitting ? "Menyimpan..." : "Simpan Peran"}
            </button>
          </div>
        </form>
      </Modal>

      {/* MODAL EDIT PERAN */}
      <Modal
        isOpen={!!editRole}
        onClose={() => setEditRole(null)}
        title={`Edit Peran: ${editRole?.nama ?? ""}`}
        subtitle="Perbarui nama atau deskripsi peran pengguna."
        maxWidth="sm"
      >
        <form onSubmit={handleEditSubmit} className="space-y-4">
          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Nama Peran</label>
            <input
              type="text"
              required
              disabled={CORE_SYSTEM_ROLES.includes(editRole?.nama?.toLowerCase() || "")}
              value={formNama}
              onChange={(e) => setFormNama(e.target.value.toLowerCase().replace(/\s+/g, "_"))}
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden font-mono disabled:bg-stone-100 disabled:text-stone-500"
            />
            {CORE_SYSTEM_ROLES.includes(editRole?.nama?.toLowerCase() || "") && (
              <p className="text-[10px] text-amber-600 mt-1">
                Nama peran sistem inti dilindungi dan tidak dapat diubah agar tidak memutus hak akses program.
              </p>
            )}
          </div>

          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">Deskripsi Kewenangan</label>
            <textarea
              rows={3}
              value={formDeskripsi}
              onChange={(e) => setFormDeskripsi(e.target.value)}
              className="w-full rounded-xl border border-stone-300 px-3.5 py-2 text-xs focus:border-[#09A46E] focus:outline-hidden"
            />
          </div>

          <div className="flex justify-end gap-2.5 pt-3 border-t border-stone-200">
            <button
              type="button"
              onClick={() => setEditRole(null)}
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

      {/* CONFIRM DELETE PERAN */}
      <ConfirmModal
        isOpen={!!deleteTarget}
        onClose={() => setDeleteTarget(null)}
        danger
        title="Hapus Peran Pengguna"
        message={
          deleteTarget
            ? `Apakah Anda yakin ingin menghapus peran '${deleteTarget.nama}'? Pastikan tidak ada pengguna yang sedang menggunakan peran ini.`
            : ""
        }
        confirmLabel="Ya, Hapus Peran"
        onConfirm={handleDelete}
      />
    </div>
  );
}
