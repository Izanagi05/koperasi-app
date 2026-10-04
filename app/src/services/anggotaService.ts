import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, Anggota } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const anggotaService = {
  getAllAnggota: async (): Promise<ApiResponse<Anggota[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/anggota`);
      return response.data;
    } catch (error) {
      console.error("Error fetching anggota:", error);
      throw new Error(errMsg(error));
    }
  },
  getAnggota: async (id: Id): Promise<ApiResponse<Anggota>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/anggota/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting anggota by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createAnggota: async (data: Payload<Anggota>): Promise<ApiResponse<Anggota>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/anggota`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating anggota:", error);
      throw new Error(errMsg(error));
    }
  },
  updateAnggota: async (id: Id, data: Payload<Anggota>): Promise<ApiResponse<Anggota>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/anggota/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating anggota:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteAnggota: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/anggota/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting anggota:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default anggotaService;

// ================================ THUNKS ================================
export const fetchAnggota = createAsyncThunk("fetchAnggotaThunk", async () => {
  const response = await anggotaService.getAllAnggota();
  return response.data;
});
export const addAnggota = createAsyncThunk("addAnggotaThunk", async (data: Payload<Anggota>) => {
  const response = await anggotaService.createAnggota(data);
  return response.data;
});
export const updateAnggota = createAsyncThunk("updateAnggotaThunk", async ({ id, data }: { id: Id; data: Payload<Anggota> }) => {
  const response = await anggotaService.updateAnggota(id, data);
  return response.data;
});
export const deleteAnggota = createAsyncThunk("deleteAnggotaThunk", async (id: Id) => {
  await anggotaService.deleteAnggota(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<Anggota> = { allItems: [], loadingAll: false, error: null };
const anggotaSlice = createSlice({
  name: "anggota",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchAnggota.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchAnggota.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchAnggota.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addAnggota.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateAnggota.fulfilled, (state, action) => {
        const index = state.allItems.findIndex((t) => t.id_anggota === action.payload.id_anggota);
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteAnggota.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_anggota !== action.payload);
      });
  },
});

export const anggotaReducer = anggotaSlice.reducer;
