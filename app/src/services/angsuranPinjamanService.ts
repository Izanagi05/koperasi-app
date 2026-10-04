import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, AngsuranPinjaman } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const angsuranPinjamanService = {
  getAllAngsuranPinjaman: async (): Promise<ApiResponse<AngsuranPinjaman[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/angsuran-pinjaman`);
      return response.data;
    } catch (error) {
      console.error("Error fetching angsuran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  getAngsuranPinjaman: async (id: Id): Promise<ApiResponse<AngsuranPinjaman>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/angsuran-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting angsuran pinjaman by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createAngsuranPinjaman: async (data: Payload<AngsuranPinjaman>): Promise<ApiResponse<AngsuranPinjaman>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/angsuran-pinjaman`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating angsuran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  updateAngsuranPinjaman: async (id: Id, data: Payload<AngsuranPinjaman>): Promise<ApiResponse<AngsuranPinjaman>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/angsuran-pinjaman/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating angsuran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteAngsuranPinjaman: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/angsuran-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting angsuran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default angsuranPinjamanService;

// ================================ THUNKS ================================
export const fetchAngsuranPinjaman = createAsyncThunk("fetchAngsuranPinjamanThunk", async () => {
  const response = await angsuranPinjamanService.getAllAngsuranPinjaman();
  return response.data;
});
export const addAngsuranPinjaman = createAsyncThunk("addAngsuranPinjamanThunk", async (data: Payload<AngsuranPinjaman>) => {
  const response = await angsuranPinjamanService.createAngsuranPinjaman(data);
  return response.data;
});
export const updateAngsuranPinjaman = createAsyncThunk(
  "updateAngsuranPinjamanThunk",
  async ({ id, data }: { id: Id; data: Payload<AngsuranPinjaman> }) => {
    const response = await angsuranPinjamanService.updateAngsuranPinjaman(id, data);
    return response.data;
  },
);
export const deleteAngsuranPinjaman = createAsyncThunk(
  "deleteAngsuranPinjamanThunk",
  async (id: Id) => {
    await angsuranPinjamanService.deleteAngsuranPinjaman(id);
    return id;
  },
);

// ================================ SLICE =================================
const initialState: TableState<AngsuranPinjaman> = { allItems: [], loadingAll: false, error: null };
const angsuranPinjamanSlice = createSlice({
  name: "angsuran_pinjaman",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchAngsuranPinjaman.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchAngsuranPinjaman.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchAngsuranPinjaman.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addAngsuranPinjaman.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateAngsuranPinjaman.fulfilled, (state, action) => {
        const index = state.allItems.findIndex((t) => t.id_angsuran === action.payload.id_angsuran);
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteAngsuranPinjaman.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_angsuran !== action.payload);
      });
  },
});

export const angsuranPinjamanReducer = angsuranPinjamanSlice.reducer;
