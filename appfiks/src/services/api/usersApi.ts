import type { ManagedPengguna } from "../../types/cooperative-extra";
import { toPublicId } from "../../utils/identifier";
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
    const res = await apiRequest<any>("/admin/users/query", {
      method: "POST",
      body: { all: true },
    });
    if (Array.isArray(res)) return res;
    if (Array.isArray(res?.data)) return res.data;
    if (Array.isArray(res?.data?.data)) return res.data.data;
    return [];
  },
  get: async (id: string | number): Promise<ManagedPengguna> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(publicId)}`);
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
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(publicId)}`, {
      method: "PUT",
      body: data,
    });
    return (res?.data ?? res) as ManagedPengguna;
  },
  setActive: async (id: string | number, isActive: boolean): Promise<ManagedPengguna> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(publicId)}}/status`.replace("}}/status", "/status"), {
      method: "PATCH",
      body: { isActive },
    });
    return (res?.data ?? res) as ManagedPengguna;
  },
  delete: async (id: string | number): Promise<{ id: string }> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<any>(`/admin/users/${encodeURIComponent(publicId)}`, {
      method: "DELETE",
    });
    return (res?.data ?? res) as { id: string };
  },
};
