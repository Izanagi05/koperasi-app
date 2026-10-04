import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, PersetujuanPinjaman, Pinjaman } from "@/types";

export interface SubmitPersetujuanArgs {
  loan: Pinjaman;
  keputusan: string; // "Disetujui" | "Ditolak" | "Ditunda" (menjadi status pinjaman)
  catatan: string | null;
  userId: Id;
}
import pinjamanService, { fetchPinjaman } from "./pinjamanService";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const persetujuanPinjamanService = {
  getAllPersetujuanPinjaman: async (): Promise<ApiResponse<PersetujuanPinjaman[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/persetujuan-pinjaman`);
      return response.data;
    } catch (error) {
      console.error("Error fetching persetujuan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  getPersetujuanPinjaman: async (id: Id): Promise<ApiResponse<PersetujuanPinjaman>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/persetujuan-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting persetujuan pinjaman by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPersetujuanPinjaman: async (data: Payload<PersetujuanPinjaman>): Promise<ApiResponse<PersetujuanPinjaman>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/persetujuan-pinjaman`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating persetujuan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePersetujuanPinjaman: async (id: Id, data: Payload<PersetujuanPinjaman>): Promise<ApiResponse<PersetujuanPinjaman>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/persetujuan-pinjaman/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating persetujuan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePersetujuanPinjaman: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/persetujuan-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting persetujuan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default persetujuanPinjamanService;

// ================================ THUNKS ================================
export const fetchPersetujuanPinjaman = createAsyncThunk(
  "fetchPersetujuanPinjamanThunk",
  async () => {
    const response = await persetujuanPinjamanService.getAllPersetujuanPinjaman();
    return response.data;
  },
);

/** Catat keputusan persetujuan + ubah status pinjaman. */
export const submitPersetujuan = createAsyncThunk(
  "submitPersetujuanThunk",
  async ({ loan, keputusan, catatan, userId }: SubmitPersetujuanArgs, { dispatch }) => {
    const riwayat = (await persetujuanPinjamanService.getAllPersetujuanPinjaman()).data;
    const tahap = riwayat.filter((x) => x.id_pinjaman === loan.id_pinjaman).length + 1;
    const response = await persetujuanPinjamanService.createPersetujuanPinjaman({
      id_pinjaman: loan.id_pinjaman,
      tahap,
      id_penyetuju: userId,
      keputusan,
      catatan,
      disetujui_pada: new Date().toISOString(),
    });
    await pinjamanService.updatePinjaman(loan.id_pinjaman, {
      status: keputusan,
      diubah_oleh: userId,
      ...(keputusan === "Disetujui" ? { disetujui_pada: new Date().toISOString() } : {}),
    });
    await dispatch(fetchPinjaman()); // segarkan antrean pengajuan
    return response.data;
  },
);

// ================================ SLICE =================================
const initialState: TableState<PersetujuanPinjaman> = { allItems: [], loadingAll: false, error: null };
const persetujuanPinjamanSlice = createSlice({
  name: "persetujuan_pinjaman",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPersetujuanPinjaman.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPersetujuanPinjaman.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPersetujuanPinjaman.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(submitPersetujuan.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      });
  },
});

export const persetujuanPinjamanReducer = persetujuanPinjamanSlice.reducer;
