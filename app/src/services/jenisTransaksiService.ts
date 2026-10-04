import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, JenisTransaksiKeuangan } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const jenisTransaksiService = {
  getAllJenisTransaksi: async (): Promise<ApiResponse<JenisTransaksiKeuangan[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/jenis-transaksi`);
      return response.data;
    } catch (error) {
      console.error("Error fetching jenis transaksi:", error);
      throw new Error(errMsg(error));
    }
  },
  getJenisTransaksi: async (id: Id): Promise<ApiResponse<JenisTransaksiKeuangan>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/jenis-transaksi/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting jenis transaksi by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createJenisTransaksi: async (data: Payload<JenisTransaksiKeuangan>): Promise<ApiResponse<JenisTransaksiKeuangan>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/jenis-transaksi`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating jenis transaksi:", error);
      throw new Error(errMsg(error));
    }
  },
  updateJenisTransaksi: async (id: Id, data: Payload<JenisTransaksiKeuangan>): Promise<ApiResponse<JenisTransaksiKeuangan>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/jenis-transaksi/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating jenis transaksi:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteJenisTransaksi: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/jenis-transaksi/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting jenis transaksi:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default jenisTransaksiService;

// ================================ THUNKS ================================
export const fetchJenisTransaksi = createAsyncThunk("fetchJenisTransaksiThunk", async () => {
  const response = await jenisTransaksiService.getAllJenisTransaksi();
  return response.data;
});
export const addJenisTransaksi = createAsyncThunk("addJenisTransaksiThunk", async (data: Payload<JenisTransaksiKeuangan>) => {
  const response = await jenisTransaksiService.createJenisTransaksi(data);
  return response.data;
});
export const updateJenisTransaksi = createAsyncThunk(
  "updateJenisTransaksiThunk",
  async ({ id, data }: { id: Id; data: Payload<JenisTransaksiKeuangan> }) => {
    const response = await jenisTransaksiService.updateJenisTransaksi(id, data);
    return response.data;
  },
);
export const deleteJenisTransaksi = createAsyncThunk("deleteJenisTransaksiThunk", async (id: Id) => {
  await jenisTransaksiService.deleteJenisTransaksi(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<JenisTransaksiKeuangan> = { allItems: [], loadingAll: false, error: null };
const jenisTransaksiSlice = createSlice({
  name: "jenis_transaksi_keuangan",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchJenisTransaksi.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchJenisTransaksi.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchJenisTransaksi.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addJenisTransaksi.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateJenisTransaksi.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_jenis_transaksi === action.payload.id_jenis_transaksi,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteJenisTransaksi.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_jenis_transaksi !== action.payload);
      });
  },
});

export const jenisTransaksiReducer = jenisTransaksiSlice.reducer;
