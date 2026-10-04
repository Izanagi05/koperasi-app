import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, PengaturanSistem } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const pengaturanSistemService = {
  getAllPengaturanSistem: async (): Promise<ApiResponse<PengaturanSistem[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pengaturan-sistem`);
      return response.data;
    } catch (error) {
      console.error("Error fetching pengaturan sistem:", error);
      throw new Error(errMsg(error));
    }
  },
  getPengaturanSistem: async (id: Id): Promise<ApiResponse<PengaturanSistem>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pengaturan-sistem/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting pengaturan sistem by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPengaturanSistem: async (data: Payload<PengaturanSistem>): Promise<ApiResponse<PengaturanSistem>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/pengaturan-sistem`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating pengaturan sistem:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePengaturanSistem: async (id: Id, data: Payload<PengaturanSistem>): Promise<ApiResponse<PengaturanSistem>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/pengaturan-sistem/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating pengaturan sistem:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePengaturanSistem: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/pengaturan-sistem/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting pengaturan sistem:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default pengaturanSistemService;

// ================================ THUNKS ================================
export const fetchPengaturanSistem = createAsyncThunk("fetchPengaturanSistemThunk", async () => {
  const response = await pengaturanSistemService.getAllPengaturanSistem();
  return response.data;
});
export const updatePengaturanSistem = createAsyncThunk(
  "updatePengaturanSistemThunk",
  async ({ id, data }: { id: Id; data: Payload<PengaturanSistem> }) => {
    const response = await pengaturanSistemService.updatePengaturanSistem(id, data);
    return response.data;
  },
);

// ================================ SLICE =================================
const initialState: TableState<PengaturanSistem> = { allItems: [], loadingAll: false, error: null };
const pengaturanSistemSlice = createSlice({
  name: "pengaturan_sistem",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPengaturanSistem.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPengaturanSistem.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPengaturanSistem.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(updatePengaturanSistem.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_pengaturan === action.payload.id_pengaturan,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      });
  },
});

export const pengaturanSistemReducer = pengaturanSistemSlice.reducer;
