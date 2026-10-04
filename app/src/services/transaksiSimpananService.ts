import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, TransaksiSimpanan } from "@/types";
import { postFinance } from "./transaksiKeuanganService";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const transaksiSimpananService = {
  getAllTransaksiSimpanan: async (): Promise<ApiResponse<TransaksiSimpanan[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/transaksi-simpanan`);
      return response.data;
    } catch (error) {
      console.error("Error fetching transaksi simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
  getTransaksiSimpanan: async (id: Id): Promise<ApiResponse<TransaksiSimpanan>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/transaksi-simpanan/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting transaksi simpanan by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createTransaksiSimpanan: async (data: Payload<TransaksiSimpanan>): Promise<ApiResponse<TransaksiSimpanan>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/transaksi-simpanan`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating transaksi simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
  updateTransaksiSimpanan: async (id: Id, data: Payload<TransaksiSimpanan>): Promise<ApiResponse<TransaksiSimpanan>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/transaksi-simpanan/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating transaksi simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteTransaksiSimpanan: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/transaksi-simpanan/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting transaksi simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default transaksiSimpananService;

// ================================ THUNKS ================================
export const fetchTransaksiSimpanan = createAsyncThunk("fetchTransaksiSimpananThunk", async () => {
  const response = await transaksiSimpananService.getAllTransaksiSimpanan();
  return response.data;
});
export const addTransaksiSimpanan = createAsyncThunk("addTransaksiSimpananThunk", async (data: Payload<TransaksiSimpanan>) => {
  const response = await transaksiSimpananService.createTransaksiSimpanan(data);
  const rec = response.data;
  // Setoran yang selesai otomatis dicatat ke transaksi keuangan (+ kas).
  if (rec.status === "Selesai") {
    await postFinance({
      kode: "SMP-SETOR",
      nominal: Number(rec.nominal),
      deskripsi: "Setoran simpanan",
      jenis_referensi: "transaksi_simpanan",
      id_referensi: rec.id_transaksi_simpanan,
      userId: rec.dicatat_oleh,
    });
  }
  return rec;
});
export const updateTransaksiSimpanan = createAsyncThunk(
  "updateTransaksiSimpananThunk",
  async ({ id, data }: { id: Id; data: Payload<TransaksiSimpanan> }) => {
    const response = await transaksiSimpananService.updateTransaksiSimpanan(id, data);
    return response.data;
  },
);
export const deleteTransaksiSimpanan = createAsyncThunk(
  "deleteTransaksiSimpananThunk",
  async (id: Id) => {
    await transaksiSimpananService.deleteTransaksiSimpanan(id);
    return id;
  },
);

// ================================ SLICE =================================
const initialState: TableState<TransaksiSimpanan> = { allItems: [], loadingAll: false, error: null };
const transaksiSimpananSlice = createSlice({
  name: "transaksi_simpanan",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchTransaksiSimpanan.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchTransaksiSimpanan.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchTransaksiSimpanan.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addTransaksiSimpanan.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateTransaksiSimpanan.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_transaksi_simpanan === action.payload.id_transaksi_simpanan,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteTransaksiSimpanan.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_transaksi_simpanan !== action.payload);
      });
  },
});

export const transaksiSimpananReducer = transaksiSimpananSlice.reducer;
