import type { Role } from "@/types/auth";
import { ROUTES } from "./routes";

/**
 * Aturan akses per prefix URL (prefix terpanjang menang).
 * Saat ini hanya dipakai untuk menyaring menu sidebar.
 * Nilainya contoh awal, sesuaikan dengan kewenangan koperasi.
 * Pembatasan sebenarnya tetap harus ada di backend.
 */
type AccessRule = { prefix: string; roles: Role[] };

export const ACCESS_RULES: AccessRule[] = [
  // Dashboard tiap pengurus hanya dapat dibuka oleh role yang bersangkutan.
  { prefix: "/admin/dashboard/ketua", roles: ["ketua"] },
  { prefix: "/admin/dashboard/bendahara", roles: ["bendahara"] },
  { prefix: "/admin/dashboard/sekretaris", roles: ["sekretaris"] },
  { prefix: "/admin/dashboard/pengawas", roles: ["pengawas"] },
  { prefix: "/admin", roles: ["ketua", "sekretaris", "bendahara", "pengawas"] },
  { prefix: "/admin/keanggotaan", roles: ["ketua", "sekretaris", "pengawas"] },
  { prefix: "/admin/simpanan", roles: ["ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/keuangan", roles: ["ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/persediaan", roles: ["ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/akuntansi", roles: ["ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/shu", roles: ["ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/konten", roles: ["ketua", "sekretaris"] },
  { prefix: "/admin/pengguna", roles: ["ketua", "sekretaris"] },
  { prefix: "/admin/peran", roles: ["ketua"] },
  { prefix: "/admin/hak-akses", roles: ["ketua"] },
  { prefix: "/admin/pengaturan", roles: ["ketua"] },
  { prefix: "/admin/audit-log", roles: ["ketua", "pengawas"] },
];

// Tujuan setelah login, sesuai peran.
export const HOME_BY_ROLE: Record<Role, string> = {
  calon_anggota: ROUTES.calonAnggota.dashboard,
  anggota: ROUTES.anggota.dashboard,
  ketua: ROUTES.admin.dashboard.ketua,
  sekretaris: ROUTES.admin.dashboard.sekretaris,
  bendahara: ROUTES.admin.dashboard.bendahara,
  pengawas: ROUTES.admin.dashboard.pengawas,
};

const matches = (pathname: string, prefix: string) =>
  pathname === prefix || pathname.startsWith(prefix + "/");

export function canAccess(pathname: string, role: Role): boolean {
  const rule = ACCESS_RULES.filter((r) => matches(pathname, r.prefix)).sort(
    (a, b) => b.prefix.length - a.prefix.length
  )[0];
  return rule ? rule.roles.includes(role) : true;
}
