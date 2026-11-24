import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { ROLE_PERMISSIONS, getRoleBadgeLabel } from "@/services/rbac";
import PageHeader, { Card } from "@/components/common/PageHeader";
import { Badge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ROUTES } from "@/config/routes";
import type { PenggunaRole } from "@/types";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { fetchManagedPengguna } from "@/store/slices/penggunaSlice";

const ROLES: PenggunaRole[] = [
  "admin",
  "ketua",
  "sekretaris",
  "bendahara",
  "pengawas",
  "anggota",
  "calon_anggota",
];

export default function AdminPeranPage() {
  const dispatch = useAppDispatch();
  const rawPengguna = useAppSelector((state) => state.pengguna.items);
  const pengguna = Array.isArray(rawPengguna) ? rawPengguna : [];
  const loading = useAppSelector((state) => state.pengguna.loading);
  const error = useAppSelector((state) => state.pengguna.error);
  const [selectedRole, setSelectedRole] = useState<PenggunaRole | null>(null);

  useEffect(() => {
    if (pengguna.length === 0) {
      void dispatch(fetchManagedPengguna());
    }
  }, [dispatch, pengguna.length]);

  const roleUsers = selectedRole
    ? pengguna.filter((u) => u.role === selectedRole)
    : [];

  return (
    <div className="space-y-6">
      <PageHeader
        title="Peran & Kewenangan"
        description="Daftar peran pengguna, jumlah akun aktif per peran, dan ringkasan izin akses."
        actions={
          <div className="flex items-center gap-2">
            <Link
              to={ROUTES.admin.hakAkses}
              className="rounded-xl border border-[#DCE3DE] bg-white px-3.5 py-2 text-xs font-bold text-[#17211C] hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-colors"
            >
              Matriks Hak Akses
            </Link>
            <Link
              to={ROUTES.admin.pengguna.root}
              className="rounded-xl bg-[#09A46E] px-3.5 py-2 text-xs font-bold text-white hover:bg-[#078559] transition-colors"
            >
              Kelola Pengguna
            </Link>
          </div>
        }
      />
      {error && (
        <p
          role="alert"
          className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-xs text-rose-800"
        >
          {error}
        </p>
      )}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {ROLES.map((r) => {
          const b = getRoleBadgeLabel(r);
          const count = pengguna.filter((u) => u.role === r).length;
          const perms = ROLE_PERMISSIONS[r] || [];
          return (
            <Card
              key={r}
              title={b.label}
              description={b.desc}
              actions={
                <button
                  type="button"
                  onClick={() => setSelectedRole(r)}
                  className="cursor-pointer"
                >
                  <Badge variant="info" size="sm">
                    {loading ? "Memuat..." : `${count} akun`}
                  </Badge>
                </button>
              }
            >
              <div className="space-y-3">
                <div className="text-xs text-[#526158]">
                  <strong>{perms.length} izin:</strong>{" "}
                  {perms.length > 0
                    ? `${perms.slice(0, 6).join(", ")}${
                        perms.length > 6 ? ` +${perms.length - 6} lainnya` : ""
                      }`
                    : "Akses dasbor status pendaftaran calon anggota"}
                </div>
                <div className="flex items-center justify-between pt-2 border-t border-[#F0F3EF]">
                  <button
                    type="button"
                    onClick={() => setSelectedRole(r)}
                    className="text-xs font-bold text-[#09A46E] hover:underline cursor-pointer"
                  >
                    Lihat Daftar Akun ({count}) →
                  </button>
                </div>
              </div>
            </Card>
          );
        })}
      </div>

      <Modal
        isOpen={!!selectedRole}
        onClose={() => setSelectedRole(null)}
        title={
          selectedRole
            ? `Daftar Akun — ${getRoleBadgeLabel(selectedRole).label}`
            : ""
        }
        subtitle={
          selectedRole ? getRoleBadgeLabel(selectedRole).desc : undefined
        }
        maxWidth="md"
      >
        {selectedRole && (
          <div className="space-y-3 text-xs">
            {roleUsers.length === 0 ? (
              <p className="text-[#526158] py-4 text-center">
                Belum ada akun pengguna dengan peran ini.
              </p>
            ) : (
              <div className="max-h-80 overflow-y-auto divide-y divide-[#F0F3EF]">
                {roleUsers.map((u) => (
                  <div
                    key={u.id}
                    className="py-2.5 flex items-center justify-between gap-3"
                  >
                    <div className="min-w-0">
                      <div className="font-bold text-[#17211C] truncate">
                        {u.name}
                      </div>
                      <div className="text-[11px] text-[#7A857F] truncate">
                        @{u.username} • {u.email}
                      </div>
                    </div>
                    <Badge
                      variant={u.isActive ? "success" : "neutral"}
                      size="sm"
                    >
                      {u.isActive ? "Aktif" : "Nonaktif"}
                    </Badge>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </Modal>
    </div>
  );
}
