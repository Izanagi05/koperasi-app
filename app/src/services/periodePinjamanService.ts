import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, PeriodePinjaman } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const periodePinjamanService = {
  getAllPeriodePinjaman: async (): Promise<ApiResponse<PeriodePinjaman[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/periode-pinjaman`);
      return response.data;
    } catch (error) {
      console.error("Error fetching periode pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  getPeriodePinjaman: async (id: Id): Promise<ApiResponse<PeriodePinjaman>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/periode-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting periode pinjaman by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPeriodePinjaman: async (data: Payload<PeriodePinjaman>): Promise<ApiResponse<PeriodePinjaman>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/periode-pinjaman`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating periode pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePeriodePinjaman: async (id: Id, data: Payload<PeriodePinjaman>): Promise<ApiResponse<PeriodePinjaman>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/periode-pinjaman/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating periode pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePeriodePinjaman: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/periode-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting periode pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default periodePinjamanService;

// ================================ THUNKS ================================
export const fetchPeriodePinjaman = createAsyncThunk("fetchPeriodePinjamanThunk", async () => {
  const response = await periodePinjamanService.getAllPeriodePinjaman();
  return response.data;
});
export const addPeriodePinjaman = createAsyncThunk("addPeriodePinjamanThunk", async (data: Payload<PeriodePinjaman>) => {
  const response = await periodePinjamanService.createPeriodePinjaman(data);
  return response.data;
});
export const updatePeriodePinjaman = createAsyncThunk(
  "updatePeriodePinjamanThunk",
  async ({ id, data }: { id: Id; data: Payload<PeriodePinjaman> }) => {
    const response = await periodePinjamanService.updatePeriodePinjaman(id, data);
    return response.data;
  },
);
export const deletePeriodePinjaman = createAsyncThunk("deletePeriodePinjamanThunk", async (id: Id) => {
  await periodePinjamanService.deletePeriodePinjaman(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<PeriodePinjaman> = { allItems: [], loadingAll: false, error: null };
const periodePinjamanSlice = createSlice({
  name: "periode_pinjaman",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPeriodePinjaman.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPeriodePinjaman.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPeriodePinjaman.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addPeriodePinjaman.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updatePeriodePinjaman.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_periode_pinjaman === action.payload.id_periode_pinjaman,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deletePeriodePinjaman.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_periode_pinjaman !== action.payload);
      });
  },
});

export const periodePinjamanReducer = periodePinjamanSlice.reducer;
