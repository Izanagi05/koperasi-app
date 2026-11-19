import type { ManagedPengguna } from "../../types/cooperative-extra";
import type { PenggunaRole } from "../../types";
import { apiRequest } from "./client";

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
    return (res as { data: ManagedPengguna }).data;
  }
  return res as ManagedPengguna;
}

export const penggunaApi = {
  list: async (): Promise<ManagedPengguna[]> => {
    const res = await apiRequest<unknown>("/admin/users", {
      noCache: true,
      skipCache: true,
    });
    return unwrapUsersList(res);
  },

  setActive: async (id: string, isActive: boolean): Promise<ManagedPengguna> => {
    const res = await apiRequest<unknown>(
      `/admin/users/${encodeURIComponent(id)}/status`,
      {
        method: "PATCH",
        body: { isActive },
      },
    );
    return unwrapSingleUser(res);
  },

  setRole: async (id: string, role: PenggunaRole): Promise<ManagedPengguna> => {
    const res = await apiRequest<unknown>(
      `/admin/users/${encodeURIComponent(id)}/role`,
      {
        method: "PATCH",
        body: { role },
      },
    );
    return unwrapSingleUser(res);
  },
};
