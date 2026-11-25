import type { Role } from "@/types/auth";
import { ROUTES } from "./routes";

/**
 * Aturan akses per prefix URL (prefix terpanjang menang).
 * Dipakai untuk menyaring menu sidebar dan menjaga rute frontend.
 * Validasi otoritatif tetap harus dilakukan oleh backend.
 */
type AccessRule = { prefix: string; roles: Role[] };

const OFFICERS: Role[] = ["admin", "ketua", "sekretaris", "bendahara", "pengawas"];

export const ACCESS_RULES: AccessRule[] = [
  { prefix: "/admin", roles: OFFICERS },
  { prefix: "/admin/keanggotaan", roles: ["admin", "ketua", "bendahara", "sekretaris", "pengawas"] },
  { prefix: "/admin/simpanan", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/keuangan", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/persediaan", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/akuntansi", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/shu", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/inventaris-kantor", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/laporan", roles: ["admin", "ketua", "bendahara", "pengawas"] },
  { prefix: "/admin/dashboard/ketua", roles: ["admin", "ketua"] },
  { prefix: "/admin/dashboard/sekretaris", roles: ["admin", "ketua", "sekretaris"] },
  { prefix: "/admin/dashboard/bendahara", roles: ["admin", "ketua", "bendahara"] },
  { prefix: "/admin/dashboard/pengawas", roles: ["admin", "ketua", "pengawas"] },
  { prefix: "/admin/konten", roles: ["admin", "ketua", "sekretaris"] },
  { prefix: "/admin/pengguna", roles: ["admin", "ketua", "sekretaris"] },
  { prefix: "/admin/peran", roles: ["admin", "ketua"] },
  { prefix: "/admin/hak-akses", roles: ["admin", "ketua"] },
  { prefix: "/admin/pengaturan", roles: ["admin", "ketua"] },
  { prefix: "/admin/audit-log", roles: ["admin", "ketua", "pengawas"] },
];

// Satu tempat untuk menentukan halaman awal setiap role.
export const HOME_BY_ROLE: Record<Role, string> = {
  admin: ROUTES.admin.dashboard.ketua,
  calon_anggota: ROUTES.calonAnggota.dashboard,
  anggota: ROUTES.anggota.dashboard,
  admin: ROUTES.admin.dashboard.ketua,
  ketua: ROUTES.admin.dashboard.ketua,
  sekretaris: ROUTES.admin.dashboard.sekretaris,
  bendahara: ROUTES.admin.dashboard.bendahara,
  pengawas: ROUTES.admin.dashboard.pengawas,
};

const matches = (pathname: string, prefix: string) =>
  pathname === prefix || pathname.startsWith(`${prefix}/`);

export function canAccess(pathname: string, role: Role): boolean {
  if ((role as string) === "admin") return true;
  const rule = ACCESS_RULES.filter((item) => matches(pathname, item.prefix))
    .sort((a, b) => b.prefix.length - a.prefix.length)[0];
  return rule ? rule.roles.includes(role) : true;
}

/**
 * Pemeriksaan seluruh kelompok route, selaras dengan guards yang ada.
 * Route di luar area portal bukan tujuan return-after-login yang valid.
 */
export function canAccessRoute(pathname: string, role: Role): boolean {
  if (matches(pathname, "/admin")) {
    return OFFICERS.includes(role) && canAccess(pathname, role);
  }

  if (matches(pathname, "/calon-anggota")) {
    return role === "calon_anggota";
  }

  if (matches(pathname, "/anggota")) {
    // Menjaga kompatibilitas dengan kebijakan RequireAnggota yang sudah ada.
    return role === "anggota" || OFFICERS.includes(role);
  }

  return false;
}

/** Mencegah returnTo berupa URL eksternal atau route yang tidak diizinkan. */
export function getAuthorizedReturnPath(
  candidate: string | null | undefined,
  role: Role,
): string | null {
  if (!candidate || !candidate.startsWith("/") || candidate.startsWith("//")) {
    return null;
  }

  try {
    const target = new URL(candidate, "http://koperasi.local");
    if (target.origin !== "http://koperasi.local") return null;
    if (!canAccessRoute(target.pathname, role)) return null;
    return `${target.pathname}${target.search}${target.hash}`;
  } catch {
    return null;
  }
}

type MemberLevel = 0 | 1 | 2;

const MEMBER_ACCESS_RULES = [
  {
    prefix: ROUTES.anggota.dashboard,
    requiredLevel: 0,
  },
  {
    prefix: ROUTES.anggota.profil,
    requiredLevel: 0,
  },
  {
    prefix: ROUTES.anggota.simpanan.root,
    requiredLevel: 1,
  },
  {
    prefix: ROUTES.anggota.pinjaman.root,
    requiredLevel: 2,
  },
  {
    prefix: ROUTES.anggota.riwayatTransaksi,
    requiredLevel: 2,
  },
];

export function getMemberLevel(totalSimpananPokok: number): MemberLevel {
  if (totalSimpananPokok >= 1_000_000) return 2;
  if (totalSimpananPokok >= 500_000) return 2;
  if (totalSimpananPokok >= 100_000) return 1;

  return 0;
}

export function canAccessMemberLevel(
  pathname: string,
  totalSimpananPokok: number,
): boolean {
  const rule = MEMBER_ACCESS_RULES
    .filter((item) => matches(pathname, item.prefix))
    .sort((a, b) => b.prefix.length - a.prefix.length)[0];

  if (!rule) return true;

  return getMemberLevel(totalSimpananPokok) >= rule.requiredLevel;
}