import { Navigate, Outlet, useLocation } from "react-router-dom";
import { useAuth } from "@/context/AuthContext";
import { HOME_BY_ROLE, canAccess } from "@/config/access";
import { ROUTES } from "@/config/routes";
import type { Role } from "@/types/auth";

const OFFICERS: Role[] = ["ketua", "sekretaris", "bendahara", "pengawas"];

/**
 * Layout-route penjaga. Dipasang di router/index.tsx membungkus layout masing-masing grup.
 *  - belum login            -> /login (alamat tujuan disimpan di state.from)
 *  - peran tidak berhak     -> dialihkan ke beranda sesuai perannya
 *  - area admin             -> dicek per-URL lewat ACCESS_RULES (canAccess)
 */
export function RequireRole({ allow, adminAreaCheck = false }: { allow: Role[]; adminAreaCheck?: boolean }) {
  const { user } = useAuth();
  const location = useLocation();

  if (!user) return <Navigate to={ROUTES.auth.login} replace state={{ from: location.pathname }} />;
  if (!allow.includes(user.role)) return <Navigate to={HOME_BY_ROLE[user.role]} replace />;
  if (adminAreaCheck && !canAccess(location.pathname, user.role)) {
    return <Navigate to={HOME_BY_ROLE[user.role]} replace />;
  }
  return <Outlet />;
}

export const RequireAdmin = () => <RequireRole allow={OFFICERS} adminAreaCheck />;
export const RequireCalon = () => <RequireRole allow={["calon_anggota"]} />;
// Pengurus boleh membuka portal anggota (ada tombol "Buka Portal Anggota" di sidebar).
export const RequireAnggota = () => <RequireRole allow={["anggota", ...OFFICERS]} />;

/** Halaman tamu (login/daftar): pengguna yang sudah masuk dialihkan ke beranda perannya. */
export function GuestOnly() {
  const { user } = useAuth();
  if (user) return <Navigate to={HOME_BY_ROLE[user.role]} replace />;
  return <Outlet />;
}
