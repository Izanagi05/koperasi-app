import type { ManagedPengguna } from "../../types/cooperative-extra";
import type { PenggunaRole } from "../../types";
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

function unwrapUsersList(res: unknown): ManagedPengguna[] {
  if (Array.isArray(res)) return res as ManagedPengguna[];
  if (res && typeof res === "object" && "data" in res) {
    const inner = (res as { data?: unknown }).data;
    if (Array.isArray(inner)) return inner as ManagedPengguna[];
    if (inner && typeof inner === "object" && "data" in inner) {
      const deep = (inner as { data?: unknown }).data;
      if (Array.isArray(deep)) return deep as ManagedPengguna[];
    }
  }
  return [];
}

function unwrapSingleUser(res: unknown): ManagedPengguna {
  if (res && typeof res === "object" && "data" in res) {
    const inner = (res as { data?: unknown }).data;
    if (inner && typeof inner === "object") {
      return inner as ManagedPengguna;
    }
    return (res as { data: ManagedPengguna }).data;
  }
  return res as ManagedPengguna;
}

export const penggunaApi = {
  list: async (): Promise<ManagedPengguna[]> => {
    try {
      const res = await apiRequest<unknown>("/admin/users/query", {
        method: "POST",
        body: { all: true },
        noCache: true,
        skipCache: true,
      });
      return unwrapUsersList(res);
    } catch {
      const fallbackRes = await apiRequest<unknown>("/admin/users", {
        noCache: true,
        skipCache: true,
      });
      return unwrapUsersList(fallbackRes);
    }
  },

  get: async (id: string | number): Promise<ManagedPengguna> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<unknown>(`/admin/users/${encodeURIComponent(publicId)}`);
    return unwrapSingleUser(res);
  },

  create: async (data: CreatePenggunaPayload): Promise<ManagedPengguna> => {
    const res = await apiRequest<unknown>("/admin/users", {
      method: "POST",
      body: data,
    });
    return unwrapSingleUser(res);
  },

  update: async (id: string | number, data: UpdatePenggunaPayload): Promise<ManagedPengguna> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<unknown>(`/admin/users/${encodeURIComponent(publicId)}`, {
      method: "PUT",
      body: data,
    });
    return unwrapSingleUser(res);
  },

  setActive: async (id: string | number, isActive: boolean): Promise<ManagedPengguna> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<unknown>(`/admin/users/${encodeURIComponent(publicId)}/status`, {
      method: "PATCH",
      body: { isActive },
    });
    return unwrapSingleUser(res);
  },

  setRole: async (id: string | number, role: PenggunaRole | string): Promise<ManagedPengguna> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<unknown>(`/admin/users/${encodeURIComponent(publicId)}/role`, {
      method: "PATCH",
      body: { role },
    });
    return unwrapSingleUser(res);
  },

  delete: async (id: string | number): Promise<{ id: string }> => {
    const publicId = toPublicId(id, "usr");
    const res = await apiRequest<unknown>(`/admin/users/${encodeURIComponent(publicId)}`, {
      method: "DELETE",
    });
    return (res as { data?: { id: string } })?.data ?? { id: String(id) };
  },
};
