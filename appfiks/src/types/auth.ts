export type Role =
  | "ketua"
  | "sekretaris"
  | "bendahara"
  | "pengawas"
  | "anggota"
  | "calon_anggota";

export type MemberStatus = "calon" | "anggota";

export type SessionUser = {
  id: string;
  nama: string;
  role: Role;
};
