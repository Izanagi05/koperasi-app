import { apiRequest } from "./client";

export interface SystemSettingItem {
  id_pengaturan: number;
  kunci_pengaturan: string;
  nilai_pengaturan: string | null;
  tipe_nilai: "teks" | "angka" | "boolean" | "json" | string;
  deskripsi: string | null;
  diperbarui_oleh?: number | null;
  created_at?: string;
  updated_at?: string;
}

export interface LevelSimpananRule {
  level: number;
  batas_simpanan_pokok: number;
  label: string;
  deskripsi: string;
}

export interface PaymentQrisInfo {
  nama_bank: string;
  nomor_rekening: string;
  atas_nama: string;
  qris_image_url: string;
  has_custom_qris: boolean;
  qris_download_url: string;
}

interface ApiResponse<T> {
  message?: string;
  status?: boolean;
  data: T;
  error?: string | null;
}

interface PaginatedData<T> {
  data: T[];
  current_page?: number;
  total?: number;
}

export const pengaturanApi = {
  list: async (perPage = 100): Promise<SystemSettingItem[]> => {
    const response = await apiRequest<ApiResponse<PaginatedData<SystemSettingItem>>>(
      `/pengaturan-sistem?per_page=${perPage}`
    );
    return response.data?.data ?? [];
  },

  getByKey: async (key: string): Promise<SystemSettingItem> => {
    const response = await apiRequest<ApiResponse<SystemSettingItem>>(
      `/pengaturan-sistem/kunci/${key}`
    );
    return response.data;
  },

  update: async (
    id: number,
    payload: {
      kunci_pengaturan?: string;
      nilai_pengaturan?: string | number | boolean | object | null;
      tipe_nilai?: string;
      deskripsi?: string;
    }
  ): Promise<SystemSettingItem> => {
    const response = await apiRequest<ApiResponse<SystemSettingItem>>(
      `/pengaturan-sistem/${id}`,
      {
        method: "PUT",
        body: JSON.stringify(payload),
      }
    );
    return response.data;
  },

  batchUpdate: async (
    settings: Array<{
      kunci_pengaturan: string;
      nilai_pengaturan?: string | number | boolean | object | null;
      tipe_nilai?: string;
      deskripsi?: string;
    }>
  ): Promise<SystemSettingItem[]> => {
    const response = await apiRequest<ApiResponse<SystemSettingItem[]>>(
      "/pengaturan-sistem/batch",
      {
        method: "PUT",
        body: JSON.stringify({ settings }),
      }
    );
    return response.data;
  },

  getPembayaranQris: async (): Promise<PaymentQrisInfo> => {
    const response = await apiRequest<ApiResponse<PaymentQrisInfo>>(
      "/pengaturan-pembayaran"
    );
    return response.data;
  },

  uploadQris: async (
    file: File
  ): Promise<{ relative_url: string; qris_image_url: string; qris_download_url: string }> => {
    const formData = new FormData();
    formData.append("image", file);

    const response = await apiRequest<
      ApiResponse<{ relative_url: string; qris_image_url: string; qris_download_url: string }>
    >("/pengaturan-sistem/upload-qris", {
      method: "POST",
      body: formData,
    });
    return response.data;
  },

  savePembayaranInfo: async (info: {
    nama_bank: string;
    nomor_rekening: string;
    atas_nama: string;
    qris_image_url?: string;
  }): Promise<SystemSettingItem[]> => {
    const payload = [
      {
        kunci_pengaturan: "pembayaran.nama_bank",
        nilai_pengaturan: info.nama_bank,
        tipe_nilai: "teks",
        deskripsi: "Nama Bank Penampungan Koperasi Resmi",
      },
      {
        kunci_pengaturan: "pembayaran.nomor_rekening",
        nilai_pengaturan: info.nomor_rekening,
        tipe_nilai: "teks",
        deskripsi: "Nomor Rekening Bank Penampungan Koperasi",
      },
      {
        kunci_pengaturan: "pembayaran.atas_nama",
        nilai_pengaturan: info.atas_nama,
        tipe_nilai: "teks",
        deskripsi: "Atas Nama Pemilik Rekening Bank Koperasi",
      },
    ];

    if (info.qris_image_url) {
      payload.push({
        kunci_pengaturan: "pembayaran.qris_image_url",
        nilai_pengaturan: info.qris_image_url,
        tipe_nilai: "gambar",
        deskripsi: "URL Berkas Gambar QRIS Universal Resmi Koperasi",
      });
    }

    return pengaturanApi.batchUpdate(payload);
  },
};
