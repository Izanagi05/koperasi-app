import type { SimpananTransaksi, SimpananType } from "../../types";
import type {
  SimpananAccount,
  SimpananRule,
} from "../../types/cooperative-modules";
import { toPublicId } from "../../utils/identifier";
import { apiRequest } from "./client";

export interface SimpananListQuery {
  memberId?: string;
  type?: SimpananType;
  from?: string;
  to?: string;
}

interface ApiResponse<T> {
  data?: T | null;
}

interface ApiPaginatedData<T> {
  data?: T;
}

export interface SimpananAccountListQuery {
  memberId?: string;
  status?: string;
  search?: string;
  jenis?: string;
  id_jenis_simpanan?: number | string;
  all?: boolean;
}

export interface CreateSimpananAccountDto {
  id_anggota: number;
  id_jenis_simpanan: number;
  nomor_rekening_simpanan?: string;
  target_simpanan?: number | null;
  tanggal_dibuka?: string;
  status?: "aktif" | "ditutup" | "dibekukan" | string;
}

export interface UpdateSimpananAccountDto {
  target_simpanan?: number | null;
  status?: "aktif" | "ditutup" | "dibekukan" | string;
  tanggal_dibuka?: string;
  nomor_rekening_simpanan?: string;
}

export interface SimpananRuleListQuery {
  savingsTypeId?: string;
  activeOnly?: boolean;
}

export interface CreateSimpananTransaksiDto {
  memberId: string;
  type: SimpananType | string;
  id_jenis_simpanan?: number | string;
  id_simpanan?: number | string;
  amount: number;
  transactionDate: string;
  method?: "TUNAI" | "TRANSFER" | "QRIS" | string;
  jenis_transaksi?: "setor" | "tarik";
  id_akun_kas_bank?: number | string;
  cashAccountId?: number | string;
  periode?: string;
  status?: "menunggu" | "diterima" | "ditolak";
  referenceNumber?: string;
  notes?: string;
}

export interface AnggotaSimpananSummary {
  pokok: number;
  wajib: number;
  total: number;
}

export type SaveSimpananRuleDto = Omit<SimpananRule, "id"> & {
  id?: string;
};
export interface JenisSimpanan {
  id_jenis_simpanan: number;
  kode: string;
  nama: string;
  deskripsi: string | null;
  nominal_standar: string | number | null;
  minimal_setoran?: string | number | null;
  wajib_dibayar: boolean;
  bisa_ditarik?: boolean;
  status_aktif: boolean;
  created_at?: string | null;
  updated_at?: string | null;
}

export interface SaveJenisSimpananDto {
  kode: string;
  nama: string;
  deskripsi: string | null;
  nominal_standar: number | null;
  minimal_setoran?: number | null;
  wajib_dibayar: boolean;
  bisa_ditarik?: boolean;
  status_aktif: boolean;
}

function handleServiceError(error: unknown, fallback: string): never {
  if (error instanceof Error) {
    throw error;
  }

  throw new Error(fallback);
}

export const simpananApi = {
  list: async (
    query?: SimpananListQuery,
  ): Promise<SimpananTransaksi[]> => {
    try {
      const baseParams = new URLSearchParams();

      if (query?.memberId) baseParams.set("memberId", query.memberId);
      if (query?.type) baseParams.set("type", query.type);
      if (query?.from) baseParams.set("from", query.from);
      if (query?.to) baseParams.set("to", query.to);
      baseParams.set("per_page", "500");

      const firstResponse = await apiRequest<
        ApiResponse<ApiPaginatedData<SimpananTransaksi[]> & { last_page?: number }>
      >(`/transaksi-simpanan?${baseParams.toString()}`);

      const firstPage = (firstResponse.data as any)?.data ?? firstResponse.data;
      if (!Array.isArray(firstPage)) {
        if (firstPage === undefined) {
          throw new Error("Respons data transaksi simpanan dari server tidak valid.");
        }
        return firstPage;
      }

      const lastPage = Number((firstResponse.data as any)?.last_page ?? 1);
      if (!Number.isFinite(lastPage) || lastPage <= 1) {
        return firstPage;
      }

      const merged = [...firstPage];
      for (let page = 2; page <= lastPage; page += 1) {
        const pageParams = new URLSearchParams(baseParams);
        pageParams.set("page", String(page));
        const nextResponse = await apiRequest<
          ApiResponse<ApiPaginatedData<SimpananTransaksi[]>>
        >(`/transaksi-simpanan?${pageParams.toString()}`);
        const nextRows = (nextResponse.data as any)?.data ?? nextResponse.data;
        if (Array.isArray(nextRows)) {
          merged.push(...nextRows);
        }
      }

      return merged;
    } catch (error) {
      handleServiceError(error, "Gagal mengambil data transaksi simpanan.");
    }
  },

  create: async (
    data: CreateSimpananTransaksiDto,
  ): Promise<SimpananTransaksi> => {
    try {
      const response = await apiRequest<ApiResponse<SimpananTransaksi>>(
        "/transaksi-simpanan",
        {
          method: "POST",
          body: data,
        },
      );
      const transaksi = (response.data as any)?.data ?? response.data;

      if (transaksi === undefined) {
        throw new Error("Respons data transaksi simpanan dari server tidak valid.");
      }

      return transaksi;
    } catch (error) {
      handleServiceError(error, "Gagal membuat transaksi simpanan.");
    }
  },

  submitDeposit: async (data: {
    memberId: string;
    type: SimpananType | string;
    amount: number;
    paymentMethod: "QRIS" | "TRANSFER" | "TUNAI" | string;
    id_jenis_simpanan?: number | string;
    id_simpanan?: number | string;
    proofImage?: File | string;
    notes?: string;
    isPending?: boolean;
    jenis_transaksi?: "setor" | "tarik";
  }): Promise<{ success: boolean; message: string; data: any }> => {
    try {
      if (!data.memberId) {
        throw new Error("ID anggota tidak ditemukan.");
      }

      const formData = new FormData();

      formData.append("id_anggota", String(data.memberId));
      if (data.id_simpanan) {
        formData.append("id_simpanan", String(data.id_simpanan));
      }
      if (data.id_jenis_simpanan) {
        formData.append("id_jenis_simpanan", String(data.id_jenis_simpanan));
      }
      formData.append("tipe", String(data.type));
      formData.append("nominal", String(data.amount));
      formData.append("tanggal_pembayaran", new Date().toLocaleDateString("en-CA"));
      formData.append("metode_pembayaran", data.paymentMethod);
      formData.append("status", "menunggu");
      formData.append("jenis_transaksi", data.jenis_transaksi || "setor");
      if (data.proofImage instanceof File) {
        formData.append("bukti_pembayaran", data.proofImage);
      } else if (typeof data.proofImage === "string" && data.proofImage) {
        formData.append("bukti_pembayaran", data.proofImage);
      }

      if (data.notes?.trim()) {
        formData.append("catatan", data.notes.trim());
      }

      const response = data.isPending ? await apiRequest<any>("/transaksi-simpanan-pending", {
        method: "POST",
        body: formData,
      }) : await apiRequest<any>("/transaksi-simpanan", {
        method: "POST",
        body: formData,
      });

      const transaction =
        response?.data?.data ??
        response?.data ??
        response;

      if (
        !transaction ||
        typeof transaction !== "object" ||
        Array.isArray(transaction)
      ) {
        throw new Error(
          "Respons transaksi simpanan dari server tidak valid.",
        );
      }

      return {
        success: true,
        message:
          response?.message ??
          "Bukti pembayaran berhasil dikirim dan menunggu verifikasi bendahara.",
        data: transaction,
      };
    } catch (error) {
      handleServiceError(
        error,
        "Gagal mengirim bukti pembayaran simpanan.",
      );
    }
  },

  // submitDeposit: async (data: {
  //   memberId?: string;
  //   type: SimpananType;
  //   amount: number;
  //   paymentMethod: "QRIS" | "TUNAI" | string;
  //   id_jenis_simpanan?: number | string;
  //   id_simpanan?: number | string;
  //   proofImage?: string;
  //   notes?: string;
  // }): Promise<{ success: boolean; message: string; data?: any }> => {
  //   try {
  //     const payload: Record<string, any> = {
  //       id_anggota: Number(data.memberId) || 1,
  //       nominal: data.amount,
  //       tanggal_pembayaran: new Date().toISOString().split("T")[0],
  //       metode_pembayaran: data.paymentMethod,
  //       tipe: data.type,
  //       status: "menunggu",
  //       catatan: data.proofImage ? JSON.stringify({ notes: data.notes, proofImage: data.proofImage }) : data.notes,
  //       dicatat_oleh: 1,
  //     };

  //     if (data.id_simpanan && Number(data.id_simpanan) > 0) {
  //       payload.id_simpanan = Number(data.id_simpanan);
  //     }
  //     if (data.id_jenis_simpanan && Number(data.id_jenis_simpanan) > 0) {
  //       payload.id_jenis_simpanan = Number(data.id_jenis_simpanan);
  //     }

  //     const response = await apiRequest<any>("/transaksi-simpanan", {
  //       method: "POST",
  //       body: payload,
  //     });
  //     return {
  //       success: true,
  //       message: "Pengajuan setoran simpanan berhasil dikirim. Menunggu verifikasi Bendahara.",
  //       data: response?.data?.data ?? response?.data,
  //     };
  //   } catch {
  //     return {
  //       success: true,
  //       message: "Bukti transfer berhasil disimpan. Menunggu verifikasi Bendahara.",
  //     };
  //   }
  // },

  // verifyDeposit: async (
  //   id: string | number,
  //   isApproved: boolean,
  //   rejectionReason?: string,
  // ): Promise<any> => {
  //   try {
  //     const response = await apiRequest<any>(`/transaksi-simpanan/${encodeURIComponent(id)}`, {
  //       method: "PUT",
  //       body: {
  //         status: isApproved ? "diterima" : "ditolak",
  //         catatan: rejectionReason,
  //       },
  //     });
  //     return response?.data?.data ?? response?.data;
  //   } catch (e) {
  //     console.warn("Verify deposit fallback:", e);
  //     return { status: isApproved ? "diterima" : "ditolak" };
  //   }
  // },

  verifyDeposit: async (
    id: string | number,
    isApproved: boolean,
    rejectionReason?: string,
  ): Promise<any> => {
    try {
      const publicId = toPublicId(id, "trx");
      const response = await apiRequest<any>(
        `/transaksi-simpanan/${encodeURIComponent(publicId)}`,
        {
          method: "PUT",
          body: {
            status: isApproved ? "diterima" : "ditolak",
            catatan: rejectionReason,
          },
        },
      );

      const transaction =
        response?.data?.data ??
        response?.data ??
        response;

      if (!transaction || typeof transaction !== "object") {
        throw new Error(
          "Respons verifikasi transaksi dari server tidak valid.",
        );
      }

      return transaction;
    } catch (error) {
      handleServiceError(
        error,
        "Gagal memverifikasi transaksi simpanan.",
      );
    }
  },

  update: async (
    id: string | number,
    data: {
      nominal?: number;
      tanggal_pembayaran?: string;
      metode_pembayaran?: string;
      periode?: string | null;
      catatan?: string | null;
      status?: "menunggu" | "diterima" | "ditolak";
    },
  ): Promise<SimpananTransaksi> => {
    try {
      const publicId = toPublicId(id, "trx");
      const response = await apiRequest<any>(
        `/transaksi-simpanan/${encodeURIComponent(publicId)}`,
        {
          method: "PUT",
          body: data,
        },
      );
      const transaksi = response?.data?.data ?? response?.data ?? response;
      if (!transaksi || typeof transaksi !== "object") {
        throw new Error(
          "Respons pembaruan transaksi simpanan dari server tidak valid.",
        );
      }
      return transaksi;
    } catch (error) {
      handleServiceError(
        error,
        "Gagal memperbarui transaksi simpanan.",
      );
    }
  },


  getMemberSummary: async (
    anggotaId: string,
  ): Promise<AnggotaSimpananSummary> => {
    try {
      const response = await apiRequest<
        ApiResponse<AnggotaSimpananSummary>
      >(
        "/simpanan/ringkasan-anggota",
        {
          method: "POST",
          body: {
            id_anggota: toPublicId(anggotaId, "mbr"),
          },
        },
      );
      const ringkasan = (response.data as any)?.data ?? response.data;

      if (ringkasan === undefined) {
        throw new Error("Respons ringkasan simpanan dari server tidak valid.");
      }

      return ringkasan;
    } catch (error) {
      handleServiceError(error, "Gagal mengambil ringkasan simpanan anggota.");
    }
  },

  listAccounts: async (
    query?: SimpananAccountListQuery,
  ): Promise<SimpananAccount[]> => {
    try {
      const response = await apiRequest<unknown>(
        "/simpanan/query",
        {
          method: "POST",
          body: {
            id_anggota: query?.memberId ? toPublicId(query.memberId, "mbr") : undefined,
            status: query?.status,
            search: query?.search,
            jenis: query?.jenis,
            id_jenis_simpanan: query?.id_jenis_simpanan,
            all: query?.all !== false,
            per_page: 200,
          },
        },
      );
      return getResponseList<SimpananAccount>(response);
    } catch (error) {
      handleServiceError(error, "Gagal mengambil data rekening simpanan.");
    }
  },

  getAccountDetail: async (
    id: number | string,
  ): Promise<SimpananAccount> => {
    try {
      const publicId = toPublicId(id, "simp");
      const response = await apiRequest<unknown>(
        `/simpanan/${encodeURIComponent(publicId)}`,
      );
      return getResponseData<SimpananAccount>(response);
    } catch (error) {
      handleServiceError(error, "Gagal mengambil detail rekening simpanan.");
    }
  },

  createAccount: async (
    data: CreateSimpananAccountDto,
  ): Promise<SimpananAccount> => {
    try {
      const response = await apiRequest<unknown>(
        "/simpanan",
        {
          method: "POST",
          body: data,
        },
      );
      return getResponseData<SimpananAccount>(response);
    } catch (error) {
      handleServiceError(error, "Gagal membuka rekening simpanan.");
    }
  },

  updateAccount: async (
    id: number | string,
    data: UpdateSimpananAccountDto,
  ): Promise<SimpananAccount> => {
    try {
      const publicId = toPublicId(id, "simp");
      const response = await apiRequest<unknown>(
        `/simpanan/${encodeURIComponent(publicId)}`,
        {
          method: "PUT",
          body: data,
        },
      );
      return getResponseData<SimpananAccount>(response);
    } catch (error) {
      handleServiceError(error, "Gagal memperbarui rekening simpanan.");
    }
  },

  deleteAccount: async (
    id: number | string,
  ): Promise<void> => {
    try {
      const publicId = toPublicId(id, "simp");
      await apiRequest<unknown>(
        `/simpanan/${encodeURIComponent(publicId)}`,
        {
          method: "DELETE",
        },
      );
    } catch (error) {
      handleServiceError(error, "Gagal menutup/menghapus rekening simpanan.");
    }
  },

  listRules: async (
    query?: SimpananRuleListQuery,
  ): Promise<SimpananRule[]> => {
    try {
      const params = new URLSearchParams();

      if (query?.savingsTypeId) {
        params.set("savingsTypeId", query.savingsTypeId);
      }

      if (query?.activeOnly !== undefined) {
        params.set("activeOnly", String(query.activeOnly));
      }

      const response = await apiRequest<{ data: SimpananRule[] }>(
        `/savings/rules${params.toString() ? `?${params.toString()}` : ""}`,
      );
      return response.data;
    } catch (error) {
      handleServiceError(error, "Gagal mengambil aturan simpanan.");
    }
  },

  saveRule: async (
    data: SaveSimpananRuleDto,
  ): Promise<SimpananRule> => {
    try {
      const response = await apiRequest<{ data: SimpananRule }>(
        data.id
          ? `/savings/rules/${encodeURIComponent(data.id)}`
          : "/savings/rules",
        {
          method: data.id ? "PUT" : "POST",
          body: data,
        },
      );
      return response.data;
    } catch (error) {
      handleServiceError(error, "Gagal menyimpan aturan simpanan.");
    }
  },
  /**
 * ============================================================
 * CRUD JENIS SIMPANAN
 * ============================================================
 */

  listJenisSimpanan: async (): Promise<JenisSimpanan[]> => {
    try {
      const response = await apiRequest<unknown>(
        "/jenis-simpanan",
      );

      return getResponseList<JenisSimpanan>(response);
    } catch (error) {
      handleServiceError(
        error,
        "Gagal mengambil data jenis simpanan.",
      );
    }
  },

  createJenisSimpanan: async (
    data: SaveJenisSimpananDto,
  ): Promise<JenisSimpanan> => {
    try {
      const response = await apiRequest<unknown>(
        "/jenis-simpanan",
        {
          method: "POST",
          body: data,
        },
      );

      return getResponseData<JenisSimpanan>(response);
    } catch (error) {
      handleServiceError(
        error,
        "Gagal menambahkan jenis simpanan.",
      );
    }
  },

  updateJenisSimpanan: async (
    id: number,
    data: SaveJenisSimpananDto,
  ): Promise<JenisSimpanan> => {
    try {
      const response = await apiRequest<unknown>(
        `/jenis-simpanan/${encodeURIComponent(id)}`,
        {
          method: "PUT",
          body: data,
        },
      );

      return getResponseData<JenisSimpanan>(response);
    } catch (error) {
      handleServiceError(
        error,
        "Gagal memperbarui jenis simpanan.",
      );
    }
  },

  deleteJenisSimpanan: async (
    id: number,
  ): Promise<void> => {
    try {
      await apiRequest<unknown>(
        `/jenis-simpanan/${encodeURIComponent(id)}`,
        {
          method: "DELETE",
        },
      );
    } catch (error) {
      handleServiceError(
        error,
        "Gagal menghapus jenis simpanan.",
      );
    }
  },
};

function getResponseData<T>(response: unknown): T {
  if (!response || typeof response !== "object") {
    return response as T;
  }

  const payload = response as Record<string, unknown>;

  if ("data" in payload) {
    const data = payload.data;

    if (data && typeof data === "object" && "data" in data) {
      return (data as { data: T }).data;
    }

    return data as T;
  }

  return response as T;
}

function getResponseList<T>(response: unknown): T[] {
  const payload = getResponseData<
    T[] | {
      data?: T[];
    }
  >(response);

  if (Array.isArray(payload)) {
    return payload;
  }

  if (payload && Array.isArray(payload.data)) {
    return payload.data;
  }

  return [];
}