import { create } from "zustand";
import type { Row } from "@/types";
import { useDb } from "./db";

interface AuthState {
  user: Row | null;
  login: (identitas: string, sandi: string) => string | null;
  logout: () => void;
  can: (kode: string) => boolean;
}

export const useAuth = create<AuthState>((set, get) => ({
  user: null,
  /** Mengembalikan pesan error, atau null jika berhasil. Demo: ganti dengan verifikasi hash di backend. */
  login: (identitas, sandi) => {
    const { pengguna } = useDb.getState().tables;
    const u = pengguna.find((p) => p.nama_pengguna === identitas || p.email === identitas);
    if (!u || u.kata_sandi !== sandi) return "Nama pengguna/email atau kata sandi salah.";
    if (!u.status_aktif) return "Akun dinonaktifkan. Hubungi administrator.";
    useDb.getState().update("pengguna", "id_pengguna", u.id_pengguna, { terakhir_login_pada: new Date().toISOString() });
    set({ user: u });
    return null;
  },
  logout: () => set({ user: null }),
  can: (kode) => {
    const u = get().user;
    if (!u) return false;
    const t = useDb.getState().tables;
    const hak = t.hak_akses.find((h) => h.kode === kode);
    return !!hak && t.peran_hak_akses.some((x) => x.id_peran === u.id_peran && x.id_hak_akses === hak.id_hak_akses);
  },
}));
