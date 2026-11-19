import type { ManagedPengguna } from "../../types/cooperative-extra";
import { apiRequest } from "./client";

export interface CreatePenggunaPayload {
  name: string;
  email: string;
  password?: string;
  role: string;
  status?: "aktif" | "non-aktif";
}

export interface UpdatePenggunaPayload {
  name?: string;
  email?: string;
  password?: string;
  role?: string;
  status?: "aktif" | "non-aktif";
  isActive?: boolean;
}

export const penggunaApi = {
  list: async (): Promise<ManagedPengguna[]> => {
    const res = await apiRequest<any>("/admin/users");
    if (Array.isArray(res)) return res;
    if (Array.isArray(res?.data)) return res.data;
    if (Array.isArray(res?.data?.data)) return res.data.data;
    return [];
  },
  get: async (id: string | number): Promise<ManagedPengguna> => {
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(String(id))}`);
    return (res?.data ?? res) as ManagedPengguna;
  },
  create: async (data: CreatePenggunaPayload): Promise<ManagedPengguna> => {
    const res = await apiRequest<any>("/admin/users", {
      method: "POST",
      body: data,
    });
    return (res?.data ?? res) as ManagedPengguna;
  },
  update: async (id: string | number, data: UpdatePenggunaPayload): Promise<ManagedPengguna> => {
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(String(id))}`, {
      method: "PUT",
      body: data,
    });
    return (res?.data ?? res) as ManagedPengguna;
  },
  setActive: async (id: string | number, isActive: boolean): Promise<ManagedPengguna> => {
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(String(id))}/status`, {
      method: "PATCH",
      body: { isActive },
    });
    return (res?.data ?? res) as ManagedPengguna;
  },
  delete: async (id: string | number): Promise<{ id: string }> => {
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(String(id))}`, {
      method: "DELETE",
    });
    return (res?.data ?? res) as { id: string };
  },
};
