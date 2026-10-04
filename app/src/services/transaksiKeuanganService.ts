import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, TransaksiKeuangan } from "@/types";
import jenisTransaksiService from "./jenisTransaksiService";
import transaksiKasService from "./transaksiKasService";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const transaksiKeuanganService = {
  getAllTransaksiKeuangan: async (): Promise<ApiResponse<TransaksiKeuangan[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/transaksi-keuangan`);
      return response.data;
    } catch (error) {
      console.error("Error fetching transaksi keuangan:", error);
      throw new Error(errMsg(error));
    }
  },
  getTransaksiKeuangan: async (id: Id): Promise<ApiResponse<TransaksiKeuangan>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/transaksi-keuangan/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting transaksi keuangan by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createTransaksiKeuangan: async (data: Payload<TransaksiKeuangan>): Promise<ApiResponse<TransaksiKeuangan>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/transaksi-keuangan`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating transaksi keuangan:", error);
      throw new Error(errMsg(error));
    }
  },
  updateTransaksiKeuangan: async (id: Id, data: Payload<TransaksiKeuangan>): Promise<ApiResponse<TransaksiKeuangan>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/transaksi-keuangan/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating transaksi keuangan:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteTransaksiKeuangan: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/transaksi-keuangan/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting transaksi keuangan:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default transaksiKeuanganService;

/**
 * Membuat transaksi_keuangan (+ transaksi_kas bila jenisnya mempengaruhi kas).
 * Dipakai service lain (simpanan, pencairan, pembayaran). Idealnya dipindah ke BE.
 */
export interface PostFinanceArgs {
  kode: string;
  nominal: number;
  deskripsi: string;
  jenis_referensi: string;
  id_referensi: Id;
  userId: Id;
}
export const postFinance = async ({
  kode,
  nominal,
  deskripsi,
  jenis_referensi,
  id_referensi,
  userId,
}: PostFinanceArgs): Promise<TransaksiKeuangan | null> => {
  const daftarJenis = (await jenisTransaksiService.getAllJenisTransaksi()).data;
  const jenis = daftarJenis.find((j) => j.kode === kode);
  if (!jenis) return null;

  const tanggal = new Date().toISOString().slice(0, 10);
  const trx = (
    await transaksiKeuanganService.createTransaksiKeuangan({
      id_jenis_transaksi: jenis.id_jenis_transaksi,
      nominal,
      tanggal_transaksi: tanggal,
      deskripsi,
      jenis_referensi,
      id_referensi,
      dicatat_oleh: userId,
      status: "Selesai",
    })
  ).data;

  if (jenis.mempengaruhi_kas) {
    await transaksiKasService.createTransaksiKas({
      id_transaksi_keuangan: trx.id_transaksi_keuangan,
      jenis: jenis.arah_transaksi,
      nominal,
      tanggal_transaksi: tanggal,
      catatan: deskripsi,
    });
  }
  return trx;
};

// ================================ THUNKS ================================
export const fetchTransaksiKeuangan = createAsyncThunk("fetchTransaksiKeuanganThunk", async () => {
  const response = await transaksiKeuanganService.getAllTransaksiKeuangan();
  return response.data;
});
export const addTransaksiKeuangan = createAsyncThunk("addTransaksiKeuanganThunk", async (data: Payload<TransaksiKeuangan>) => {
  const response = await transaksiKeuanganService.createTransaksiKeuangan(data);
  const rec = response.data;
  if (rec.status === "Selesai") {
    const jenis = (await jenisTransaksiService.getJenisTransaksi(rec.id_jenis_transaksi)).data;
    if (jenis.mempengaruhi_kas) {
      await transaksiKasService.createTransaksiKas({
        id_transaksi_keuangan: rec.id_transaksi_keuangan,
        jenis: jenis.arah_transaksi,
        nominal: rec.nominal,
        tanggal_transaksi: rec.tanggal_transaksi,
        catatan: rec.deskripsi,
      });
    }
  }
  return rec;
});
export const updateTransaksiKeuangan = createAsyncThunk(
  "updateTransaksiKeuanganThunk",
  async ({ id, data }: { id: Id; data: Payload<TransaksiKeuangan> }) => {
    const response = await transaksiKeuanganService.updateTransaksiKeuangan(id, data);
    return response.data;
  },
);
export const deleteTransaksiKeuangan = createAsyncThunk(
  "deleteTransaksiKeuanganThunk",
  async (id: Id) => {
    await transaksiKeuanganService.deleteTransaksiKeuangan(id);
    return id;
  },
);

// ================================ SLICE =================================
const initialState: TableState<TransaksiKeuangan> = { allItems: [], loadingAll: false, error: null };
const transaksiKeuanganSlice = createSlice({
  name: "transaksi_keuangan",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchTransaksiKeuangan.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchTransaksiKeuangan.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchTransaksiKeuangan.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addTransaksiKeuangan.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateTransaksiKeuangan.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_transaksi_keuangan === action.payload.id_transaksi_keuangan,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteTransaksiKeuangan.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_transaksi_keuangan !== action.payload);
      });
  },
});

export const transaksiKeuanganReducer = transaksiKeuanganSlice.reducer;
