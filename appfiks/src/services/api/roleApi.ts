import { apiRequest } from "./client";

export interface RoleItem {
  id_peran: number;
  nama: string;
  deskripsi?: string | null;
  users_count?: number;
  created_at?: string;
  updated_at?: string;
}

export interface CreateRolePayload {
  nama: string;
  deskripsi?: string;
}

export interface UpdateRolePayload {
  nama?: string;
  deskripsi?: string;
}

export const roleApi = {
  list: async (): Promise<RoleItem[]> => {
    const res = await apiRequest<any>("/peran?all=1");
    if (Array.isArray(res)) return res;
    if (Array.isArray(res?.data)) return res.data;
    if (Array.isArray(res?.data?.data)) return res.data.data;
    return [];
  },
  get: async (id: number | string): Promise<RoleItem> => {
    const res = await apiRequest<any>(`/peran/${encodeURIComponent(String(id))}`);
    return (res?.data ?? res) as RoleItem;
  },
  create: async (data: CreateRolePayload): Promise<RoleItem> => {
    const res = await apiRequest<any>("/peran", {
      method: "POST",
      body: data,
    });
    return (res?.data ?? res) as RoleItem;
  },
  update: async (id: number | string, data: UpdateRolePayload): Promise<RoleItem> => {
    const res = await apiRequest<any>(`/peran/${encodeURIComponent(String(id))}`, {
      method: "PUT",
      body: data,
    });
    return (res?.data ?? res) as RoleItem;
  },
  delete: async (id: number | string): Promise<{ id_peran: number }> => {
    const res = await apiRequest<any>(`/peran/${encodeURIComponent(String(id))}`, {
      method: "DELETE",
    });
    return (res?.data ?? res) as { id_peran: number };
  },
};
