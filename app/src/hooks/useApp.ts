import { useEffect } from "react";
import { useDispatch, useSelector } from "react-redux";
import { createSelector, type ThunkAction, type UnknownAction } from "@reduxjs/toolkit";
import { fetchers, type TableName } from "@/services";
import { showToast } from "@/store/toastSlice";
import type { AppDispatch, RootState } from "@/store";
import type { AuthUser, TableState } from "@/types";

export type Tables = { [K in TableName]: RootState[K] extends TableState<infer T> ? T[] : never };

/** Pengganti useDispatch / useSelector yang sudah bertipe. */
export const useAppDispatch = useDispatch.withTypes<AppDispatch>();
export const useAppSelector = useSelector.withTypes<RootState>();

const names = Object.keys(fetchers) as TableName[];

// Gabungan semua tabel: { anggota: [...], simpanan: [...], ... } (referensi stabil selama data tidak berubah)
const selectTables = createSelector(
  names.map((n) => (state: RootState) => state[n].allItems),
  (...lists) => Object.fromEntries(names.map((n, i) => [n, lists[i]])) as Tables,
);

/** Semua tabel dari store. Contoh: const tables = useTables(); tables.anggota */
export const useTables = () => useAppSelector(selectTables);

/** Pengguna yang sedang login (dari /auth/login atau /auth/me). */
export const useUser = () => useAppSelector((s) => s.auth.user);

/** Pengguna login yang pasti ada; dipakai di halaman yang hanya dirender setelah login. */
export const useAuthUser = (): AuthUser => {
  const user = useUser();
  if (!user) throw new Error("Pengguna belum login.");
  return user;
};

/** Cek izin: const can = useCan(); can("anggota.tambah") */
export const useCan = () => {
  const permissions = useAppSelector((s) => s.auth.permissions);
  return (kode: string) => permissions.includes(kode);
};

/** Toast: const toast = useToast(); toast("Berhasil"); toast("Gagal", true); */
export const useToast = () => {
  const dispatch = useAppDispatch();
  return (message: string, error = false) => dispatch(showToast({ message, error }));
};

/** Ambil data dari BE saat halaman dibuka. Contoh: useLoad(["anggota", "simpanan"]) */
export const useLoad = (tables: TableName[]) => {
  const dispatch = useAppDispatch();
  const key = tables.join(",");
  useEffect(() => {
    tables.forEach((t) => {
      const load = fetchers[t]() as ThunkAction<unknown, RootState, unknown, UnknownAction>;
      dispatch(load);
    });
  }, [key]); // eslint-disable-line react-hooks/exhaustive-deps
};
