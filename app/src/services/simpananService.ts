import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, Simpanan } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const simpananService = {
  getAllSimpanan: async (): Promise<ApiResponse<Simpanan[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/simpanan`);
      return response.data;
    } catch (error) {
      console.error("Error fetching simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
  getSimpanan: async (id: Id): Promise<ApiResponse<Simpanan>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/simpanan/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting simpanan by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createSimpanan: async (data: Payload<Simpanan>): Promise<ApiResponse<Simpanan>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/simpanan`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
  updateSimpanan: async (id: Id, data: Payload<Simpanan>): Promise<ApiResponse<Simpanan>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/simpanan/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteSimpanan: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/simpanan/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting simpanan:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default simpananService;

// ================================ THUNKS ================================
export const fetchSimpanan = createAsyncThunk("fetchSimpananThunk", async () => {
  const response = await simpananService.getAllSimpanan();
  return response.data;
});
export const addSimpanan = createAsyncThunk("addSimpananThunk", async (data: Payload<Simpanan>) => {
  const response = await simpananService.createSimpanan(data);
  return response.data;
});
export const updateSimpanan = createAsyncThunk("updateSimpananThunk", async ({ id, data }: { id: Id; data: Payload<Simpanan> }) => {
  const response = await simpananService.updateSimpanan(id, data);
  return response.data;
});
export const deleteSimpanan = createAsyncThunk("deleteSimpananThunk", async (id: Id) => {
  await simpananService.deleteSimpanan(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<Simpanan> = { allItems: [], loadingAll: false, error: null };
const simpananSlice = createSlice({
  name: "simpanan",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchSimpanan.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchSimpanan.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchSimpanan.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addSimpanan.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateSimpanan.fulfilled, (state, action) => {
        const index = state.allItems.findIndex((t) => t.id_simpanan === action.payload.id_simpanan);
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteSimpanan.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_simpanan !== action.payload);
      });
  },
});

export const simpananReducer = simpananSlice.reducer;
